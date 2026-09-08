defmodule Libwbxml.XML.Writer do
  @moduledoc """
  XML writer: renders a `Libwbxml.Tree` as an XML document, byte for byte as
  upstream `wbxml2xml` does.

  Port of the XML half of `wbxml_encoder.c` (libwbxml 0.11.10): the node
  walker `parse_node` and the `xml_*` output functions, including the
  encoder's mutable state (`indent`, `in_content`, `in_cdata`, `current_tag`)
  which is threaded through as a struct. The output is built as iodata.

  ## Output

  * Header: `<?xml version="1.0"?>` followed by
    `<!DOCTYPE root PUBLIC "xml-public-id" "dtd">`, or `<!DOCTYPE root SYSTEM
    "dtd">` for languages without an XML public ID (OTA Settings). No
    `encoding` attribute is ever written. In `:indent` format both lines end
    with a newline; `:compact` and `:canonical` write no newline anywhere.
  * Elements: `xmlns="..."` is added to the root element and to every element
    whose code page differs from its parent's, for languages with a
    namespace table. Empty elements are written as `<foo/>`. Attributes are
    written only for languages that have an attribute table, in tree order.
  * `:indent` format writes one element per line, each indented by
    `opts.indent` spaces per nesting level; elements with no child element
    keep their text on the same line. Whitespace-only text nodes are dropped
    and leading/trailing blanks of other text nodes are removed unless
    `opts.preserve_whitespace` is set. `:compact` is the same without any
    newline or indentation. `:canonical` keeps every text node verbatim and
    additionally escapes `\\r`, `\\n` and `\\t` as character references.
  * Text: `<`, `>`, `&`, `"` and `'` are escaped as entities, in text and in
    attribute values alike. Text under a `:binary` tag (ActiveSync/AirSync
    opaque content) is base64-encoded. In SyncML a `<Type>` of
    `application/vnd.syncml-devinf+wbxml` (or `.dmtnds+wbxml`) is rewritten to
    its `+xml` counterpart.
  * `CData` nodes become `<![CDATA[...]]>` with their text untouched, and
    `SubTree` nodes (embedded DevInf/DDF documents) are rendered inline
    without header or DOCTYPE, at the current indentation. `PI` nodes are
    not supported (`:not_implemented`, as upstream).

  Two upstream quirks are reproduced on purpose; see the `NOTE(upstream-quirk)`
  comments.
  """

  alias Libwbxml.{Base64, Tables, Tree}
  alias Libwbxml.Encoder.Strings
  alias Libwbxml.Tables.Language
  alias Libwbxml.Tree.{Attribute, CData, Element, PI, SubTree, Text}

  @xml_header "<?xml version=\"1.0\"?>"
  @new_line "\n"

  @syncml_langs [:syncml10, :syncml11, :syncml12]

  defmodule State do
    @moduledoc false
    # The XML-relevant fields of upstream's `WBXMLEncoder`. `out` is the
    # output so far, as reversed iodata.
    defstruct lang: nil,
              format: :indent,
              delta: 0,
              ignore_empty_text: true,
              strip_blanks: true,
              indent: 0,
              in_content: false,
              in_cdata: false,
              current_tag: nil,
              out: []
  end

  @type reason :: Libwbxml.Error.reason()

  @typedoc """
  Writer options: `:format` (`:indent`, `:compact` or `:canonical`, default
  `:indent`), `:indent` (spaces per level in `:indent` format, default `0`)
  and `:preserve_whitespace` (default `false`). Other keys are ignored.
  """
  @type opts :: %{
          optional(:format) => :indent | :compact | :canonical,
          optional(:indent) => non_neg_integer(),
          optional(:preserve_whitespace) => boolean()
        }

  @doc """
  Renders `tree` as XML with the default options (`:indent` format, no
  indentation). Same as `write(tree, %{})`.
  """
  @spec write(Tree.t()) :: {:ok, binary()} | {:error, reason()}
  def write(tree), do: write(tree, %{})

  @doc """
  Renders `tree` as an XML document.

  `opts` is the validated option map of `Libwbxml.decode/2` (see `t:opts/0`).
  A tree without a language is `{:error, :lang_table_undefined}` (upstream
  fails in `xml_fill_header`); a tree without a root is
  `{:error, :bad_parameter}`.

      iex> tree = %Libwbxml.Tree{lang: :si10, root: %Libwbxml.Tree.Element{name: {:literal, "si"}}}
      iex> Libwbxml.XML.Writer.write(tree, %{format: :compact})
      {:ok, ~s(<?xml version="1.0"?><!DOCTYPE si PUBLIC "-//WAPFORUM//DTD SI 1.0//EN" "http://www.wapforum.org/DTD/si.dtd"><si/>)}
  """
  @spec write(Tree.t(), opts()) :: {:ok, binary()} | {:error, reason()}
  def write(%Tree{} = tree, opts) when is_map(opts) do
    format = Map.get(opts, :format, :indent)
    keep_ws = Map.get(opts, :preserve_whitespace, false)

    state = %State{
      format: format,
      # wbxml_tree_to_xml() only passes the delta on for the indent format.
      delta: if(format == :indent, do: Map.get(opts, :indent, 0), else: 0),
      ignore_empty_text: not keep_ws,
      strip_blanks: not keep_ws
    }

    try do
      lang = language!(tree, :lang_table_undefined)
      root = tree.root || fail(:bad_parameter)
      body = encode_node(root, nil, %{state | lang: lang})
      {:ok, IO.iodata_to_binary([header(lang, format) | Enum.reverse(body.out)])}
    catch
      {:wbxml_error, reason} -> {:error, reason}
    end
  end

  ## Errors

  defp fail(reason), do: throw({:wbxml_error, reason})

  defp language!(%Tree{lang: lang}, reason) do
    (is_atom(lang) and lang != nil and Tables.get(lang)) || fail(reason)
  end

  ## Header (xml_fill_header)

  defp header(%Language{public_id: public_id}, format) do
    nl = if format == :indent, do: @new_line, else: []

    doctype_id =
      case public_id.xml_public_id do
        id when is_binary(id) and id != "" -> [" PUBLIC \"", id, "\""]
        _none -> " SYSTEM"
      end

    [
      @xml_header,
      nl,
      "<!DOCTYPE ",
      public_id.root_element,
      doctype_id,
      " \"",
      public_id.dtd || "",
      "\">",
      nl
    ]
  end

  ## Node walker (parse_node)

  # `parent` is the name of the enclosing element (`nil` for a root, `:cdata`
  # inside a CDATA section); it replaces upstream's `node->parent`.
  defp encode_node(%Element{} = element, parent, state) do
    state =
      state
      |> encode_tag(element, parent)
      |> encode_attrs(element)
      |> encode_end_attrs(element)
      |> encode_children(element.children, element.name)

    state =
      if element.children == [], do: state, else: encode_end_tag(state, element)

    %{state | current_tag: nil}
  end

  defp encode_node(%Text{data: data}, _parent, state) do
    %{encode_text(state, data) | current_tag: nil}
  end

  defp encode_node(%CData{children: children}, _parent, state) do
    state =
      %{state | in_cdata: true}
      |> out("<![CDATA[")
      |> encode_children(children, :cdata)

    %{out(%{state | in_cdata: false}, "]]>") | current_tag: nil}
  end

  defp encode_node(%PI{}, _parent, _state), do: fail(:not_implemented)

  # xml_encode_tree(): a fresh encoder without header, starting at the
  # current indentation.
  defp encode_node(%SubTree{tree: %Tree{} = tree}, _parent, %State{} = state) do
    sub = %State{
      state
      | lang: language!(tree, :bad_parameter),
        in_content: false,
        in_cdata: false,
        current_tag: nil,
        out: []
    }

    root = tree.root || fail(:bad_parameter)
    sub = encode_node(root, nil, sub)
    %{state | out: [Enum.reverse(sub.out) | state.out], current_tag: nil}
  end

  defp encode_node(_other, _parent, _state), do: fail(:xml_node_not_allowed)

  defp encode_children(state, children, parent) do
    Enum.reduce(children, state, &encode_node(&1, parent, &2))
  end

  ## Elements

  # xml_encode_tag()
  defp encode_tag(state, %Element{name: name}, parent) do
    current_tag =
      case name do
        {:token, entry} -> entry
        {:literal, _} -> nil
      end

    state = %{state | current_tag: current_tag}
    out(state, [indent(state), "<", Tree.element_name(name), xmlns(state, name, parent)])
  end

  # The namespace is written for the root element and whenever the code page
  # differs from the parent element's; only token/token pairs are compared.
  defp xmlns(%State{lang: %Language{namespaces: []}}, _name, _parent), do: []

  defp xmlns(state, name, parent) do
    page =
      case {name, parent} do
        {{:token, %{page: page}}, nil} ->
          page

        # NOTE(upstream-quirk): for a literal root element upstream reads
        # `node->name->u.token->wbxmlCodePage` from the wrong union member,
        # which on the reference platform is the low byte of the literal
        # name's length. `<unknown/>` (7 bytes) thus gets the namespace of
        # code page 7 when the language has one.
        {{:literal, literal}, nil} ->
          rem(byte_size(literal), 256)

        {{:token, %{page: page}}, {:token, %{page: parent_page}}} when page != parent_page ->
          page

        _ ->
          nil
      end

    case page && Tables.xmlns_for_page(state.lang, page) do
      nil -> []
      uri -> [" xmlns=\"", uri, "\""]
    end
  end

  # parse_attribute() returns early when the language has no attribute table.
  defp encode_attrs(%State{lang: %Language{attrs: []}} = state, _element), do: state

  defp encode_attrs(state, %Element{attrs: attrs}) do
    Enum.reduce(attrs, state, fn %Attribute{name: name, value: value}, state ->
      out(state, [" ", Tree.element_name(name), "=\"", escape_for(value || "", state), "\""])
    end)
  end

  # xml_encode_end_attrs()
  defp encode_end_attrs(state, %Element{children: []}) do
    out(state, ["/>", new_line(state)])
  end

  defp encode_end_attrs(%State{format: :indent} = state, element) do
    state = out(state, ">")

    if Tree.has_child_element?(element) do
      %{out(state, @new_line) | indent: state.indent + 1}
    else
      state
    end
  end

  defp encode_end_attrs(state, _element), do: out(state, ">")

  # xml_encode_end_tag()
  defp encode_end_tag(state, %Element{name: name} = element) do
    state =
      if state.format == :indent and Tree.has_child_element?(element) do
        state = if state.in_content, do: out(state, @new_line), else: state
        state = %{state | indent: state.indent - 1}
        out(state, indent(state))
      else
        state
      end

    state = out(state, ["</", Tree.element_name(name), ">", new_line(state)])
    %{state | in_content: false}
  end

  ## Text (parse_text + xml_encode_text)

  defp encode_text(state, data) do
    binary? = binary_tag?(state.current_tag)

    verbatim? = state.in_cdata or binary? or state.format == :canonical

    cond do
      verbatim? ->
        encode_text_data(state, data, binary?)

      state.ignore_empty_text and Strings.only_whitespace?(data) ->
        state

      state.strip_blanks ->
        encode_text_data(state, Strings.strip_blanks(data), binary?)

      true ->
        encode_text_data(state, data, binary?)
    end
  end

  defp encode_text_data(%State{in_cdata: true} = state, data, _binary?) do
    %{out(state, data) | in_content: true}
  end

  defp encode_text_data(state, data, binary?) do
    data = syncml_type_fixup(state, data)
    data = if binary?, do: base64!(data), else: data
    %{out(state, escape_for(data, state)) | in_content: true}
  end

  defp binary_tag?(%{options: options}), do: MapSet.member?(options, :binary)
  defp binary_tag?(_tag), do: false

  # wbxml_buffer_encode_base64(): wbxml_base64_encode() returns NULL for an
  # empty buffer.
  defp base64!(<<>>), do: fail(:b64_enc)
  defp base64!(data), do: Base64.encode(data)

  # The text of a SyncML <Type> (page 1, token 0x13) announcing an embedded
  # WBXML document is rewritten, since the sub-tree is written as XML.
  defp syncml_type_fixup(
         %State{lang: %Language{lang: lang}, current_tag: %{page: 1, token: 0x13}},
         data
       )
       when lang in @syncml_langs do
    case data do
      "application/vnd.syncml-devinf+wbxml" ->
        "application/vnd.syncml-devinf+xml"

      "application/vnd.syncml.dmtnds+wbxml" when lang == :syncml12 ->
        "application/vnd.syncml.dmtnds+xml"

      _ ->
        data
    end
  end

  defp syncml_type_fixup(_state, data), do: data

  ## Output helpers

  defp out(%State{out: acc} = state, iodata), do: %{state | out: [iodata | acc]}

  defp new_line(%State{format: :indent}), do: @new_line
  defp new_line(_state), do: []

  defp indent(%State{format: :indent, indent: level, delta: delta}) when level * delta > 0,
    do: :binary.copy(" ", level * delta)

  defp indent(_state), do: []

  @doc """
  Escapes text for XML output (`xml_encode_text_entities`): `<`, `>`, `&`,
  `"` and `'` become entities; with `normalize?` (canonical format) `\\r`,
  `\\n` and `\\t` become `&#13;`, `&#10;` and `&#9;`. Returns iodata.

      iex> IO.iodata_to_binary(Libwbxml.XML.Writer.escape(~s(a<b&"c"), false))
      "a&lt;b&amp;&quot;c&quot;"
      iex> IO.iodata_to_binary(Libwbxml.XML.Writer.escape("a\\nb", true))
      "a&#10;b"
  """
  @spec escape(binary(), boolean()) :: iodata()
  def escape(data, normalize?) when is_binary(data) and is_boolean(normalize?) do
    escape(data, 0, 0, normalize?, [])
  end

  defp escape_for(data, %State{format: format}), do: escape(data, format == :canonical)

  defp escape(data, start, pos, normalize?, acc) when pos < byte_size(data) do
    case :binary.at(data, pos) do
      byte when byte in [?<, ?>, ?&, ?", ?'] ->
        escape_at(data, start, pos, normalize?, acc, entity(byte))

      byte when normalize? and byte in [?\r, ?\n, ?\t] ->
        escape_at(data, start, pos, normalize?, acc, entity(byte))

      _byte ->
        escape(data, start, pos + 1, normalize?, acc)
    end
  end

  defp escape(data, 0, _pos, _normalize?, []), do: data

  defp escape(data, start, pos, _normalize?, acc),
    do: Enum.reverse([binary_part(data, start, pos - start) | acc])

  defp escape_at(data, start, pos, normalize?, acc, entity) do
    acc = [entity, binary_part(data, start, pos - start) | acc]
    escape(data, pos + 1, pos + 1, normalize?, acc)
  end

  defp entity(?<), do: "&lt;"
  defp entity(?>), do: "&gt;"
  defp entity(?&), do: "&amp;"
  defp entity(?"), do: "&quot;"
  defp entity(?'), do: "&apos;"
  defp entity(?\r), do: "&#13;"
  defp entity(?\n), do: "&#10;"
  defp entity(?\t), do: "&#9;"
end
