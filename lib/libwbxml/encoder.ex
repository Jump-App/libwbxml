defmodule Libwbxml.Encoder do
  @moduledoc """
  `Libwbxml.Tree` → WBXML binary, the second half of `Libwbxml.encode/2`.

  Port of the WBXML output half of upstream `wbxml_encoder.c` (libwbxml
  0.11.10): `wbxml_encoder_encode_tree_to_wbxml`, the `wbxml_encode_*`
  functions and the `wbxml_strtbl_*` string-table construction. Output is
  byte-identical to `xml2wbxml`, including the behaviours listed under
  *Reproduced upstream quirks*.

  ## Options (the map built by `Libwbxml.encode/2`)

  * `:version` — the version byte (`:"1.3"` → `0x03`).
  * `:string_table` — build a string table (`wbxml_encoder_set_use_strtbl`).
    Wireless-Village and OTA Settings documents never get one, whatever the
    option says. Names without a token (literals) need the table:
    `{:error, :strtbl_disabled}` without it.
  * `:anonymous` — `xml2wbxml -a`: only affects languages **without** a
    WBXML public ID (ActiveSync, AirSync, …), whose XML public ID is then
    left out of the string table and `0x01` is written instead of the
    table reference. Languages with a public ID always write it.
  * `:preserve_whitespace` — `xml2wbxml -k`. By default whitespace-only text
    nodes are dropped and other text is stripped of leading/trailing blanks.

  ## Document layout

  Header: version, then either the WBXML public ID (mb_u_int32) or `0x00`
  plus the string-table index of the XML public ID, charset `0x6A` (UTF-8,
  always, as upstream), string-table length and bytes. Body: tags with the
  content/attribute bits and `SWITCH_PAGE` between code pages; `LITERAL*`
  for unknown names; attribute starts with value-prefix matching and
  attribute-value tokens inside values; `STR_I`/`STR_T` text; `EXT_T_0`
  Wireless-Village tokens; `OPAQUE` for binary tags, CDATA sections,
  embedded DevInf/DDF documents (a complete nested WBXML document) and the
  language-specific opaques of `Libwbxml.Opaque` (SI/EMN datetimes, WV
  integers and datetimes), DRMREL `ds:KeyValue` and OTA Nokia icons.

  ## String table

  `wbxml_strtbl_initialize`: text nodes (not whitespace-only) and attribute
  values (with no tokenisable start or value) longer than 3 bytes are
  collected in document order; those occurring more than once go into the
  table in first-occurrence order, the rest are split into words and words
  occurring more than once (longer than 3 bytes) follow. Literal names are
  appended as they are met while encoding, and the XML public ID last.
  Every inline string is then searched, table entry by table entry, for
  sub-strings to replace with `STR_T` references.

  ## Reproduced upstream quirks

  * The string table holds the text nodes' own buffers, and blank stripping
    happens in place while encoding, so a table entry taken from a text node
    with surrounding blanks is stripped when that node is encoded — after
    its offset and the table length were fixed. The header then declares
    more table bytes than are written. Reproduced (`strip_source/3`).
  * `current_tag` (which drives binary, WV and DRMREL content encoding) is
    reset after every node, so only the first child of an element sees it.
  * A whitespace-only text node still counts as content: `<a> </a>` gets
    the content bit and an `END` with nothing in between.
  * The anonymous option keeps a language's registered WBXML public ID.
  * Text equal (case-insensitively) to `application/vnd.syncml-devinf+xml`
    or `application/vnd.syncml.dmtnds+xml` in a SyncML document is written as
    the `+wbxml` media type, wherever it appears.
  """

  import Bitwise

  alias Libwbxml.{Base64, Opaque, Tables, Tree}
  alias Libwbxml.Encoder.Strings
  alias Libwbxml.Tables.Language
  alias Libwbxml.Tree.{Attribute, CData, Element, PI, SubTree, Text}

  @typedoc "The validated option map of `Libwbxml.encode/2`."
  @type opts :: %{
          optional(:version) => :"1.0" | :"1.1" | :"1.2" | :"1.3",
          optional(:string_table) => boolean(),
          optional(:anonymous) => boolean(),
          optional(:preserve_whitespace) => boolean(),
          optional(atom()) => term()
        }

  # WBXML global tokens
  @switch_page 0x00
  @end_token 0x01
  @str_i 0x03
  @literal 0x04
  @ext_t_0 0x80
  @str_t 0x83
  @opaque_token 0xC3
  @with_content 0x40
  @with_attrs 0x80
  @token_mask 0x3F

  @charset_utf8 0x6A
  @public_id_unknown 0x01
  # WBXML_ENCODER_STRING_TABLE_MIN
  @strtbl_min 3

  @versions %{"1.0": 0x00, "1.1": 0x01, "1.2": 0x02, "1.3": 0x03}

  # Wireless-Village content data types by {code page, token}; everything
  # else is a string (wbxml_encode_wv_content).
  @wv_types %{
    {0x00, 0x05} => :boolean,
    {0x00, 0x18} => :boolean,
    {0x00, 0x21} => :boolean,
    {0x00, 0x0B} => :integer,
    {0x00, 0x0F} => :integer,
    {0x00, 0x1A} => :integer,
    {0x00, 0x3C} => :integer,
    {0x00, 0x11} => :datetime,
    {0x01, 0x06} => :boolean,
    {0x01, 0x0B} => :boolean,
    {0x01, 0x34} => :boolean,
    {0x01, 0x36} => :boolean,
    {0x01, 0x1C} => :integer,
    {0x01, 0x25} => :integer,
    {0x01, 0x26} => :integer,
    {0x01, 0x27} => :integer,
    {0x01, 0x28} => :integer,
    {0x01, 0x32} => :integer,
    {0x03, 0x09} => :boolean,
    {0x03, 0x05} => :integer,
    {0x03, 0x06} => :integer,
    {0x03, 0x0C} => :integer,
    {0x03, 0x0D} => :integer,
    {0x03, 0x0E} => :integer,
    {0x03, 0x12} => :integer,
    {0x03, 0x13} => :integer,
    {0x04, 0x0B} => :boolean,
    {0x04, 0x1E} => :boolean,
    {0x06, 0x08} => :boolean,
    {0x06, 0x1A} => :datetime,
    {0x07, 0x21} => :boolean,
    {0x07, 0x10} => :boolean,
    {0x07, 0x22} => :boolean,
    {0x09, 0x05} => :boolean,
    {0x09, 0x08} => :integer,
    {0x09, 0x0A} => :integer
  }

  # Encoder state (the WBXMLEncoder struct). `strtbl` is the string table in
  # offset order: `%{string, offset, source}` where `source` is the index of
  # the text node whose buffer the entry shares (see strip_source/3).
  defmodule State do
    @moduledoc false
    defstruct lang: nil,
              version: 0x03,
              anonymous: false,
              use_strtbl: true,
              ignore_empty_text: true,
              remove_text_blanks: true,
              tag_page: 0,
              attr_page: 0,
              strtbl: [],
              strtbl_len: 0,
              text_index: 0,
              in_cdata: false,
              cdata: []
  end

  @doc """
  Encodes `tree` as a WBXML document. See the module documentation.
  """
  @spec encode(Tree.t(), opts()) :: {:ok, binary()} | {:error, Libwbxml.Error.reason()}
  def encode(%Tree{} = tree, opts \\ %{}) do
    config = %State{
      version: Map.fetch!(@versions, Map.get(opts, :version, :"1.3")),
      anonymous: Map.get(opts, :anonymous, false),
      use_strtbl: Map.get(opts, :string_table, true),
      ignore_empty_text: not Map.get(opts, :preserve_whitespace, false),
      remove_text_blanks: not Map.get(opts, :preserve_whitespace, false)
    }

    try do
      {:ok, encode_document(tree, config)}
    catch
      {:wbxml_error, reason} -> {:error, reason}
    end
  end

  # encoder_encode_tree + wbxml_build_result. Also used for embedded
  # sub-trees, with the duplicated settings of encoder_duplicate().
  defp encode_document(%Tree{lang: lang_atom, root: root}, %State{} = config) do
    lang = lang_atom && Tables.get(lang_atom)
    if lang == nil or root == nil, do: fail(:bad_parameter)

    state = %{config | lang: lang, use_strtbl: config.use_strtbl and strtbl_supported?(lang)}
    state = if state.use_strtbl, do: strtbl_initialize(state, root), else: state

    {body, state} = encode_node(root, state, nil)
    {header, state} = header(state)

    IO.iodata_to_binary([header, string_table(state), body])
  end

  # WV content can be tokenised and OTA Settings has no string tables.
  defp strtbl_supported?(%Language{lang: lang}),
    do: lang not in [:wv_csp11, :wv_csp12, :ota_settings]

  ## Header (wbxml_fill_header)

  defp header(%State{lang: lang} = state) do
    %{wbxml_public_id: public_id, xml_public_id: xml_public_id} = lang.public_id

    if public_id == nil and not state.anonymous and xml_public_id != nil do
      # No WBXML public ID: reference the XML public ID in the string table.
      {index, state} =
        if state.use_strtbl,
          do: strtbl_add(state, xml_public_id, nil),
          else: {0, %{state | strtbl_len: byte_size(xml_public_id) + 1}}

      {[state.version, 0x00, mb(index), mb(@charset_utf8), mb(state.strtbl_len)], state}
    else
      public_id = public_id || @public_id_unknown
      {[state.version, mb(public_id), mb(@charset_utf8), mb(state.strtbl_len)], state}
    end
  end

  # wbxml_strtbl_construct, or the lone XML public ID when the table is off.
  defp string_table(%State{use_strtbl: true, strtbl: strtbl}),
    do: Enum.map(strtbl, &[&1.string, 0])

  defp string_table(%State{strtbl_len: 0}), do: []

  defp string_table(%State{lang: lang}), do: [lang.public_id.xml_public_id, 0]

  ## Nodes (parse_node and friends)

  # `current_tag` is the tag entry of the enclosing element for the first
  # node below it and nil afterwards, as upstream resets it after each node.
  defp encode_node(%Element{} = element, state, _current_tag) do
    {tag, state, current_tag} = encode_tag(element, state)
    {attrs, state} = encode_attrs(element, state, current_tag)
    {children, state} = encode_children(element.children, state, current_tag)
    end_tag = if element.children == [], do: [], else: @end_token
    {[tag, attrs, children, end_tag], state}
  end

  defp encode_node(%Text{data: data}, state, current_tag) do
    state = next_text(state)

    cond do
      binary_tag?(current_tag) ->
        # Binary content (base64 in the XML, decoded by the reader) is opaque.
        {opaque(data), state}

      state.in_cdata ->
        # Text inside a CDATA section only feeds the section's buffer; SyncML
        # turns a lone "\n" into "\r\n" (vObject line ends).
        data = if syncml?(state.lang) and data == "\n", do: "\r\n", else: data
        {[], %{state | cdata: [state.cdata, data]}}

      true ->
        {data, state} = prepare_text(data, state)

        case data do
          nil -> {[], state}
          data -> value_element_buffer(state, data, :content, current_tag: current_tag)
        end
    end
  end

  # A CDATA section's text is collected into one buffer written as opaque
  # data once the section ends. Other nodes inside it (an embedded document
  # or an element that upstream's reader hung below the CDATA node) are
  # written where they occur, before that opaque. Nested sections are an
  # internal error upstream.
  defp encode_node(%CData{children: children}, %State{in_cdata: false} = state, current_tag) do
    {out, state} = encode_children(children, %{state | in_cdata: true, cdata: []}, current_tag)

    buffer = IO.iodata_to_binary(state.cdata)
    state = %{state | in_cdata: false, cdata: []}
    {[out, if(buffer == "", do: [], else: opaque(buffer))], state}
  end

  defp encode_node(%CData{}, _state, _current_tag), do: fail(:internal)

  defp encode_node(%PI{}, _state, _current_tag), do: fail(:not_implemented)

  # wbxml_encode_tree: an embedded document is a complete WBXML document
  # (never anonymous, code pages and string table of its own) inside OPAQUE.
  defp encode_node(%SubTree{tree: tree}, state, _current_tag) do
    config = %State{
      version: state.version,
      anonymous: false,
      use_strtbl: state.use_strtbl,
      ignore_empty_text: state.ignore_empty_text,
      remove_text_blanks: state.remove_text_blanks
    }

    {opaque(encode_document(tree, config)), state}
  end

  defp encode_children([], state, _current_tag), do: {[], state}

  defp encode_children([child | rest], state, current_tag) do
    {out, state} = encode_node(child, state, current_tag)
    {rest_out, state} = encode_children(rest, state, nil)
    {[out, rest_out], state}
  end

  # ignore_empty_text / remove_text_blanks (parse_text). Returns nil for a
  # dropped node.
  defp prepare_text(data, state) do
    cond do
      state.ignore_empty_text and Strings.only_whitespace?(data) ->
        {nil, state}

      state.remove_text_blanks ->
        stripped = Strings.strip_blanks(data)
        {stripped, strip_source(state, data, stripped)}

      true ->
        {data, state}
    end
  end

  # NOTE(upstream-quirk): the string table entry created from this very text
  # node shares its buffer, so stripping the node strips the entry too; its
  # offset and the table length were computed before and stay as they were.
  defp strip_source(state, data, data), do: state

  defp strip_source(%State{use_strtbl: true, text_index: index} = state, _data, stripped) do
    strtbl =
      Enum.map(state.strtbl, fn
        %{source: ^index} = entry -> %{entry | string: stripped}
        entry -> entry
      end)

    %{state | strtbl: strtbl}
  end

  defp strip_source(state, _data, _stripped), do: state

  defp next_text(%State{text_index: index} = state), do: %{state | text_index: index + 1}

  ## Tags (wbxml_encode_tag)

  defp encode_tag(%Element{name: name} = element, %State{lang: lang} = state) do
    {token, page, current_tag} =
      case name do
        {:token, entry} ->
          {entry.token, entry.page, entry}

        {:literal, literal} ->
          case Tables.tag_from_xml(lang, state.tag_page, literal) do
            nil -> {0x00, 0x00, nil}
            entry -> {entry.token, entry.page, entry}
          end
      end

    token = if element.children == [], do: token, else: token ||| @with_content
    token = if attrs_encoded?(element, lang), do: token ||| @with_attrs, else: token

    if (token &&& @token_mask) == 0x00 do
      {out, state} = literal(state, Tree.element_name(name), token)
      {out, state, current_tag}
    else
      {out, state} = tag_token(state, token, page)
      {out, state, current_tag}
    end
  end

  # Attributes are only encoded for languages with an attribute table.
  defp attrs_encoded?(%Element{attrs: attrs}, %Language{attrs: table}),
    do: attrs != [] and table != []

  defp tag_token(%State{tag_page: page} = state, token, page), do: {token, state}

  defp tag_token(state, token, page),
    do: {[@switch_page, page, token], %{state | tag_page: page}}

  # wbxml_encode_tag_literal / wbxml_encode_attr_start_literal: the name goes
  # into the string table and `LITERAL | mask` references it.
  defp literal(%State{use_strtbl: false}, _name, _mask), do: fail(:strtbl_disabled)

  defp literal(state, name, mask) do
    {index, state} = strtbl_add(state, name, nil)
    {[@literal ||| mask, mb(index)], state}
  end

  ## Attributes (wbxml_encode_attr, wbxml_encode_attr_start)

  defp encode_attrs(%Element{attrs: attrs} = element, %State{lang: lang} = state, current_tag) do
    if attrs_encoded?(element, lang) do
      {out, state} =
        Enum.reduce(attrs, {[], state}, fn attr, {acc, state} ->
          {out, state} = encode_attr(attr, state, element, current_tag)
          {[acc, out], state}
        end)

      {[out, @end_token], state}
    else
      {[], state}
    end
  end

  defp encode_attr(%Attribute{name: name, value: value}, state, element, current_tag) do
    {start, state, current_attr, value_left} = attr_start(name, value, state)

    {rest, state} =
      case value_left do
        nil ->
          {[], state}

        value_left ->
          value_element_buffer(state, value_left, :attr,
            current_attr: current_attr,
            current_tag: current_tag,
            element: element
          )
      end

    {[start, rest], state}
  end

  defp attr_start({:token, %{value_prefix: nil} = entry}, value, state) do
    {out, state} = attr_token(state, entry.token, entry.page)
    {out, state, entry, value}
  end

  # A start token with a value prefix must match the start of the value;
  # otherwise the attribute is written as a literal with its whole value.
  defp attr_start({:token, %{value_prefix: prefix} = entry}, value, state) do
    if String.starts_with?(value, prefix) do
      value_left =
        if byte_size(value) > byte_size(prefix),
          do: binary_part(value, byte_size(prefix), byte_size(value) - byte_size(prefix)),
          else: nil

      {out, state} = attr_token(state, entry.token, entry.page)
      {out, state, entry, value_left}
    else
      {out, state} = literal(state, entry.name, 0x00)
      {out, state, nil, value}
    end
  end

  defp attr_start({:literal, name}, value, %State{lang: lang} = state) do
    case Tables.attr_from_xml(lang, name, value) do
      {entry, value_left} ->
        {out, state} = attr_token(state, entry.token, entry.page)
        {out, state, entry, value_left}

      nil ->
        {out, state} = literal(state, name, 0x00)
        {out, state, nil, value}
    end
  end

  defp attr_token(%State{attr_page: page} = state, token, page), do: {token, state}

  defp attr_token(state, token, page),
    do: {[@switch_page, page, token], %{state | attr_page: page}}

  ## Values (wbxml_encode_value_element_buffer)

  # Encodes an attribute value (`:attr`) or text content (`:content`):
  # language-specific opaques first, then the value is cut into pieces
  # around attribute-value tokens (attributes), extension tokens (content)
  # and string-table entries, and the pieces are written in order.
  defp value_element_buffer(state, "", _ctx, _extra), do: {[], state}

  defp value_element_buffer(%State{lang: lang} = state, buffer, ctx, extra) do
    case specific_value(state, buffer, ctx, extra) do
      {:encoded, out} ->
        {out, state}

      {:not_encoded, buffer} ->
        pieces = [{:string, buffer}]

        pieces =
          if ctx == :attr do
            Enum.reduce(lang.attr_values, pieces, fn entry, pieces ->
              split_pieces(pieces, entry.value, {:attr_token, entry})
            end)
          else
            Enum.reduce(lang.ext_values, pieces, fn entry, pieces ->
              # Only whole-buffer matches, and never one-character tokens.
              if byte_size(entry.value) < 2 do
                pieces
              else
                Enum.flat_map(pieces, fn
                  {:string, string} when string == entry.value -> [{:string, ""}, {:ext, entry}]
                  piece -> [piece]
                end)
              end
            end)
          end

        pieces =
          if state.use_strtbl do
            Enum.reduce(state.strtbl, pieces, fn entry, pieces ->
              split_pieces(pieces, entry.string, {:tableref, entry.offset})
            end)
          else
            pieces
          end

        encode_pieces(pieces, state)
    end
  end

  # Replaces every occurrence of `needle` in the string pieces with `token`,
  # leaving the text around it as string pieces (upstream inserts the token
  # and the remainder after the piece and truncates the piece in place,
  # then keeps searching the remainder).
  defp split_pieces(pieces, needle, token) do
    Enum.flat_map(pieces, fn
      {:string, string} = piece ->
        case :binary.split(string, needle, [:global]) do
          [_only] -> [piece]
          parts -> parts |> Enum.map(&{:string, &1}) |> Enum.intersperse(token)
        end

      piece ->
        [piece]
    end)
  end

  # wbxml_encode_value_element_list
  defp encode_pieces(pieces, state) do
    Enum.reduce(pieces, {[], state}, fn piece, {acc, state} ->
      {out, state} =
        case piece do
          {:string, ""} -> {[], state}
          {:string, string} -> {inline_string(string), state}
          {:tableref, offset} -> {[@str_t, mb(offset)], state}
          {:ext, entry} -> {[@ext_t_0, mb(entry.token)], state}
          {:attr_token, entry} -> attr_token(state, entry.token, entry.page)
        end

      {[acc, out], state}
    end)
  end

  # Language-specific value encodings. `{:encoded, iodata}` when the whole
  # value was written, `{:not_encoded, buffer}` (possibly rewritten) to fall
  # back to string encoding.
  defp specific_value(%State{lang: %Language{lang: lang}}, buffer, :attr, extra) do
    current_attr = Keyword.get(extra, :current_attr)

    case {lang, current_attr} do
      {:si10, %{page: 0x00, token: token}} when token in [0x0A, 0x10] ->
        {:encoded, datetime(buffer)}

      {:emn10, %{page: 0x00, token: 0x05}} ->
        {:encoded, datetime(buffer)}

      {:ota_settings, %{page: 0x00, token: 0x11}} ->
        ota_nokia_icon(buffer, extra)

      _ ->
        {:not_encoded, buffer}
    end
  end

  defp specific_value(%State{lang: %Language{lang: lang} = table}, buffer, :content, extra) do
    current_tag = Keyword.get(extra, :current_tag)

    cond do
      lang in [:wv_csp11, :wv_csp12] ->
        wv_content(table, buffer, current_tag)

      lang == :drmrel10 ->
        drmrel_content(buffer, current_tag)

      syncml?(table) ->
        {:not_encoded, syncml_media_type(buffer)}

      true ->
        {:not_encoded, buffer}
    end
  end

  # SI 1.0 `created` / `si-expires`, EMN 1.0 `timestamp`
  defp datetime(buffer) do
    case Opaque.encode_datetime(buffer) do
      {:ok, bytes} -> opaque(bytes)
      {:error, reason} -> fail(reason)
    end
  end

  # wbxml_encode_ota_nokia_icon: the VALUE of a <PARM NAME="ICON"> is a
  # base64 image written as opaque data.
  defp ota_nokia_icon(buffer, extra) do
    %Element{attrs: attrs} = Keyword.fetch!(extra, :element)

    icon? =
      Keyword.get(extra, :current_tag) != nil and
        Enum.any?(attrs, fn attr ->
          Tree.element_name(attr) == "NAME" and attr.value == "ICON"
        end)

    if icon?, do: {:encoded, opaque(Base64.decode_raw(buffer))}, else: {:not_encoded, buffer}
  end

  # wbxml_encode_wv_content: integers and datetimes of known elements are
  # opaque, any exact extension token value is an EXT_T_0 token.
  defp wv_content(table, buffer, current_tag) do
    type =
      case current_tag do
        %{page: page, token: token} -> Map.get(@wv_types, {page, token}, :string)
        nil -> :string
      end

    case type do
      :integer ->
        {:ok, bytes} = Opaque.encode_wv_integer(buffer)
        {:encoded, opaque(bytes)}

      :datetime ->
        case Opaque.encode_wv_datetime(buffer) do
          {:ok, {:opaque, bytes}} -> {:encoded, opaque(bytes)}
          {:ok, {:inline, text}} -> {:encoded, inline_string(text)}
          {:error, reason} -> fail(reason)
        end

      _string_or_boolean ->
        case Tables.ext_from_xml(table, buffer) do
          nil -> {:not_encoded, buffer}
          ext -> {:encoded, [@ext_t_0, mb(ext.token)]}
        end
    end
  end

  # wbxml_encode_drmrel_content: <ds:KeyValue> (page 0, token 0x0C) content
  # is base64 in XML and binary in WBXML. Upstream's decoder never reports
  # failure, so undecodable content is an empty opaque.
  defp drmrel_content(buffer, %{page: 0x00, token: 0x0C}),
    do: {:encoded, opaque(Base64.decode_raw(buffer))}

  defp drmrel_content(buffer, _current_tag), do: {:not_encoded, buffer}

  defp syncml_media_type(buffer) do
    case String.downcase(buffer, :ascii) do
      "application/vnd.syncml-devinf+xml" -> "application/vnd.syncml-devinf+wbxml"
      "application/vnd.syncml.dmtnds+xml" -> "application/vnd.syncml.dmtnds+wbxml"
      _ -> buffer
    end
  end

  defp syncml?(%Language{lang: lang}), do: lang in [:syncml10, :syncml11, :syncml12]

  defp binary_tag?(%{options: options}), do: MapSet.member?(options, :binary)
  defp binary_tag?(_current_tag), do: false

  ## Primitives

  defp inline_string(string), do: [@str_i, string, 0]

  defp opaque(data), do: [@opaque_token, mb(byte_size(data)), data]

  defp mb(value), do: Strings.mb_uint32(value)

  defp fail(reason), do: throw({:wbxml_error, reason})

  ## String table (wbxml_strtbl_*)

  # wbxml_strtbl_initialize: strings referenced more than once, then words
  # (of the strings referenced once) used more than once.
  defp strtbl_initialize(state, root) do
    {_index, strings} = collect_strings(root, state.lang, 0, [])
    strings = Enum.reverse(strings)
    {state, one_ref} = check_references(state, strings)

    words =
      for {string, _source} <- one_ref, word <- Strings.split_words(string), do: {word, nil}

    {state, _one_ref} = check_references(state, words)
    state
  end

  # wbxml_strtbl_collect_strings, in document order. Text nodes are numbered
  # like the encoder numbers them (`text_index`) so an entry can be tied to
  # its source node. Yields `{string, source}` pairs, reversed.
  defp collect_strings(%Text{data: data}, _lang, index, acc) do
    acc =
      if Strings.only_whitespace?(data) or byte_size(data) <= @strtbl_min,
        do: acc,
        else: [{data, index + 1} | acc]

    {index + 1, acc}
  end

  defp collect_strings(%Element{attrs: attrs, children: children}, lang, index, acc) do
    acc = Enum.reduce(attrs, acc, &collect_attr_value(&1, &2, lang))
    collect_children(children, lang, index, acc)
  end

  defp collect_strings(%CData{children: children}, lang, index, acc),
    do: collect_children(children, lang, index, acc)

  defp collect_strings(_other, _lang, index, acc), do: {index, acc}

  defp collect_children(children, lang, index, acc) do
    Enum.reduce(children, {index, acc}, fn child, {index, acc} ->
      collect_strings(child, lang, index, acc)
    end)
  end

  # Attribute values long enough, with no tokenisable start (or only the
  # plain-name start) and containing no attribute-value token.
  defp collect_attr_value(%Attribute{name: name, value: value}, acc, lang) do
    if byte_size(value) > @strtbl_min do
      start = Tables.attr_from_xml(lang, Tree.element_name(name), value)

      if (start == nil or elem(start, 1) == value) and
           not Tables.contains_attr_value?(lang, value),
         do: [{value, nil} | acc],
         else: acc
    else
      acc
    end
  end

  # wbxml_strtbl_check_references: count exact duplicates (first-occurrence
  # order), add those seen more than once to the table, return the others.
  defp check_references(state, strings) do
    {order, counts} =
      Enum.reduce(strings, {[], %{}}, fn {string, source}, {order, counts} ->
        case counts do
          %{^string => {count, source0}} -> {order, %{counts | string => {count + 1, source0}}}
          _ -> {[string | order], Map.put(counts, string, {1, source})}
        end
      end)

    Enum.reduce(Enum.reverse(order), {state, []}, fn string, {state, one_ref} ->
      {count, source} = Map.fetch!(counts, string)

      if count > 1 and byte_size(string) > @strtbl_min do
        {_index, state} = strtbl_add(state, string, source)
        {state, one_ref}
      else
        {state, [{string, source} | one_ref]}
      end
    end)
    |> then(fn {state, one_ref} -> {state, Enum.reverse(one_ref)} end)
  end

  # wbxml_strtbl_add_element: returns the offset of `string`, appending it
  # if it is not in the table yet.
  defp strtbl_add(%State{strtbl: strtbl, strtbl_len: len} = state, string, source) do
    case Enum.find(strtbl, &(&1.string == string)) do
      %{offset: offset} ->
        {offset, state}

      nil ->
        entry = %{string: string, offset: len, source: source}
        {len, %{state | strtbl: strtbl ++ [entry], strtbl_len: len + byte_size(string) + 1}}
    end
  end
end
