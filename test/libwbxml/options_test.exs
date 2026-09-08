defmodule Libwbxml.OptionsTest do
  # Option parsing and result shapes of the public API (Task 2.2 / Task 1.6).
  use ExUnit.Case, async: true

  doctest Libwbxml

  @xml File.read!(Path.expand("../fixtures/ping_status_1.xml", __DIR__))

  test "languages/0 has the 29 upstream languages in WBXMLLanguage order" do
    assert length(Libwbxml.languages()) == 29
    assert List.first(Libwbxml.languages()) == :wml10
    assert List.last(Libwbxml.languages()) == :conml
    assert :activesync in Libwbxml.languages()
    refute :metinf10 in Libwbxml.languages()
    assert Enum.uniq(Libwbxml.languages()) == Libwbxml.languages()
  end

  describe "encode/2" do
    test "default options return a binary" do
      assert {:ok, wbxml} = Libwbxml.encode(@xml)
      assert is_binary(wbxml)
      assert <<0x03, 0x01, 0x6A, _::binary>> = wbxml

      assert Libwbxml.encode(@xml, version: :"1.3", string_table: true, anonymous: true) ==
               Libwbxml.encode(@xml)

      assert Libwbxml.encode([@xml], []) == Libwbxml.encode(@xml)
    end

    test "errors are reason atoms" do
      assert Libwbxml.encode("not xml") == {:error, :xml_parsing_failed}
      assert Libwbxml.encode("<a/>") == {:error, :unknown_xml_language}
    end

    test "non-default options change the output" do
      assert {:ok, <<0x03, 0x01, 0x6A, _::binary>>} = Libwbxml.encode(@xml)

      assert {:ok, <<0x03, 0x00, 0x00, 0x6A, _::binary>>} =
               Libwbxml.encode(@xml, anonymous: false)

      assert {:ok, <<0x02, 0x01, 0x6A, _::binary>>} = Libwbxml.encode(@xml, version: :"1.2")
      assert {:ok, _} = Libwbxml.encode(@xml, string_table: false)
      assert {:ok, _} = Libwbxml.encode(@xml, preserve_whitespace: true)
      assert {:ok, _} = Libwbxml.encode("<Ping xmlns=\"Ping:\"/>", language: :activesync)
    end

    test "invalid arguments and options raise ArgumentError" do
      assert_raise ArgumentError, ~r/expected xml to be a string or iodata/, fn ->
        Libwbxml.encode(42)
      end

      assert_raise ArgumentError, ~r/keyword list/, fn ->
        apply(Libwbxml, :encode, [@xml, :bad])
      end

      assert_raise ArgumentError, ~r/unknown option\(s\) \[:foo\]/, fn ->
        Libwbxml.encode(@xml, foo: 1)
      end

      assert_raise ArgumentError, ~r/:version.*expected one of/, fn ->
        Libwbxml.encode(@xml, version: "1.3")
      end

      assert_raise ArgumentError, ~r/:string_table.*boolean/, fn ->
        Libwbxml.encode(@xml, string_table: 1)
      end

      assert_raise ArgumentError, ~r/:anonymous.*boolean/, fn ->
        Libwbxml.encode(@xml, anonymous: nil)
      end

      assert_raise ArgumentError, ~r/:language.*languages\/0/, fn ->
        Libwbxml.encode(@xml, language: :klingon)
      end
    end

    test "encode!/2 returns the binary or raises Libwbxml.Error" do
      assert is_binary(Libwbxml.encode!(@xml))

      error =
        assert_raise Libwbxml.Error, "Parsing of XML Document Failed", fn ->
          Libwbxml.encode!("nope")
        end

      assert error.reason == :xml_parsing_failed
    end
  end

  describe "decode/2" do
    setup do
      {:ok, wbxml} = Libwbxml.encode(@xml)
      %{wbxml: wbxml}
    end

    test "default options return a UTF-8 string", %{
      wbxml: wbxml
    } do
      assert {:ok, xml} = Libwbxml.decode(wbxml)
      assert is_binary(xml)
      assert String.valid?(xml)
      assert String.starts_with?(xml, "<?xml version=\"1.0\"?>\n<!DOCTYPE ActiveSync PUBLIC")
      assert xml =~ "<Status>1</Status>"

      assert Libwbxml.decode(wbxml,
               language: :activesync,
               format: :indent,
               indent: 0,
               charset: nil
             ) ==
               Libwbxml.decode(wbxml)
    end

    test "errors are reason atoms" do
      assert Libwbxml.decode(<<1, 2, 3, 4>>) == {:error, :strtbl_length}
      assert Libwbxml.decode(<<>>) == {:error, :bad_parameter}
    end

    test "non-default options are honoured", %{wbxml: wbxml} do
      # The anonymous document carries no public ID, so nothing to detect.
      assert Libwbxml.decode(wbxml, language: nil) == {:error, :unknown_public_id}
      assert {:ok, "<?xml" <> _ = airsync} = Libwbxml.decode(wbxml, language: :airsync)
      assert airsync =~ ~s(<!DOCTYPE AirSync PUBLIC "-//AIRSYNC//DTD AirSync//EN")

      assert {:ok, compact} = Libwbxml.decode(wbxml, format: :compact)
      refute compact =~ "\n"
      assert {:ok, canonical} = Libwbxml.decode(wbxml, format: :canonical)
      refute canonical =~ "\n"
      assert {:ok, indented} = Libwbxml.decode(wbxml, indent: 2)
      assert indented =~ "\n  <Status>1</Status>\n"

      # The document declares UTF-8, so the fallback charset is unused.
      for charset <- ["UTF-8", :iso_8859_1, 106] do
        assert Libwbxml.decode(wbxml, charset: charset) == Libwbxml.decode(wbxml)
      end

      assert {:ok, _} = Libwbxml.decode(wbxml, preserve_whitespace: true)
    end

    test "invalid arguments and options raise ArgumentError", %{wbxml: wbxml} do
      assert_raise ArgumentError, ~r/expected wbxml to be a binary/, fn ->
        apply(Libwbxml, :decode, [~c"abc"])
      end

      assert_raise ArgumentError, ~r/unknown option\(s\) \[:version\]/, fn ->
        Libwbxml.decode(wbxml, version: :"1.3")
      end

      assert_raise ArgumentError, ~r/:format.*expected one of/, fn ->
        Libwbxml.decode(wbxml, format: :pretty)
      end

      assert_raise ArgumentError, ~r/:indent.*non-negative integer/, fn ->
        Libwbxml.decode(wbxml, indent: -1)
      end

      assert_raise ArgumentError, ~r/:charset/, fn ->
        Libwbxml.decode(wbxml, charset: "KOI8-R")
      end

      assert_raise ArgumentError, ~r/:charset/, fn -> Libwbxml.decode(wbxml, charset: 42) end

      assert_raise ArgumentError, ~r/:language/, fn ->
        Libwbxml.decode(wbxml, language: "activesync")
      end
    end

    test "decode!/2 returns the string or raises Libwbxml.Error", %{wbxml: wbxml} do
      assert Libwbxml.decode!(wbxml) =~ "<Ping"

      error =
        assert_raise Libwbxml.Error, "Bad String Table Length", fn ->
          Libwbxml.decode!(<<1, 2, 3, 4>>)
        end

      assert error.reason == :strtbl_length
    end
  end
end
