defmodule Libwbxml.XML.Reader do
  @moduledoc """
  XML document → `Libwbxml.Tree`, the first half of `Libwbxml.encode/2`.

  Port of upstream `wbxml_tree_clb_xml.c` and `wbxml_tree_from_xml`
  (libwbxml 0.11.10) onto OTP's `:xmerl_sax_parser`. Upstream drives expat
  with namespace processing on (`XML_ParserCreateNS(NULL, '|')`), so this
  module reproduces what expat hands to those callbacks: element and
  attribute names as `uri|local` (bare `local` without a namespace), no
  `xmlns` attributes, text merged into one node per run.

  ## What the reader does

  * **Language detection** (`wbxml_tables_search_table`): the DOCTYPE public
    or system identifier first, then the root element (`uri|local`) if the
    DOCTYPE gave nothing; `{:error, :unknown_xml_language}` otherwise. A
    language passed in `opts.language` skips detection.
  * **Names → tokens**: an element's namespace URI selects its code page
    (`Libwbxml.Tables.page_for_xmlns/2`, page 0 when unknown) and the local
    name is looked up there (`tag_from_xml/3`); attributes go through
    `attr_from_xml/3` with their value. Unknown names become literals.
    Prefixed element names lose their prefix (`o-ex:rights` is the literal
    `rights`), exactly as upstream.
  * **Binary tags** (`:binary` option, ActiveSync/AirSync): their text is
    accumulated and base64-decoded at the end tag (`Libwbxml.Base64.decode/1`);
    `{:error, :b64_dec}` if nothing decodes.
  * **SyncML hacks** (`wbxml_tree_node_get_syncml_data_type`): text in a
    `<Data>` element whose type is a vObject (or the `Add`/`Replace` item
    heuristic) gets `\\n` turned into `\\r\\n` and is wrapped in an implicit
    `CData` node, as is `text/clear` data. Applied for every language, as
    upstream does.
  * **Embedded documents**: `<DevInf xmlns="syncml:devinf">` and
    `<MgmtTree xmlns="syncml:dmddf1.2">` below the root become
    `Libwbxml.Tree.SubTree` nodes built with the DevInf/DDF tables that match
    the SyncML version (upstream re-parses the raw bytes with a synthetic
    DOCTYPE; the tree is the same).
  * Comments and processing instructions are dropped. Whitespace-only text
    (`ignorableWhitespace`) is kept in the tree, like expat's character data;
    the encoder decides whether to drop it.
  * The XML declaration's `encoding` is recorded as `orig_charset` (MIBenum,
    `nil` when absent or unknown).

  ## Errors

  Any XML the parser rejects (including trailing content after the root
  element, which expat also rejects) gives `{:error, :xml_parsing_failed}`;
  an empty document gives `{:error, :bad_parameter}` as upstream's
  converter does. `read/2` never raises.

  External DTDs are never fetched, as with upstream. One known difference:
  a reference to an entity that is not one of the five predefined ones and
  is not declared in the internal subset (`&nbsp;` in a document that only
  references an external DTD) is silently dropped by expat but rejected
  here with `:xml_parsing_failed` — xmerl can only fail on it or pass the
  reference through as literal text.
  """

  alias Libwbxml.{Base64, Charset, Tables, Tree}
  alias Libwbxml.Tables.Language
  alias Libwbxml.Tree.{Attribute, CData, Element, SubTree, Text}

  @typedoc "Options: `:language` forces the language (`nil` detects it)."
  @type opts :: %{optional(:language) => atom() | nil, optional(atom()) => term()}

  # Parser state; one per document, chained through `parent` while an
  # embedded DevInf/DDF document is being read.
  defmodule State do
    @moduledoc false
    defstruct lang: nil, stack: [], root: nil, error: nil, parent: nil
  end

  @devinf_root {"syncml:devinf", "DevInf"}
  @ddf_root {"syncml:dmddf1.2", "MgmtTree"}

  @doc """
  Parses `xml` into a `Libwbxml.Tree`. See the module documentation.
  """
  @spec read(binary(), opts()) :: {:ok, Tree.t()} | {:error, Libwbxml.Error.reason()}
  def read(xml, opts \\ %{})

  def read("", _opts), do: {:error, :bad_parameter}

  def read(xml, opts) when is_binary(xml) do
    lang =
      case Map.get(opts, :language) do
        nil -> nil
        atom -> Tables.get(atom)
      end

    state = %State{lang: lang}

    result =
      try do
        :xmerl_sax_parser.stream(xml, [
          {:external_entities, :none},
          event_fun: &handle_event/3,
          event_state: state
        ])
      rescue
        _ -> :failed
      catch
        _, _ -> :failed
      end

    case result do
      {:ok, %State{} = state, rest} ->
        cond do
          not blank?(IO.iodata_to_binary(rest)) ->
            {:error, :xml_parsing_failed}

          state.error != nil ->
            {:error, state.error}

          state.parent != nil or state.root == nil ->
            {:error, :xml_parsing_failed}

          true ->
            {:ok, %Tree{lang: state.lang.lang, orig_charset: charset(xml), root: state.root}}
        end

      _other ->
        {:error, :xml_parsing_failed}
    end
  end

  ## Event handling (one clause per expat callback that upstream registers)

  # Any event after an error is ignored, like upstream's `tree_ctx->error`
  # check; the XML parser still runs to the end so that a later syntax error
  # wins, as it does in C.
  defp handle_event(_event, _location, %State{error: error} = state) when error != nil,
    do: state

  # wbxml_tree_clb_xml_doctype_decl
  defp handle_event(
         {:startDTD, _name, public_id, system_id},
         _location,
         %State{lang: nil} = state
       ) do
    %{state | lang: Tables.search(to_binary_or_nil(public_id), to_binary_or_nil(system_id), nil)}
  end

  # wbxml_tree_clb_xml_start_element
  defp handle_event({:startElement, uri, local, _qname, attrs}, _location, state) do
    ns = to_binary(uri)
    local = to_binary(local)

    cond do
      state.stack == [] and state.lang == nil ->
        case Tables.search(nil, nil, {ns, local}) do
          nil -> fail(state, :unknown_xml_language)
          lang -> start_element(%{state | lang: lang}, ns, local, attrs)
        end

      state.stack != [] and {ns, local} in [@devinf_root, @ddf_root] ->
        case embedded_language(state.lang, {ns, local}) do
          nil -> fail(state, :unknown_xml_language)
          lang -> start_element(%State{lang: lang, parent: state}, ns, local, attrs)
        end

      true ->
        start_element(state, ns, local, attrs)
    end
  end

  # wbxml_tree_clb_xml_end_element
  defp handle_event({:endElement, _uri, _local, _qname}, _location, state) do
    state = close_implicit_cdata(state)

    case state.stack do
      [%{kind: :element} = frame | rest] ->
        case finish_element(frame) do
          {:ok, element} -> add_finished(%{state | stack: rest}, element)
          {:error, reason} -> fail(state, reason)
        end

      _other ->
        fail(state, :internal)
    end
  end

  # wbxml_tree_clb_xml_characters. Expat has no DTD knowledge and reports
  # every run of character data the same way, so ignorable whitespace is
  # ordinary text here too.
  defp handle_event({:characters, chars}, _location, state), do: characters(state, chars)

  defp handle_event({:ignorableWhitespace, chars}, _location, state),
    do: characters(state, chars)

  # wbxml_tree_clb_xml_start_cdata / end_cdata
  defp handle_event(:startCDATA, _location, %State{stack: []} = state), do: fail(state, :internal)

  defp handle_event(:startCDATA, _location, state), do: push_cdata(state)

  defp handle_event(:endCDATA, _location, state) do
    case state.stack do
      [%{kind: :cdata} = frame | rest] ->
        add_child(%{state | stack: rest}, %CData{children: Enum.reverse(frame.children)})

      _other ->
        fail(state, :internal)
    end
  end

  # Processing instructions and comments are ignored (upstream's PI callback
  # is a no-op and it registers no comment handler).
  defp handle_event(_event, _location, state), do: state

  ## Elements

  # wbxml_tree_add_xml_elt_with_attrs: the namespace selects the code page,
  # the local name is looked up there; attributes are resolved with their
  # value. `xmlns` attributes never arrive (xmerl consumes them, as expat
  # does).
  defp start_element(%State{lang: lang} = state, ns, local, attrs) do
    page = Tables.page_for_xmlns(lang, ns)

    name =
      case Tables.tag_from_xml(lang, page, local) do
        nil -> {:literal, local}
        entry -> {:token, entry}
      end

    attrs = Enum.map(attrs, &attribute(lang, &1))

    frame = %{
      kind: :element,
      name: name,
      attrs: attrs,
      children: [],
      first_child_cdata?: false,
      binary?: binary_tag?(name),
      content: nil
    }

    %{state | stack: [frame | state.stack]}
  end

  # wbxml_tree_node_add_xml_attr. Namespaced attributes are named
  # `uri|local`, as expat delivers them.
  defp attribute(lang, {uri, _prefix, local, value}) do
    name =
      case to_binary(uri) do
        "" -> to_binary(local)
        ns -> ns <> "|" <> to_binary(local)
      end

    value = to_binary(value)

    case Tables.attr_from_xml(lang, name, value) do
      nil -> %Attribute{name: {:literal, name}, value: value}
      {entry, _value_left} -> %Attribute{name: {:token, entry}, value: value}
    end
  end

  defp binary_tag?({:token, %{options: options}}), do: MapSet.member?(options, :binary)
  defp binary_tag?(_name), do: false

  # End of a binary element: its accumulated text is base64 and is decoded
  # into a regular text node in one step (wbxml_tree_clb_xml_end_element).
  defp finish_element(%{binary?: true, content: content} = frame) when content != nil do
    case Base64.decode(IO.iodata_to_binary(content)) do
      {:ok, bytes} ->
        frame = add_text_to_frame(frame, bytes)
        {:ok, build_element(frame)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp finish_element(frame), do: {:ok, build_element(frame)}

  defp build_element(frame),
    do: %Element{name: frame.name, attrs: frame.attrs, children: Enum.reverse(frame.children)}

  # A closed element goes to its parent, becomes the document root, or —
  # for an embedded DevInf/DDF document — becomes a SubTree node of the
  # enclosing document's current element.
  defp add_finished(%State{stack: [], parent: nil} = state, element),
    do: %{state | root: element}

  defp add_finished(%State{stack: [], parent: parent} = state, element) do
    tree = %Tree{lang: state.lang.lang, orig_charset: nil, root: element}
    add_child(parent, %SubTree{tree: tree})
  end

  defp add_finished(state, element), do: add_child(state, element)

  # wbxml_tree_clb_xml_end_element: an implicit CDATA section (see
  # `characters/2`) ends with the element that contains it.
  defp close_implicit_cdata(%State{stack: [%{kind: :cdata} = frame | rest]} = state),
    do: add_child(%{state | stack: rest}, %CData{children: Enum.reverse(frame.children)})

  defp close_implicit_cdata(state), do: state

  # The DevInf/DDF table for an embedded document, chosen by the enclosing
  # SyncML version; `nil` when the combination is not allowed.
  defp embedded_language(%Language{lang: :syncml10}, @devinf_root), do: Tables.get(:devinf10)
  defp embedded_language(%Language{lang: :syncml11}, @devinf_root), do: Tables.get(:devinf11)
  defp embedded_language(%Language{lang: :syncml12}, @devinf_root), do: Tables.get(:devinf12)
  defp embedded_language(%Language{lang: :syncml12}, @ddf_root), do: Tables.get(:dmddf12)
  defp embedded_language(_lang, _root), do: nil

  ## Text

  defp characters(%State{stack: []} = state, _chars), do: state

  defp characters(state, chars) do
    text = to_binary(chars)

    {text, state} =
      case syncml_data_type(state) do
        type when type in [:directory_vcard, :vcalendar, :vcard, :vobject] ->
          # vObject line breaks must survive as CRLF: expat reports every
          # newline as its own one-byte chunk, which upstream turns into
          # "\r\n"; converting all of them is the same thing.
          {:binary.replace(text, "\n", "\r\n", [:global]), ensure_cdata(state)}

        :clear ->
          {text, ensure_cdata(state)}

        _normal ->
          {text, state}
      end

    case state.stack do
      # Binary tags cache their (base64) text for decoding at the end tag.
      [%{kind: :element, binary?: true} = frame | rest] ->
        %{state | stack: [%{frame | content: [frame.content || [], text]} | rest]}

      [frame | rest] ->
        %{state | stack: [add_text_to_frame(frame, text) | rest]}
    end
  end

  # wbxml_tree_node_get_syncml_data_type for the node text is about to be
  # added to. Only a `<Data>` element (or the CDATA node inside one) can
  # have a type, so the ancestor elements are only materialised then.
  defp syncml_data_type(%State{stack: [%{kind: :cdata} | rest]}), do: data_type(rest)
  defp syncml_data_type(%State{stack: stack}), do: data_type(stack)

  defp data_type([%{kind: :element, name: name} | ancestors]) do
    if Tree.element_name(name) == "Data" do
      Tree.syncml_data_type(
        %Element{name: name},
        ancestors |> Enum.take(2) |> Enum.map(&frame_to_node/1)
      )
    else
      :normal
    end
  end

  defp data_type(_stack), do: :normal

  defp frame_to_node(%{kind: :element} = frame),
    do: %Element{name: frame.name, attrs: frame.attrs, children: Enum.reverse(frame.children)}

  defp frame_to_node(%{kind: :cdata} = frame), do: %CData{children: Enum.reverse(frame.children)}

  # Adds the "missing" CDATA section of erroneous SyncML documents, unless
  # we are already in one or the element's first child is one (the text
  # after an explicit `]]>` must not be wrapped).
  defp ensure_cdata(%State{stack: [%{kind: :element, first_child_cdata?: false} | _]} = state),
    do: push_cdata(state)

  defp ensure_cdata(state), do: state

  defp push_cdata(%State{stack: [parent | rest]} = state) do
    parent =
      if parent.kind == :element and parent.children == [],
        do: %{parent | first_child_cdata?: true},
        else: parent

    %{state | stack: [%{kind: :cdata, children: []}, parent | rest]}
  end

  # wbxml_tree_add_node: consecutive text is joined into one node, because
  # expat splits text at entities and line breaks.
  defp add_text_to_frame(%{children: [%Text{data: data} | rest]} = frame, text),
    do: %{frame | children: [%Text{data: data <> text} | rest]}

  defp add_text_to_frame(frame, text),
    do: %{frame | children: [%Text{data: text} | frame.children]}

  defp add_child(%State{stack: [frame | rest]} = state, child) do
    frame =
      if frame.kind == :element and frame.children == [] and match?(%CData{}, child),
        do: %{frame | first_child_cdata?: true},
        else: frame

    %{state | stack: [%{frame | children: [child | frame.children]} | rest]}
  end

  defp add_child(%State{stack: []} = state, _child), do: fail(state, :internal)

  defp fail(state, reason), do: %{state | error: reason}

  ## Helpers

  # The `encoding` pseudo-attribute of the XML declaration, as
  # wbxml_tree_clb_xml_decl records it (xmerl has no event for it).
  defp charset(xml) do
    prefix = binary_part(xml, 0, min(byte_size(xml), 256))

    with [_, _quote, name] <-
           Regex.run(~r/\A\s*<\?xml\s[^>]*?encoding\s*=\s*(["'])([^"']*)\1/, prefix),
         {:ok, mib} <- Charset.from_name(name) do
      mib
    else
      _ -> nil
    end
  end

  defp to_binary([]), do: ""
  defp to_binary(chars) when is_list(chars), do: :unicode.characters_to_binary(chars)
  defp to_binary(binary) when is_binary(binary), do: binary

  defp to_binary_or_nil([]), do: nil
  defp to_binary_or_nil(chars), do: to_binary(chars)

  defp blank?(<<byte, rest::binary>>) when byte in [?\s, ?\t, ?\n, ?\r], do: blank?(rest)
  defp blank?(<<>>), do: true
  defp blank?(_), do: false
end
