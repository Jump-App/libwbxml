defmodule Libwbxml.Upstream.GoldenCases do
  @moduledoc false
  # Expands `test/fixtures/upstream/manifest.exs` into the list of golden cases
  # that `Libwbxml.Upstream.GoldenTest` turns into tests at compile time.
  #
  # Every case is a map:
  #   :key        manifest key, e.g. "si/si-001.xml"
  #   :dir        upstream dir ("si") or "project" for test/fixtures/*.xml
  #   :op         :encode | :decode
  #   :variant    :wbxml | :nostrtbl | :anon | :wbxml_xml | :anon_wbxml_xml |
  #               :compact | :canonical | :indent2
  #   :status     :ok | {:error, atom, message}
  #   :input      absolute path of the input (XML for encode, WBXML for decode)
  #   :golden     absolute path of the expected output
  #   :opts       keyword list passed to Libwbxml.encode/2 or decode/2

  alias Libwbxml.TestFixtures, as: Fixtures

  # Encode variants: golden name -> Libwbxml.encode/2 options.
  #   .wbxml          xml2wbxml (defaults)  -> string table on, public ID on
  #   .nostrtbl.wbxml xml2wbxml -n          -> string table off, public ID on
  #   .anon.wbxml     xml2wbxml -a          -> Libwbxml.encode/2 defaults (anonymous)
  @encode_variants [
    wbxml: [anonymous: false],
    nostrtbl: [anonymous: false, string_table: false],
    anon: []
  ]

  # Decode variants: golden name -> {wbxml source variant, extra decode/2 options}.
  #   .wbxml.xml           wbxml2xml [-l L]  (indent, delta 0; -l only when :decode_lang_flag)
  #   .anon.wbxml.xml      wbxml2xml -l L    on the .anon.wbxml (Libwbxml.decode/2 defaults)
  #   .wbxml.compact.xml   wbxml2xml -m 0
  #   .wbxml.canonical.xml wbxml2xml -m 2
  #   .wbxml.indent2.xml   wbxml2xml -i 2
  @decode_variants [
    wbxml_xml: {:wbxml, []},
    anon_wbxml_xml: {:anon, []},
    compact: {:wbxml, [format: :compact]},
    canonical: {:wbxml, [format: :canonical]},
    indent2: {:wbxml, [format: :indent, indent: 2]}
  ]

  # Upstream `wbxml_errors.c` messages -> `Libwbxml.Error` reason atoms.
  @error_atoms %{
    "Attribute Table Undefined" => :attr_table_undefined,
    "Bad Datetime Format" => :bad_datetime,
    "Bad Parameter" => :bad_parameter,
    "Internal Error" => :internal,
    "Languages Table Undefined" => :lang_table_undefined,
    "Not Enough Memory" => :not_enough_memory,
    "Not Implemented" => :not_implemented,
    "Tag Table Undefined" => :tag_table_undefined,
    "Failed to encode Base64" => :b64_enc,
    "Failed to decode Base64" => :b64_dec,
    "Bad Wireless-Village Date and Time Format" => :wv_datetime_format,
    "No built-in charset converter (Compiled without libiconv)" => :no_charset_conv,
    "Bad string length, can't convert" => :charset_str_len,
    "Attribute Value Table Undefined" => :attr_value_table_undefined,
    "Bad Literal Index" => :bad_literal_index,
    "Not NULL Terminated String in String Table" => :bad_null_terminated_string_in_string_table,
    "Bad Opaque Length" => :bad_opaque_length,
    "Empty WBXML" => :empty_wbxml,
    "Unexpected End Of WBXML Buffer" => :end_of_buffer,
    "Entity Code Overflow" => :entity_code_overflow,
    "Extension Value Table Undefined" => :ext_value_table_undefined,
    "Invalid String Table Index" => :invalid_strtbl_index,
    "Literal Not NULL Terminated in String Table" => :literal_not_null_terminated_in_string_table,
    "Not NULL Terminated Inline String" => :not_null_terminated_inline_string,
    "Null Parser" => :null_parser,
    "No String Table In Document" => :null_string_table,
    "String Expected" => :string_expected,
    "Bad String Table Length" => :strtbl_length,
    "Unknown Attribute" => :unknown_attr,
    "Unknown Attribute Value" => :unknown_attr_value,
    "Unknown Extension Token" => :unknown_extension_token,
    "Unknown Extension Value token" => :unknown_extension_value,
    "Unknown Public ID" => :unknown_public_id,
    "Unknown Tag" => :unknown_tag,
    "Unvalid MultiByte UINT32" => :unvalid_mbuint32,
    "Wireless-Village Integer Overflow" => :wv_integer_overflow,
    "Can't append data to output buffer" => :encoder_append_data,
    "String Table generation disabled: can't encode Literal" => :strtbl_disabled,
    "The XML language is unknown." => :unknown_xml_language,
    "XML Node Type not allowed" => :xml_node_not_allowed,
    "NULL XML Attribute Name" => :xml_null_attr_name,
    "Parsing of XML Document Failed" => :xml_parsing_failed,
    "The conversion of a XML DevInf document failed" => :xml_devinf_conv_failed,
    "The character set is unknown." => :charset_unknown,
    "The converter for the character set cannot be initialized." => :charset_conv_init,
    "The character conversion failed." => :charset_conv,
    "The character set cannot be found." => :charset_not_found,
    "Invalid Unicode character detected." => :invalid_unicode
  }

  @doc "Every golden case in the manifest (`:ok` and `{:error, _}` variants only)."
  def all do
    for {key, entry} <- Fixtures.entries(),
        case_ <- cases_for(key, entry),
        do: case_
  end

  defp cases_for(key, entry) do
    dir = Fixtures.dir(key) || "project"
    common = %{key: key, dir: dir, language: entry.language, input: Fixtures.input_path(entry)}

    encodes =
      for {variant, opts} <- @encode_variants,
          status = status(entry, variant),
          status != :skipped do
        Map.merge(common, %{
          op: :encode,
          variant: variant,
          status: status,
          golden: Fixtures.golden_path(entry, variant),
          opts: opts
        })
      end

    decodes =
      for {variant, {source, extra}} <- @decode_variants,
          status = status(entry, variant),
          status != :skipped do
        Map.merge(common, %{
          op: :decode,
          variant: variant,
          status: status,
          input: Fixtures.golden_path(entry, source),
          golden: Fixtures.golden_path(entry, variant),
          opts: [language: decode_language(entry, variant)] ++ extra
        })
      end

    encodes ++ decodes
  end

  # `.anon.wbxml.xml` was always produced with `-l L`; the other decode goldens
  # only when the manifest says so (ota, airsync, *.ddf), otherwise the language
  # comes from the document's public ID (`nil`).
  defp decode_language(%{language: language}, :anon_wbxml_xml), do: language

  defp decode_language(%{language: language, decode_lang_flag: flag}, _variant),
    do: if(flag, do: language, else: nil)

  defp status(entry, variant) do
    case Map.fetch!(entry, variant) do
      :ok ->
        :ok

      :skipped ->
        :skipped

      {:error, message} ->
        atom =
          Map.get(@error_atoms, message) ||
            raise "manifest error message has no atom in #{__MODULE__}: #{inspect(message)}"

        {:error, atom, message}
    end
  end
end

defmodule Libwbxml.Upstream.GoldenTest do
  @moduledoc """
  Byte-exact golden tests against the output of the upstream C reference
  tools, generated at compile time from `test/fixtures/upstream/manifest.exs`.

  One test per fixture x variant. Encode variants compare
  `Libwbxml.encode(xml, opts)` with the `.wbxml` / `.nostrtbl.wbxml` /
  `.anon.wbxml` golden; decode variants compare `Libwbxml.decode(wbxml, opts)`
  with the `.wbxml.xml` / `.anon.wbxml.xml` / `.wbxml.{compact,canonical,indent2}.xml`
  golden (option mapping in `Libwbxml.Upstream.GoldenCases`). Manifest entries
  recorded as `{:error, message}` (the drmrel `-n` cases) assert the matching
  `{:error, atom}` instead.

  The goldens were produced once, with `xml2wbxml` / `wbxml2xml` from
  libwbxml 0.11.10, and are frozen; see `test/fixtures/upstream/manifest.exs`.

  ## Tags

  Every test carries: `:golden`; `:encode` or `:decode`; the fixture directory
  (`:activesync`, `:airsync`, `:conml`, `:ddf`, `:drmrel`, `:emn`, `:ota`,
  `:prov`, `:si`, `:sl`, `:syncml`, `:wv`, or `:project` for
  `test/fixtures/*.xml`); the composite `:<dir>_<op>` (e.g. `:si_decode`); and
  the key-value tags `variant: <variant>` and `fixture: "<manifest key>"`.

  ## Running subsets

  `--only X` runs *every* test tagged `X` and you cannot intersect two tags
  with `--only A --exclude B`, so use the composite/key-value tags:

      mix test test/upstream/golden_test.exs                           # everything
      mix test test/upstream/golden_test.exs --only encode             # all encode goldens
      mix test test/upstream/golden_test.exs --only decode             # all decode goldens
      mix test test/upstream/golden_test.exs --only activesync         # one directory
      mix test test/upstream/golden_test.exs --only si_decode          # one dir, one direction
      mix test test/upstream/golden_test.exs --only variant:compact    # one golden variant
      mix test test/upstream/golden_test.exs --only fixture:si/si-001.xml
  """

  use ExUnit.Case, async: true

  alias Libwbxml.GoldenDiff
  alias Libwbxml.Upstream.GoldenCases

  @moduletag :golden

  for case_ <- GoldenCases.all() do
    %{key: key, dir: dir, op: op, variant: variant, status: status} = case_
    input = case_.input
    golden = case_.golden
    opts = case_.opts

    @tag String.to_atom(dir)
    @tag String.to_atom("#{dir}_#{op}")
    @tag op
    @tag variant: variant, fixture: key

    case status do
      :ok ->
        test "#{key} #{op} #{variant} == #{Path.basename(golden)} with #{inspect(opts)}" do
          input = File.read!(unquote(input))
          expected = File.read!(unquote(golden))
          label = "#{unquote(key)} #{unquote(variant)} (#{unquote(op)} #{inspect(unquote(opts))})"

          case run(unquote(op), input, unquote(opts)) do
            {:ok, actual} ->
              if message = GoldenDiff.explain(label, expected, actual), do: flunk(message)

            other ->
              flunk("#{label}: expected {:ok, binary}, got #{inspect(other, limit: 20)}")
          end
        end

      {:error, atom, message} ->
        test "#{key} #{op} #{variant} fails with #{inspect(atom)} (\"#{message}\")" do
          input = File.read!(unquote(input))
          assert run(unquote(op), input, unquote(opts)) == {:error, unquote(atom)}
        end
    end
  end

  defp run(:encode, xml, opts), do: Libwbxml.encode(xml, opts)
  defp run(:decode, wbxml, opts), do: Libwbxml.decode(wbxml, opts)
end
