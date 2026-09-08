# Port of upstream `test/tools/launchTests.sh` (libwbxml 0.11.10).
#
# For every fixture: XML -> WBXML with the string table disabled (the harness
# sets `-n` once and never clears it), WBXML -> XML forcing the language only
# where the harness does (ota, airsync and pure `.ddf` documents; encoded in
# the manifest as `decode_lang_flag`), then both documents are normalised
# with the port of `normalize_xml.pl` and compared with `diff -b` semantics.
#
# The port was first validated by running this same body through the
# upstream C binaries, which matched the C baseline exactly (215 SUCCEEDED +
# 3 CDATA_ENCAPSULATION); `Libwbxml.encode/2` / `decode/2` must match it too.
#
# Exclusions mirroring upstream: the `drmrel` directory is not run (it cannot
# be encoded without a string table and upstream's CMake lists skip it), and
# `syncml-012.xml`, `syncml-013.xml`, `activesync-032-formatted-base64.xml`
# are only required to convert both ways, not to compare.

defmodule Libwbxml.Upstream.Roundtrip do
  @moduledoc false

  import ExUnit.Assertions

  alias Libwbxml.{TestFixtures, TestNormalize}

  @cdata_skipped ~w(syncml-012.xml syncml-013.xml activesync-032-formatted-base64.xml)

  @doc "Manifest entries the harness runs: everything except `drmrel`."
  def entries do
    Enum.reject(TestFixtures.entries(), fn {key, _entry} -> TestFixtures.dir(key) == "drmrel" end)
  end

  @doc "True for the files upstream converts but does not compare."
  def compare?(key), do: Path.basename(key) not in @cdata_skipped

  @doc """
  Shared test body.

  `encode.(xml)` and `decode.(wbxml, entry)` must return `{:ok, binary}` or
  `{:error, reason}`; `decode` receives the manifest entry so that each
  variant can derive its own language option from `decode_lang_flag`.
  """
  def run(key, entry, encode, decode) do
    xml = File.read!(TestFixtures.input_path(entry))

    wbxml =
      case encode.(xml) do
        {:ok, wbxml} when is_binary(wbxml) ->
          wbxml

        other ->
          flunk("XML -> WBXML failed for #{key}: #{inspect(other)}")
      end

    result =
      case decode.(wbxml, entry) do
        {:ok, result} when is_binary(result) ->
          result

        other ->
          flunk("WBXML -> XML failed for #{key}: #{inspect(other)}")
      end

    if compare?(key) do
      expected = TestNormalize.normalize(xml)
      actual = TestNormalize.normalize(result)

      assert TestNormalize.equal?(expected, actual),
             "round trip of #{key} differs after normalisation (diff -b):\n" <>
               TestNormalize.diff(expected, actual)
    else
      # upstream: CDATA_ENCAPSULATION -- converted both ways, not compared
      assert byte_size(result) > 0
    end
  end
end

defmodule Libwbxml.Upstream.RoundtripTest do
  use ExUnit.Case, async: true

  alias Libwbxml.Upstream.Roundtrip

  @moduletag :roundtrip

  # Option mapping from the harness flags:
  #   encode(xml, string_table: false, anonymous: false)
  #   decode(wbxml, language: <manifest language atom> | nil)
  # `language: nil` means "detect from the public ID", which is what
  # wbxml2xml does without `-l`.
  @encode_opts [string_table: false, anonymous: false]

  for {key, entry} <- Roundtrip.entries() do
    @key key
    @entry entry

    test "roundtrip #{key}" do
      Roundtrip.run(
        @key,
        @entry,
        fn xml -> Libwbxml.encode(xml, @encode_opts) end,
        fn wbxml, entry ->
          language = if entry.decode_lang_flag, do: entry.language, else: nil
          Libwbxml.decode(wbxml, language: language)
        end
      )
    end
  end
end
