defmodule Libwbxml.Parser do
  @moduledoc """
  WBXML parser: turns a WBXML binary into a `Libwbxml.Tree`.

  Function-by-function port of upstream `wbxml_parser.c` (libwbxml 0.11.10)
  driving the tree callbacks ported in `Libwbxml.Parser.TreeBuilder`. The
  parser is total: every malformed input yields `{:error, reason}` and nothing
  ever raises.

  ## Header

  * The version byte is stored but never validated (upstream only logs a
    warning for versions above 1.3). WBXML 1.0 documents have no charset
    field.
  * The public ID is an `mb_u_int32` token, or `0x00` followed by a string
    table index that is resolved after the string table has been read.
  * A charset of `0` means `opts.charset` if given, else UTF-8; any other
    value must be one of the 15 charsets in `Libwbxml.Charset`
    (`:charset_not_found` otherwise).
  * A string table whose last byte is not `0` gets four `0` bytes appended.
  * `opts.language` forces the language and the document's public ID is then
    ignored. Otherwise the public ID selects the language; an unknown one is
    `:unknown_public_id`.

  ## Body (best-effort mode, as upstream is compiled)

  * Unknown tag and attribute-start tokens become a literal element/attribute
    named `unknown`; unknown attribute-value tokens are an error.
  * `SWITCH_PAGE` keeps separate tag and attribute code pages; a stray
    `SWITCH_PAGE` in element content is tolerated (Nokia 6600 work-around).
  * Extension tokens are only meaningful for WML/WTA (variable references,
    rendered as `$(name:escape)` etc.) and Wireless Village (`EXT_T_0` with
    an extension-value token); in every other language the token byte is
    silently skipped and parsing continues with the next byte.
  * `ENTITY` codes are written with upstream's home-grown UTF-8 scheme (up to
    six bytes, no validation beyond rejecting codes >= 0x80000000). It is
    only correct up to U+FFFF; see `entity_to_utf8/1`.
  * `OPAQUE` content is decoded per language: WV integers and datetimes,
    DRMREL `ds:KeyValue` and SyncML `NextNonce` to base64, OTA attribute
    values to base64. Embedded SyncML DevInf/DDF documents are parsed into
    `Libwbxml.Tree.SubTree` nodes by the tree builder.
  * SI `created`/`si-expires` and EMN `timestamp` attribute values are
    decoded as OMA datetimes.
  * Processing instructions are parsed but not kept, and any bytes after the
    root element (other than PIs) are ignored, as upstream.
  * A string table reference with no string table and index `0` yields
    `xmlns` (upstream's Nokia work-around).

  Strings are converted from the document charset with
  `Libwbxml.Charset.to_utf8/2`, which (unlike the iconv-less upstream build)
  also handles ISO-8859-1, UTF-16 and UCS-2.
  """

  import Bitwise

  alias Libwbxml.{Base64, Charset, Opaque, Tables, Tree}
  alias Libwbxml.Parser.TreeBuilder
  alias Libwbxml.Tables.Language
  alias Libwbxml.Tree.Attribute

  # Global tokens (wbxml_internals.h)
  @switch_page 0x00
  @end_token 0x01
  @entity 0x02
  @str_i 0x03
  @literal 0x04
  @ext_i_0 0x40
  @ext_i_1 0x41
  @ext_i_2 0x42
  @pi 0x43
  @literal_c 0x44
  @ext_t_0 0x80
  @ext_t_1 0x81
  @ext_t_2 0x82
  @str_t 0x83
  @literal_a 0x84
  @ext_0 0xC0
  @ext_1 0xC1
  @ext_2 0xC2
  @opaque_token 0xC3
  @literal_ac 0xC4

  @ext_tokens [@ext_i_0, @ext_i_1, @ext_i_2, @ext_t_0, @ext_t_1, @ext_t_2, @ext_0, @ext_1, @ext_2]
  @literal_tokens [@literal, @literal_a, @literal_c, @literal_ac]

  @token_mask 0x3F
  @with_content 0x40
  @with_attrs 0x80

  @public_id_unknown 0x01
  @version_10 0x00
  @default_charset 106
  @unknown_name "unknown"

  # WML variable substitution (parse_extension)
  @var_begin "$("
  @var_end ")"
  @wml_langs [:wml10, :wml11, :wml12, :wml13, :wtawml12]
  @wv_langs [:wv_csp11, :wv_csp12]
  @syncml_langs [:syncml10, :syncml11, :syncml12]

  # Wireless Village opaque data types by {code page, token} (decode_wv_content).
  @wv_integers [
    {0x00, 0x0B},
    {0x00, 0x0F},
    {0x00, 0x1A},
    {0x00, 0x3C},
    {0x01, 0x1C},
    {0x01, 0x25},
    {0x01, 0x26},
    {0x01, 0x27},
    {0x01, 0x28},
    {0x01, 0x32},
    {0x03, 0x05},
    {0x03, 0x06},
    {0x03, 0x0C},
    {0x03, 0x0D},
    {0x03, 0x0E},
    {0x03, 0x12},
    {0x03, 0x13},
    {0x05, 0x05},
    {0x05, 0x09},
    {0x05, 0x32},
    {0x09, 0x08},
    {0x09, 0x0A}
  ]
  @wv_datetimes [{0x00, 0x11}, {0x06, 0x1A}]

  defmodule State do
    @moduledoc false
    # The mutable fields of upstream's `WBXMLParser`, threaded through the
    # parse functions. `rest` replaces `pos`.
    defstruct rest: <<>>,
              version: 0,
              public_id: 0x01,
              public_id_index: nil,
              charset: 0,
              meta_charset: nil,
              strtbl: nil,
              lang: nil,
              lang_forced: nil,
              current_tag: nil,
              tag_page: 0,
              attr_page: 0,
              builder: nil
  end

  @type reason :: Libwbxml.Error.reason()

  @typedoc """
  Parser options: `:language` forces the language (`nil` detects it from the
  public ID); `:charset` is the MIBenum to assume when the document declares
  none (`nil` means UTF-8). Other keys are ignored.
  """
  @type opts :: %{
          optional(:language) => atom() | nil,
          optional(:charset) => non_neg_integer() | nil
        }

  @doc """
  Parses a WBXML document with the language detected from its public ID and
  UTF-8 as the fallback charset. Same as `parse(wbxml, %{})`.
  """
  @spec parse(binary()) :: {:ok, Tree.t()} | {:error, reason()}
  def parse(wbxml), do: parse(wbxml, %{})

  @doc """
  Parses a WBXML document into a `Libwbxml.Tree`.

  `opts` is the validated option map of `Libwbxml.decode/2` (see `t:opts/0`).
  An empty binary is `{:error, :bad_parameter}`, as upstream's converter
  rejects it before the parser (whose own `:empty_wbxml` is thus never seen).

      iex> {:ok, tree} = Libwbxml.Parser.parse(<<0x03, 0x01, 0x6A, 0x00, 0x00, 0x0D, 0x45, 0x00, 0x00, 0x4E, 0x03, ?1, 0x00, 0x01, 0x01>>, %{language: :activesync})
      iex> Libwbxml.Tree.element_name(tree.root)
      "Ping"
  """
  @spec parse(binary(), opts()) :: {:ok, Tree.t()} | {:error, reason()}
  def parse(wbxml, opts) when is_binary(wbxml) and is_map(opts) do
    if wbxml == <<>> do
      {:error, :bad_parameter}
    else
      state = %State{
        rest: wbxml,
        lang_forced: Map.get(opts, :language),
        meta_charset: Map.get(opts, :charset)
      }

      try do
        {:ok, do_parse(state)}
      catch
        {:wbxml_error, reason} -> {:error, reason}
      end
    end
  end

  # wbxml_parser_parse()
  defp do_parse(state) do
    state =
      state
      |> parse_version()
      |> parse_publicid()
      |> parse_charset()
      |> parse_strtbl()
      |> check_public_id()

    builder = TreeBuilder.new(state.lang.lang, state.charset)
    state = parse_body(%{state | builder: builder})
    unwrap(TreeBuilder.finish(state.builder))
  end

  ## Public helpers

  @doc """
  Decodes a WBXML multi-byte unsigned integer from the start of `binary`.

  As upstream, at most five bytes are read (`:unvalid_mbuint32` if the fifth
  still has its continuation bit), the accumulator is 32 bits wide (larger
  values wrap silently) and running out of bytes is `:end_of_buffer`.

      iex> Libwbxml.Parser.decode_mb_uint32(<<0x84, 0x80, 0x01, 0xFF>>)
      {:ok, 65537, <<0xFF>>}
      iex> Libwbxml.Parser.decode_mb_uint32(<<0x80, 0x80>>)
      {:error, :end_of_buffer}
  """
  @spec decode_mb_uint32(binary()) ::
          {:ok, non_neg_integer(), binary()} | {:error, :end_of_buffer | :unvalid_mbuint32}
  def decode_mb_uint32(binary) when is_binary(binary), do: decode_mb_uint32(binary, 0, 0)

  defp decode_mb_uint32(_binary, _acc, 5), do: {:error, :unvalid_mbuint32}

  defp decode_mb_uint32(<<byte, rest::binary>>, acc, count) do
    acc = (acc <<< 7 ||| (byte &&& 0x7F)) &&& 0xFFFFFFFF

    if (byte &&& 0x80) == 0,
      do: {:ok, acc, rest},
      else: decode_mb_uint32(rest, acc, count + 1)
  end

  defp decode_mb_uint32(<<>>, _acc, _count), do: {:error, :end_of_buffer}

  @doc """
  Encodes an `ENTITY` code as UTF-8 the way `parse_entity` does: codes below
  0x80 are one byte (code 0 gives the empty string), larger codes use the
  original up-to-six-byte UTF-8 scheme without any validity check, and codes
  at or above 0x80000000 are `:invalid_unicode`.

  NOTE(upstream-quirk): upstream emits continuation bytes only while the
  remaining code is >= 0x40, then ORs the rest into the lead-byte mask for
  that byte count. That is correct up to U+FFFF but produces invalid bytes
  for code points whose top bits do not fit, e.g. U+1F600 becomes
  `FF 98 80`. Reproduced as is.

      iex> Libwbxml.Parser.entity_to_utf8(0xE9)
      {:ok, "é"}
      iex> Libwbxml.Parser.entity_to_utf8(0x1F600)
      {:ok, <<0xFF, 0x98, 0x80>>}
      iex> Libwbxml.Parser.entity_to_utf8(0x80000000)
      {:error, :invalid_unicode}
  """
  @spec entity_to_utf8(non_neg_integer()) :: {:ok, binary()} | {:error, :invalid_unicode}
  def entity_to_utf8(code) when is_integer(code) and code >= 0x80000000,
    do: {:error, :invalid_unicode}

  def entity_to_utf8(0), do: {:ok, <<>>}
  def entity_to_utf8(code) when is_integer(code) and code < 0x80, do: {:ok, <<code>>}

  def entity_to_utf8(code) when is_integer(code) and code >= 0 do
    {:ok, utf8_tail(code, <<>>, 0)}
  end

  @utf8_masks {0xFC, 0xF8, 0xF0, 0xE0, 0xC0}

  defp utf8_tail(code, tail, count) when code >= 0x40,
    do: utf8_tail(code >>> 6, <<0x80 ||| (code &&& 0x3F), tail::binary>>, count + 1)

  defp utf8_tail(code, tail, count),
    do: <<elem(@utf8_masks, 5 - count) ||| code, tail::binary>>

  @doc """
  The Wireless Village data type of the opaque content of the tag at
  `{page, token}` (`decode_wv_content`): `:integer`, `:datetime` or
  `:string`.
  """
  @spec wv_data_type(byte(), byte()) :: :integer | :datetime | :string
  def wv_data_type(page, token) do
    cond do
      {page, token} in @wv_integers -> :integer
      {page, token} in @wv_datetimes -> :datetime
      true -> :string
    end
  end

  @doc """
  Language-specific decoding of `OPAQUE` element content
  (`decode_opaque_content`). `current_tag` is the tag entry of the element
  whose content this is (`nil` when unknown, literal, or after a child
  element, as upstream resets it).

  * WV-CSP: integers and datetimes per `wv_data_type/2`, else unchanged.
  * DRMREL `ds:KeyValue` (page 0, token 0x0C) and SyncML `NextNonce` (page
    1, token 0x10): base64 (`:b64_enc` when empty).
  * everything else: unchanged.
  """
  @spec decode_opaque_content(atom(), map() | nil, binary()) ::
          {:ok, binary()} | {:error, reason()}
  def decode_opaque_content(lang, current_tag, data) when is_binary(data) do
    case lang do
      l when l in @wv_langs ->
        decode_wv_content(current_tag, data)

      :drmrel10 ->
        if match?(%{page: 0x00, token: 0x0C}, current_tag),
          do: base64_value(data),
          else: {:ok, data}

      l when l in @syncml_langs ->
        if match?(%{page: 0x01, token: 0x10}, current_tag),
          do: base64_value(data),
          else: {:ok, data}

      _other ->
        {:ok, data}
    end
  end

  @doc """
  Language-specific decoding of an `OPAQUE` attribute value
  (`decode_opaque_attr_value`): OTA Settings values (Nokia icons) are
  base64-encoded (`:b64_enc` when empty); everything else is unchanged.
  """
  @spec decode_opaque_attr_value(atom(), binary()) :: {:ok, binary()} | {:error, reason()}
  def decode_opaque_attr_value(:ota_settings, data) when is_binary(data), do: base64_value(data)
  def decode_opaque_attr_value(_lang, data) when is_binary(data), do: {:ok, data}

  defp decode_wv_content(nil, data), do: {:ok, data}

  defp decode_wv_content(%{page: page, token: token}, data) do
    case wv_data_type(page, token) do
      :integer -> Opaque.decode_wv_integer(data)
      :datetime -> Opaque.decode_wv_datetime(data)
      :string -> {:ok, data}
    end
  end

  # decode_base64_value(): wbxml_base64_encode() returns NULL for empty input.
  defp base64_value(<<>>), do: {:error, :b64_enc}
  defp base64_value(data), do: {:ok, Base64.encode(data)}

  ## Errors

  defp fail(reason), do: throw({:wbxml_error, reason})

  defp unwrap({:ok, value}), do: value
  defp unwrap({:error, reason}), do: fail(reason)

  ## Header

  # parse_version()
  defp parse_version(state) do
    {version, state} = uint8(state)
    %{state | version: version}
  end

  # parse_publicid(): publicid = mb_u_int32 | ( zero index )
  defp parse_publicid(%State{rest: <<0x00, rest::binary>>} = state) do
    {index, state} = mb_uint32(%{state | rest: rest})
    # The index lands in a signed 32-bit field upstream; only -1 means "none".
    %{state | public_id_index: if(index == 0xFFFFFFFF, do: nil, else: index)}
  end

  defp parse_publicid(%State{rest: <<_, _::binary>>} = state) do
    {public_id, state} = mb_uint32(state)
    %{state | public_id: public_id}
  end

  defp parse_publicid(_state), do: fail(:end_of_buffer)

  # parse_charset() for WBXML >= 1.1, then the wbxml_parser_parse() fallback
  # for documents that still have no charset (WBXML 1.0).
  defp parse_charset(%State{version: @version_10} = state) do
    %{state | charset: state.meta_charset || @default_charset}
  end

  defp parse_charset(state) do
    {charset, state} = mb_uint32(state)
    charset = if charset == 0, do: state.meta_charset || @default_charset, else: charset

    case Charset.name(charset) do
      {:ok, _name} -> %{state | charset: charset}
      :error -> fail(:charset_not_found)
    end
  end

  # parse_strtbl(): strtbl = length *byte
  defp parse_strtbl(%State{rest: rest} = state) do
    case decode_mb_uint32(rest) do
      # Any failure to read the length is reported as end of buffer upstream.
      {:error, _reason} ->
        fail(:end_of_buffer)

      {:ok, 0, rest} ->
        %{state | rest: rest}

      {:ok, len, rest} when len > byte_size(rest) ->
        fail(:strtbl_length)

      {:ok, len, rest} ->
        <<table::binary-size(^len), rest::binary>> = rest
        %{state | strtbl: terminate_strtbl(table), rest: rest}
    end
  end

  # "Some phones doesn't terminate the String Table with a null char"
  defp terminate_strtbl(table) do
    if :binary.last(table) == 0, do: table, else: table <> <<0, 0, 0, 0>>
  end

  # check_public_id(). Case 1: the forced language wins whatever the document
  # says (an unknown forced language falls through to the document's public
  # ID, as upstream's main-table scan simply finds nothing).
  defp check_public_id(%State{lang_forced: lang} = state) when lang != nil do
    case Tables.get(lang) do
      %Language{} = table -> %{state | lang: table}
      nil -> check_public_id(%{state | lang_forced: nil})
    end
  end

  defp check_public_id(%State{public_id: public_id} = state)
       when public_id != @public_id_unknown do
    case Tables.get_by_wbxml_public_id(public_id) do
      %Language{} = lang -> %{state | lang: lang}
      nil -> fail(:unknown_public_id)
    end
  end

  defp check_public_id(%State{public_id_index: index} = state) when index != nil do
    with {:ok, public_id} <- strtbl_reference(state, index),
         %Language{} = lang <- Tables.get_by_xml_public_id(public_id) do
      %{state | lang: lang}
    else
      _ -> fail(:unknown_public_id)
    end
  end

  defp check_public_id(_state), do: fail(:unknown_public_id)

  ## Body

  # parse_body(): body = *pi element *pi
  defp parse_body(state) do
    state |> parse_pis() |> parse_element() |> parse_pis()
  end

  defp parse_pis(%State{rest: <<@pi, _::binary>>} = state), do: state |> parse_pi() |> parse_pis()
  defp parse_pis(state), do: state

  # parse_pi(): pi = PI attrStart *attrValue END. The tree callback for PIs is
  # a no-op upstream, so the PI is parsed (for its errors) and dropped.
  defp parse_pi(state) do
    state = skip(state, 1)
    {_name, prefix, state} = parse_attr_start(state)
    {_value, state} = parse_pi_values(state, [prefix || ""])
    skip(state, 1)
  end

  defp parse_pi_values(%State{rest: <<@end_token, _::binary>>} = state, acc),
    do: {IO.iodata_to_binary(acc), state}

  defp parse_pi_values(state, acc) do
    {value, state} = parse_attr_value(state)
    parse_pi_values(state, [acc, value || ""])
  end

  # parse_element(): element = ([switchPage] stag) [ 1*attribute END ] [ *content END ]
  defp parse_element(state) do
    state = maybe_switch_page(state, :tag)
    {tag, name, state} = parse_stag(state)

    state =
      case name do
        {:token, entry} -> %{state | current_tag: entry}
        {:literal, _} -> state
      end

    {attrs, state} =
      if (tag &&& @with_attrs) != 0, do: parse_attributes(state, []), else: {[], state}

    state = builder(state, &TreeBuilder.start_element(&1, name, attrs))

    state =
      if (tag &&& @with_content) != 0, do: parse_contents(state), else: state

    state = builder(state, &TreeBuilder.end_element/1)
    %{state | current_tag: nil}
  end

  # There must be at least one attribute, then attributes until END.
  defp parse_attributes(state, acc) do
    {attr, state} = parse_attribute(state)
    acc = [attr | acc]

    case state.rest do
      <<@end_token, rest::binary>> -> {Enum.reverse(acc), %{state | rest: rest}}
      _ -> parse_attributes(state, acc)
    end
  end

  # *content END; text reaches the tree only when non-empty.
  defp parse_contents(%State{rest: <<@end_token, rest::binary>>} = state),
    do: %{state | rest: rest}

  defp parse_contents(state) do
    {content, state} = parse_content(state)

    state =
      case content do
        nil -> state
        <<>> -> state
        text -> characters(state, text)
      end

    parse_contents(state)
  end

  defp characters(%State{charset: charset} = state, text) do
    parse_embedded = fn bytes -> parse(bytes, %{language: nil, charset: charset}) end
    builder(state, &TreeBuilder.characters(&1, text, parse_embedded))
  end

  defp builder(%State{builder: builder} = state, fun) do
    %{state | builder: unwrap(fun.(builder))}
  end

  # parse_switch_page(): switchPage = SWITCH_PAGE pageindex
  defp maybe_switch_page(%State{rest: <<@switch_page, _::binary>>} = state, space),
    do: parse_switch_page(state, space)

  defp maybe_switch_page(state, _space), do: state

  defp parse_switch_page(state, space) do
    {page, state} = state |> skip(1) |> uint8()

    case space do
      :tag -> %{state | tag_page: page}
      :attr -> %{state | attr_page: page}
    end
  end

  # parse_stag(): stag = TAG | (literalTag index)
  defp parse_stag(%State{rest: <<token, _::binary>>} = state) when token in @literal_tokens do
    {mask, name, state} = parse_literal(state)
    {mask, {:literal, name}, state}
  end

  defp parse_stag(state), do: parse_tag(state)

  # parse_tag(): unknown tokens give a literal "unknown" element (best effort).
  defp parse_tag(state) do
    {tag, state} = uint8(state)
    %Language{} = lang = state.lang
    if lang.tags == [], do: fail(:tag_table_undefined)

    name =
      case Tables.tag_from_token(lang, state.tag_page, tag &&& @token_mask) do
        nil -> {:literal, @unknown_name}
        entry -> {:token, entry}
      end

    {tag, name, state}
  end

  # parse_attribute(): attribute = attrStart *attrValue
  defp parse_attribute(state) do
    {name, prefix, state} = parse_attr_start(state)
    {value, state} = parse_attr_values(state, [prefix || ""])
    value = decode_attr_value(state.lang.lang, name, value)
    {%Attribute{name: name, value: value}, state}
  end

  defp parse_attr_values(state, acc) do
    if attr_value?(state) do
      {value, state} = parse_attr_value(state)
      parse_attr_values(state, [acc, value || ""])
    else
      {IO.iodata_to_binary(acc), state}
    end
  end

  # SI 1.0 'created'/'si-expires' and EMN 1.0 'timestamp' carry OMA datetimes.
  defp decode_attr_value(_lang, _name, <<>>), do: <<>>

  defp decode_attr_value(:si10, {:token, %{page: 0x00, token: token}}, value)
       when token in [0x0A, 0x10],
       do: unwrap(Opaque.decode_datetime(value))

  defp decode_attr_value(:emn10, {:token, %{page: 0x00, token: 0x05}}, value),
    do: unwrap(Opaque.decode_datetime(value))

  defp decode_attr_value(_lang, _name, value), do: value

  # is_attr_value(): attrValue = ([switchPage] ATTRVALUE | string | extension | entity | opaque)
  defp attr_value?(%State{rest: rest} = state) do
    case rest do
      <<>> -> false
      <<@switch_page, _, next, _::binary>> when (next &&& 0x80) == 0x80 -> true
      <<@switch_page, _, _, _::binary>> -> extension?(state)
      <<@switch_page, _::binary>> -> false
      <<byte, _::binary>> when (byte &&& 0x80) == 0x80 -> true
      <<byte, _::binary>> when byte in [@str_i, @str_t, @entity, @opaque_token] -> true
      _ -> extension?(state)
    end
  end

  # is_extension(): looks past a SWITCH_PAGE (needs the byte at pos + 2).
  defp extension?(%State{rest: rest}) do
    case rest do
      <<@switch_page, _, byte, _::binary>> -> byte in @ext_tokens
      <<@switch_page, _::binary>> -> false
      <<byte, _::binary>> -> byte in @ext_tokens
      <<>> -> false
    end
  end

  # parse_content(): content = element | string | extension | entity | pi | opaque
  defp parse_content(%State{rest: <<>>}), do: fail(:end_of_buffer)

  defp parse_content(%State{rest: <<byte, _::binary>>} = state) do
    cond do
      extension?(state) ->
        parse_extension(state, :tag)

      byte == @entity ->
        parse_entity(state)

      byte in [@str_i, @str_t] ->
        parse_string(state)

      byte == @opaque_token ->
        {data, state} = parse_opaque(state)
        {unwrap(decode_opaque_content(state.lang.lang, state.current_tag, data)), state}

      byte == @pi ->
        {nil, parse_pi(state)}

      # Nokia 6600 bug: switch pages in wrong places.
      byte == @switch_page ->
        {nil, parse_switch_page(state, :tag)}

      true ->
        {nil, parse_element(state)}
    end
  end

  # parse_string(): string = inline | tableref
  defp parse_string(%State{rest: <<@str_i, rest::binary>>} = state),
    do: parse_termstr(%{state | rest: rest})

  defp parse_string(%State{rest: <<@str_t, rest::binary>>} = state) do
    {index, state} = mb_uint32(%{state | rest: rest})
    {unwrap(strtbl_reference(state, index)), state}
  end

  defp parse_string(_state), do: fail(:string_expected)

  # parse_extension(): extension = [switchPage] (( EXT_I termstr ) | ( EXT_T index ) | EXT)
  defp parse_extension(state, space) do
    state = maybe_switch_page(state, space)
    {token, state} = uint8(state)

    case state.lang.lang do
      lang when lang in @wml_langs -> parse_wml_extension(state, token)
      lang when lang in @wv_langs -> parse_wv_extension(state, token)
      # "Extension tokens not allowed with this Document": the token is skipped.
      _other -> {nil, state}
    end
  end

  # WML variable substitution: $(name), $(name:escape), $(name:unesc), $(name:noesc)
  defp parse_wml_extension(state, token) do
    {variable, state} =
      case token do
        t when t in [@ext_0, @ext_1, @ext_2] ->
          {nil, state}

        t when t in [@ext_i_0, @ext_i_1, @ext_i_2] ->
          parse_termstr(state)

        t when t in [@ext_t_0, @ext_t_1, @ext_t_2] ->
          {index, state} = mb_uint32(state)
          {unwrap(strtbl_reference(state, index)), state}

        _ ->
          fail(:unknown_extension_token)
      end

    case variable do
      nil ->
        {nil, state}

      _ ->
        suffix =
          case token do
            t when t in [@ext_i_0, @ext_t_0] -> ":escape"
            t when t in [@ext_i_1, @ext_t_1] -> ":unesc"
            t when t in [@ext_i_2, @ext_t_2] -> ":noesc"
          end

        {@var_begin <> variable <> suffix <> @var_end, state}
    end
  end

  # Wireless Village: only EXT_T_0 carries an extension-value token.
  defp parse_wv_extension(state, @ext_t_0) do
    {value, state} = mb_uint32(state)
    if state.lang.ext_values == [], do: fail(:ext_value_table_undefined)

    case Tables.ext_from_token(state.lang, value) do
      nil -> {nil, state}
      %{value: text} -> {text, state}
    end
  end

  defp parse_wv_extension(state, _token), do: {nil, state}

  # parse_entity(): entity = ENTITY entcode
  defp parse_entity(state) do
    {code, state} = state |> skip(1) |> mb_uint32()
    {unwrap(entity_to_utf8(code)), state}
  end

  # parse_opaque(): opaque = OPAQUE length *byte
  defp parse_opaque(state) do
    {len, state} = state |> skip(1) |> mb_uint32()

    case state.rest do
      <<data::binary-size(^len), rest::binary>> -> {data, %{state | rest: rest}}
      _ -> fail(:bad_opaque_length)
    end
  end

  # parse_literal(): ( literalTag index ), returning the tag mask and the name.
  defp parse_literal(state) do
    {token, state} = uint8(state)
    {index, state} = mb_uint32(state)
    name = unwrap(strtbl_reference(state, index))

    mask =
      case token do
        @literal -> @token_mask
        @literal_c -> @with_content
        @literal_a -> @with_attrs
        @literal_ac -> @with_content ||| @with_attrs
        _ -> fail(:internal)
      end

    {mask, name, state}
  end

  # parse_attr_start(): attrStart = ([switchPage] ATTRSTART) | ( LITERAL index )
  defp parse_attr_start(%State{rest: <<@literal, _::binary>>} = state) do
    {_mask, name, state} = parse_literal(state)
    {{:literal, name}, nil, state}
  end

  defp parse_attr_start(state) do
    state = maybe_switch_page(state, :attr)
    {token, state} = uint8(state)
    %Language{} = lang = state.lang
    if lang.attrs == [], do: fail(:attr_table_undefined)

    case Tables.attr_from_token(lang, state.attr_page, token) do
      nil -> {{:literal, @unknown_name}, nil, state}
      entry -> {{:token, entry}, entry.value_prefix, state}
    end
  end

  # parse_attr_value(): attrValue = ([switchPage] ATTRVALUE) | string | extension | entity | opaque
  defp parse_attr_value(%State{rest: rest} = state) do
    if extension?(state) do
      parse_extension(state, :attr)
    else
      case rest do
        <<@entity, _::binary>> ->
          parse_entity(state)

        <<byte, _::binary>> when byte in [@str_i, @str_t] ->
          parse_string(state)

        <<@opaque_token, _::binary>> ->
          {data, state} = parse_opaque(state)
          {unwrap(decode_opaque_attr_value(state.lang.lang, data)), state}

        _ ->
          parse_attr_value_token(state)
      end
    end
  end

  defp parse_attr_value_token(state) do
    state = maybe_switch_page(state, :attr)
    {token, state} = uint8(state)
    %Language{} = lang = state.lang
    if lang.attr_values == [], do: fail(:attr_value_table_undefined)

    case Tables.attr_value_from_token(lang, state.attr_page, token) do
      nil -> fail(:unknown_attr_value)
      %{value: value} -> {value, state}
    end
  end

  # parse_termstr(): a NUL-terminated string in the document charset.
  defp parse_termstr(%State{rest: rest, charset: charset} = state) do
    {bytes, rest} = split_terminated(rest, charset)
    {unwrap(Charset.to_utf8(bytes, charset)), %{state | rest: rest}}
  end

  defp split_terminated(binary, charset) do
    case Charset.split_terminated(binary, charset) do
      {:ok, bytes, rest} -> {bytes, rest}
      {:error, reason} -> fail(reason)
    end
  end

  # get_strtbl_reference()
  defp strtbl_reference(%State{strtbl: nil}, 0) do
    # Nokia work-around: no string table and index 0 means "xmlns".
    {:ok, "xmlns"}
  end

  defp strtbl_reference(%State{strtbl: nil}, _index), do: {:error, :null_string_table}

  defp strtbl_reference(%State{strtbl: strtbl, charset: charset}, index) do
    if index >= byte_size(strtbl) do
      {:error, :invalid_strtbl_index}
    else
      tail = binary_part(strtbl, index, byte_size(strtbl) - index)

      with {:ok, bytes, _rest} <- Charset.split_terminated(tail, charset) do
        Charset.to_utf8(bytes, charset)
      end
    end
  end

  ## Basic types

  # parse_uint8()
  defp uint8(%State{rest: <<byte, rest::binary>>} = state), do: {byte, %{state | rest: rest}}
  defp uint8(_state), do: fail(:end_of_buffer)

  # parse_mb_uint32()
  defp mb_uint32(%State{rest: rest} = state) do
    case decode_mb_uint32(rest) do
      {:ok, value, rest} -> {value, %{state | rest: rest}}
      {:error, reason} -> fail(reason)
    end
  end

  # Skips `n` bytes already known to be present.
  defp skip(%State{rest: rest} = state, n) do
    <<_::binary-size(^n), rest::binary>> = rest
    %{state | rest: rest}
  end
end
