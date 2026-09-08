defmodule Libwbxml.ParserTest do
  use ExUnit.Case, async: true

  alias Libwbxml.{Parser, Tree}
  alias Libwbxml.Tree.{Attribute, CData, Element, SubTree, Text}

  doctest Libwbxml.Parser

  # Every expectation below was checked against `wbxml2xml` (libwbxml
  # 0.11.10) on the same bytes; see the vectors in the task report.

  # 03 = WBXML 1.3, 01 = no public ID, 6A = UTF-8, 00 = empty string table.
  @anon_header <<3, 1, 0x6A, 0>>
  # ActiveSync page 0x0D: Ping = 0x05, Status = 0x07.
  @ping_open <<0, 0x0D, 0x45>>

  defp parse!(bin, opts \\ %{language: :activesync}) do
    assert {:ok, %Tree{} = tree} = Parser.parse(bin, opts)
    tree
  end

  defp name(%{name: {:token, %{name: name}}}), do: {:token, name}
  defp name(%{name: {:literal, name}}), do: {:literal, name}

  defp text(%Element{children: [%Text{data: data}]}), do: data

  # Follows the first child `depth` times.
  defp descend(node, 0), do: node
  defp descend(%Element{children: [child | _]}, depth), do: descend(child, depth - 1)

  describe "decode_mb_uint32/1" do
    test "reads 7-bit groups until a byte without the continuation bit" do
      assert Parser.decode_mb_uint32(<<0, 9>>) == {:ok, 0, <<9>>}
      assert Parser.decode_mb_uint32(<<0x7F>>) == {:ok, 127, <<>>}
      assert Parser.decode_mb_uint32(<<0x81, 0>>) == {:ok, 128, <<>>}
      assert Parser.decode_mb_uint32(<<0x84, 0x80, 0x01, 0xFF>>) == {:ok, 65537, <<0xFF>>}
    end

    test "accumulates in 32 bits and reads at most five bytes" do
      assert Parser.decode_mb_uint32(<<0xFF, 0xFF, 0xFF, 0xFF, 0x7F>>) == {:ok, 0xFFFFFFFF, <<>>}

      assert Parser.decode_mb_uint32(<<0x80, 0x80, 0x80, 0x80, 0x80, 0>>) ==
               {:error, :unvalid_mbuint32}

      assert Parser.decode_mb_uint32(<<0x80, 0x80>>) == {:error, :end_of_buffer}
      assert Parser.decode_mb_uint32(<<>>) == {:error, :end_of_buffer}
    end
  end

  describe "header" do
    test "an empty document is a bad parameter (rejected by the converter upstream)" do
      assert Parser.parse(<<>>) == {:error, :bad_parameter}
      assert Parser.parse(<<>>, %{language: :activesync}) == {:error, :bad_parameter}
    end

    test "WBXML 1.0 has no charset field" do
      tree = parse!(<<0, 1, 0>> <> @ping_open <> <<3, "x", 0, 1>>)
      assert tree.orig_charset == 106
      assert text(tree.root) == "x"
    end

    test "the version byte is not validated" do
      assert {:ok, _} =
               Parser.parse(<<9, 1, 0x6A, 0>> <> @ping_open <> <<1>>, %{language: :activesync})
    end

    test "an unknown charset is rejected" do
      assert Parser.parse(<<3, 1, 42, 0>> <> @ping_open <> <<1>>, %{language: :activesync}) ==
               {:error, :charset_not_found}
    end

    test "charset 0 falls back to the option, then UTF-8" do
      doc = <<3, 1, 0, 0>> <> @ping_open <> <<3, 0xE9, 0, 1>>

      tree = parse!(doc, %{language: :activesync, charset: 4})
      assert tree.orig_charset == 4
      assert text(tree.root) == "é"

      # Without a fallback the bytes pass through as (invalid) UTF-8, as upstream.
      tree = parse!(doc, %{language: :activesync, charset: nil})
      assert tree.orig_charset == 106
      assert text(tree.root) == <<0xE9>>
    end

    test "a declared charset is converted (ISO-8859-1, UTF-16)" do
      assert parse!(<<3, 1, 4, 0>> <> @ping_open <> <<3, 0xE9, 0, 1>>).root |> text() == "é"

      utf16 = <<3, 1, 0x87, 0x77, 0>> <> @ping_open <> <<3, 0, ?h, 0, ?i, 0, 0, 1>>
      tree = parse!(utf16)
      assert tree.orig_charset == 1015
      assert text(tree.root) == "hi"
    end

    test "a string table longer than the document is rejected" do
      assert Parser.parse(<<3, 1, 0x6A, 9, "abc", 0>>, %{language: :activesync}) ==
               {:error, :strtbl_length}
    end

    test "an unreadable string table length is an end of buffer, an unreadable public ID is not" do
      assert Parser.parse(<<3, 1, 0x6A, 0x80, 0x80, 0x80, 0x80, 0x80, 1>>, %{
               language: :activesync
             }) ==
               {:error, :end_of_buffer}

      assert Parser.parse(<<3, 0x80, 0x80, 0x80, 0x80, 0x80, 1>>, %{language: :activesync}) ==
               {:error, :unvalid_mbuint32}
    end
  end

  describe "public ID" do
    # SI 1.0 = 0x05, si = 0x05
    @si_doc <<3, 5, 0x6A, 0, 0x45, 1>>

    test "a known token selects the language" do
      tree = parse!(@si_doc, %{language: nil})
      assert tree.lang == :si10
      assert name(tree.root) == {:token, "si"}
    end

    test "a string table reference is resolved case-insensitively after the table is read" do
      doc = <<3, 0, 0, 0x6A, 28, "-//WAPFORUM//DTD si 1.0//EN", 0, 0x45, 1>>
      assert parse!(doc, %{language: nil}).lang == :si10
    end

    test "unknown public IDs" do
      assert Parser.parse(<<3, 0x70, 0x6A, 0, 0x45, 1>>, %{language: nil}) ==
               {:error, :unknown_public_id}

      assert Parser.parse(<<3, 0, 5, 0x6A, 2, "x", 0, 0x45, 1>>, %{language: nil}) ==
               {:error, :unknown_public_id}

      assert Parser.parse(<<3, 0, 0, 0x6A, 2, "x", 0, 0x45, 1>>, %{language: nil}) ==
               {:error, :unknown_public_id}

      assert Parser.parse(@anon_header <> @ping_open <> <<1>>, %{language: nil}) ==
               {:error, :unknown_public_id}
    end

    test "a forced language overrides the document's public ID" do
      tree = parse!(<<3, 5, 0x6A, 0>> <> @ping_open <> <<3, "x", 0, 1>>, %{language: :activesync})
      assert tree.lang == :activesync
      assert name(tree.root) == {:token, "Ping"}
    end

    test "an unknown forced language falls back to the document's public ID" do
      assert parse!(@si_doc, %{language: :no_such_language}).lang == :si10
    end
  end

  describe "string table" do
    test "references are NUL-terminated strings at a byte offset" do
      tree = parse!(<<3, 1, 0x6A, 3, "abc", 0>> <> <<0x0D, 0x45, 0x83, 1, 1>>)
      assert text(tree.root) == "bc"
    end

    test "a table that is not NUL-terminated is padded with four NUL bytes" do
      # Index 5 points into the padding: an empty string, so no text node.
      tree = parse!(<<3, 1, 0x6A, 3, "abc", 0>> <> <<0x0D, 0x45, 0x83, 5, 1>>)
      assert tree.root.children == []

      assert Parser.parse(<<3, 1, 0x6A, 3, "abc", 0>> <> <<0x0D, 0x45, 0x83, 7, 1>>, %{
               language: :activesync
             }) ==
               {:error, :invalid_strtbl_index}
    end

    test "without a table, index 0 is the Nokia 'xmlns' work-around and anything else an error" do
      assert parse!(@anon_header <> @ping_open <> <<0x83, 0, 1>>).root |> text() == "xmlns"

      assert Parser.parse(@anon_header <> @ping_open <> <<0x83, 1, 1>>, %{language: :activesync}) ==
               {:error, :null_string_table}
    end
  end

  describe "elements and code pages" do
    test "SWITCH_PAGE in content changes the tag page (Nokia 6600 work-around)" do
      # Ping (page 0x0D) containing Status of page 0 (AirSync token 0x0E).
      tree = parse!(@anon_header <> @ping_open <> <<0, 0, 0x4E, 3, "s", 0, 1, 1>>)
      assert [%Element{name: {:token, %{name: "Status", page: 0}}} = status] = tree.root.children
      assert text(status) == "s"
    end

    test "SWITCH_PAGE in an attribute list changes the attribute page only" do
      # Sync (page 0) with attribute Version="1.1" (page 3, token 5) + "x".
      tree = parse!(@anon_header <> <<0xC5, 0, 3, 5, 3, "x", 0, 1, 1>>)
      assert name(tree.root) == {:token, "Sync"}

      assert [%Attribute{name: {:token, %{name: "Version", page: 3}}, value: "1.1x"}] =
               tree.root.attrs

      assert tree.root.children == []
    end

    test "unknown tag and attribute tokens become literal 'unknown' names" do
      tree = parse!(<<3, 1, 0x6A, 0, 0, 0x0D, 0xFF, 5, 3, "v", 0, 1, 3, "x", 0, 1>>)
      assert name(tree.root) == {:literal, "unknown"}
      assert [%Attribute{name: {:literal, "unknown"}, value: "v"}] = tree.root.attrs
      assert text(tree.root) == "x"
    end

    test "LITERAL_C, LITERAL_AC and LITERAL attribute names come from the string table" do
      tree = parse!(<<3, 1, 0x6A, 4, "foo", 0>> <> @ping_open <> <<0x44, 0, 3, "t", 0, 1, 1>>)
      assert [%Element{name: {:literal, "foo"}} = foo] = tree.root.children
      assert text(foo) == "t"

      tree = parse!(<<3, 1, 0x6A, 5, "Ping", 0, 0xC4, 0, 4, 0, 3, "v", 0, 1, 3, "t", 0, 1>>)
      assert name(tree.root) == {:literal, "Ping"}
      assert [%Attribute{name: {:literal, "Ping"}, value: "v"}] = tree.root.attrs
      assert text(tree.root) == "t"
    end

    test "processing instructions are parsed and dropped, trailing bytes are ignored" do
      pi = <<0x43, 4, 0, 3, "v", 0, 1>>
      tree = parse!(<<3, 1, 0x6A, 3, "pi", 0>> <> pi <> @ping_open <> <<3, "x", 0, 1>> <> pi)
      assert text(tree.root) == "x"

      tree = parse!(@anon_header <> @ping_open <> <<1, 0xFF, 0xFF>>)
      assert tree.root.children == []
    end

    test "running out of bytes is an error" do
      assert Parser.parse(@anon_header <> @ping_open <> <<3, "x">>, %{language: :activesync}) ==
               {:error, :charset_str_len}

      assert Parser.parse(@anon_header <> @ping_open, %{language: :activesync}) ==
               {:error, :end_of_buffer}

      assert Parser.parse(<<3, 1>>, %{language: :activesync}) == {:error, :end_of_buffer}
    end
  end

  describe "text content" do
    test "STR_I, ENTITY and adjacent strings are merged into one text node" do
      # ENTITY 0x85 -> C2 85; ENTITY 0 -> nothing; ENTITY 0x41 -> "A".
      doc = @anon_header <> @ping_open <> <<2, 0x81, 5, 3, "x", 0, 2, 0, 2, 0x41, 1>>
      assert [%Text{data: <<0xC2, 0x85, "xA">>}] = parse!(doc).root.children
    end

    test "entity codes >= 0x80000000 are invalid" do
      doc = @anon_header <> @ping_open <> <<2, 0x88, 0x80, 0x80, 0x80, 0, 1>>
      assert Parser.parse(doc, %{language: :activesync}) == {:error, :invalid_unicode}
    end

    test "entity_to_utf8/1 uses the original six-byte UTF-8 scheme" do
      assert Parser.entity_to_utf8(0x41) == {:ok, "A"}
      assert Parser.entity_to_utf8(0) == {:ok, ""}
      assert Parser.entity_to_utf8(0x85) == {:ok, <<0xC2, 0x85>>}
      assert Parser.entity_to_utf8(0x20AC) == {:ok, "€"}
      # NOTE(upstream-quirk): the loop stops when fewer than 6 bits are left,
      # so U+1F600 gets the 3-byte mask and an invalid lead byte.
      assert Parser.entity_to_utf8(0x1F600) == {:ok, <<0xFF, 0x98, 0x80>>}
      assert Parser.entity_to_utf8(0x7FFFFFFF) == {:ok, <<0xFD, 0xBF, 0xBF, 0xBF, 0xBF, 0xBF>>}
      assert Parser.entity_to_utf8(0x80000000) == {:error, :invalid_unicode}
    end

    test "whitespace-only text is kept in the tree (the writer decides)" do
      assert [%Text{data: " "}] = parse!(@anon_header <> <<0x4D, 3, " ", 0, 1>>).root.children
    end
  end

  describe "attribute values" do
    # SI: si = 0x05, indication = 0x06; attrs created = 0x0A, href="http://www." = 0x0D;
    # attr value ".com/" = 0x85.
    @si_attrs <<3, 5, 0x6A, 0, 0x45, 0xC6, 0x0A, 0xC3, 4, 0x19, 0x99, 6, 0x25, 0x0D, 3, "xyz", 0,
                0x85, 3, "a&\"\n", 0, 1, 3, "t<>\r", 0, 1, 1>>

    test "are assembled from the start prefix, strings and value tokens" do
      tree = parse!(@si_attrs, %{language: nil})
      [%Element{attrs: attrs}] = tree.root.children

      assert [
               %Attribute{name: {:token, %{name: "created"}}, value: "1999-06-25T00:00:00Z"},
               %Attribute{name: {:token, %{name: "href"}}, value: "http://www.xyz.com/a&\"\n"}
             ] = attrs
    end

    test "unknown attribute value tokens are errors" do
      assert Parser.parse(<<3, 5, 0x6A, 0, 0x45, 0xC6, 0x0B, 0x90, 1, 1, 1>>, %{language: nil}) ==
               {:error, :unknown_attr_value}

      # ActiveSync has no attribute value table at all.
      assert Parser.parse(<<3, 1, 0x6A, 0, 0, 0x0D, 0xC5, 5, 0x85, 1, 1>>, %{
               language: :activesync
             }) ==
               {:error, :attr_value_table_undefined}
    end

    test "SI created/si-expires and EMN timestamp are OMA datetimes" do
      tree =
        parse!(<<3, 0x0D, 0x6A, 0, 0x85, 5, 0xC3, 7, 0x20, 2, 4, 0x16, 6, 0x40, 0x12, 1>>, %{
          language: nil
        })

      assert tree.lang == :emn10

      assert [%Attribute{name: {:token, %{name: "timestamp"}}, value: "2002-04-16T06:40:12Z"}] =
               tree.root.attrs

      assert Parser.parse(<<3, 0x0D, 0x6A, 0, 0x85, 5, 0xC3, 3, 0x20, 2, 4, 1>>, %{language: nil}) ==
               {:error, :bad_datetime}
    end

    test "OTA Settings opaque attribute values are base64-encoded" do
      # CHARACTERISTIC-LIST > CHARACTERISTIC TYPE="ADDRESS"+opaque(1,2,3) > PARM NAME="n"
      doc = <<3, 1, 0x6A, 0, 0x45, 0xC6, 6, 0xC3, 3, 1, 2, 3, 1, 0x87, 0x10, 3, "n", 0, 1, 1, 1>>
      tree = parse!(doc, %{language: :ota_settings})
      [%Element{attrs: [%Attribute{value: "ADDRESSAQID"}], children: [parm]}] = tree.root.children
      assert [%Attribute{name: {:token, %{name: "NAME"}}, value: "n"}] = parm.attrs

      assert Parser.decode_opaque_attr_value(:ota_settings, <<1, 2, 3>>) == {:ok, "AQID"}
      assert Parser.decode_opaque_attr_value(:ota_settings, <<>>) == {:error, :b64_enc}
      assert Parser.decode_opaque_attr_value(:si10, <<1, 2, 3>>) == {:ok, <<1, 2, 3>>}
    end
  end

  describe "extension tokens" do
    test "WML variable references" do
      # wml (0x3F) > card (0x27): "A", ENTITY 0x85, EXT_I_0 "var", EXT_T_1 -> strtbl[0], EXT_0 ignored
      doc =
        <<3, 0x0A, 0x6A, 2, "v", 0, 0x7F, 0x67, 3, "A", 0, 2, 0x81, 5, 0x40, "var", 0, 0x81, 0,
          0xC0, 1, 1>>

      tree = parse!(doc, %{language: nil})
      assert tree.lang == :wml13
      [card] = tree.root.children
      assert text(card) == <<"A", 0xC2, 0x85, "$(var:escape)$(v:unesc)">>
    end

    test "Wireless Village EXT_T_0 carries an extension value token" do
      # WV-CSP-Message (0x09) > TransactionContent (0x33): EXT_T_0 0x30
      doc = <<3, 0x10, 0x6A, 0, 0x49, 0x73, 0x80, 0x30, 1, 1>>
      [content] = parse!(doc, %{language: nil}).root.children
      assert text(content) == "www.wireless-village.org"

      # An unknown value yields no text at all (best-effort mode).
      [content] =
        parse!(<<3, 0x10, 0x6A, 0, 0x49, 0x73, 0x80, 0x7F, 1, 1>>, %{language: nil}).root.children

      assert content.children == []
    end

    test "extension tokens are skipped in other languages" do
      tree = parse!(@anon_header <> @ping_open <> <<0xC0, 3, "x", 0, 1>>)
      assert text(tree.root) == "x"
    end
  end

  describe "opaque content" do
    test "Wireless Village integers and datetimes depend on the current tag" do
      # Code (0x0B) integer, DateTime (0x11) datetime, Session (0x2D) string
      doc =
        <<3, 0x10, 0x6A, 0, 0x49, 0x4B, 0xC3, 2, 1, 0, 1, 0x51, 0xC3, 6, 0x1F, 0x49, 0x20, 0x6A,
          0x0C, 0, 1, 0x6D, 0xC3, 2, 1, 0, 1, 1>>

      assert ["256", "20020416T064012Z", <<1, 0>>] =
               Enum.map(parse!(doc, %{language: nil}).root.children, &text/1)

      assert Parser.wv_data_type(0, 0x0B) == :integer
      assert Parser.wv_data_type(9, 0x0A) == :integer
      assert Parser.wv_data_type(6, 0x1A) == :datetime
      assert Parser.wv_data_type(0, 0x2D) == :string

      assert Parser.decode_opaque_content(:wv_csp12, %{page: 0, token: 0x11}, <<1, 2, 3>>) ==
               {:error, :wv_datetime_format}

      assert Parser.decode_opaque_content(:wv_csp11, nil, <<1, 2>>) == {:ok, <<1, 2>>}
    end

    test "DRMREL ds:KeyValue and SyncML NextNonce are base64-encoded" do
      tree = parse!(<<3, 0x0E, 0x6A, 0, 0x45, 0x4C, 0xC3, 2, 0xFF, 0xFE, 1, 1>>, %{language: nil})
      assert [key_value] = tree.root.children
      assert text(key_value) == "//4="

      # SyncML 1.1 (0xFD3): SyncML > SyncHdr > (page 1) NextNonce
      tree =
        parse!(<<3, 0x9F, 0x53, 0x6A, 0, 0x6D, 0x6C, 0, 1, 0x50, 0xC3, 3, "abc", 1, 1, 1>>, %{
          language: nil
        })

      [%Element{children: [nonce]}] = tree.root.children
      assert text(nonce) == "YWJj"

      assert Parser.decode_opaque_content(:syncml12, %{page: 1, token: 0x10}, <<>>) ==
               {:error, :b64_enc}

      assert Parser.decode_opaque_content(:syncml12, %{page: 0, token: 0x10}, <<1>>) ==
               {:ok, <<1>>}

      assert Parser.decode_opaque_content(:activesync, %{page: 0, token: 0x0C}, <<1>>) ==
               {:ok, <<1>>}
    end

    test "ActiveSync binary tags keep the raw bytes in the tree" do
      # AirSyncBase (page 0x11) Data (0x0B, :binary)
      tree = parse!(@anon_header <> <<0, 0x11, 0x4B, 0xC3, 3, 1, 2, 3, 1>>)
      assert name(tree.root) == {:token, "Data"}
      assert text(tree.root) == <<1, 2, 3>>
    end

    test "a length past the end of the document is rejected" do
      assert Parser.parse(@anon_header <> @ping_open <> <<0xC3, 0x10, 1>>, %{
               language: :activesync
             }) ==
               {:error, :bad_opaque_length}
    end
  end

  describe "SyncML tree building" do
    # SyncML 1.1 header, SyncML (0x2D) > SyncBody (0x2B)
    @syncml <<3, 0x9F, 0x53, 0x6A, 0, 0x6D, 0x6B>>
    @devinf_type "application/vnd.syncml-devinf+wbxml"
    # DevInf 1.1 (0xFD4) document: DevInf (0x0A) > VerDTD (0x25) "1.1"
    @devinf <<2, 0x9F, 0x54, 0x6A, 0, 0x4A, 0x65, 3, "1.1", 0, 1, 1>>

    defp put_item(data) do
      # Put (0x1F) > Item (0x14) > Meta (0x1A) > (page 1) Type (0x13) ... (page 0) Data (0x0F)
      @syncml <>
        <<0x5F, 0x54, 0x5A, 0, 1, 0x53, 3, @devinf_type, 0, 1, 1, 0, 0, 0x4F>> <>
        data <> <<1, 1, 1, 1, 1>>
    end

    test "Data announced as an embedded WBXML document becomes a SubTree" do
      doc = put_item(<<0xC3, byte_size(@devinf), @devinf::binary>>)
      tree = parse!(doc, %{language: nil})
      [%Element{children: [item]}] = tree.root.children |> hd() |> Map.fetch!(:children)

      assert [
               %Element{name: {:token, %{name: "Meta"}}},
               %Element{name: {:token, %{name: "Data"}}} = data
             ] = item.children

      assert [%SubTree{tree: %Tree{lang: :devinf11, root: devinf}}] = data.children
      assert name(devinf) == {:token, "DevInf"}
      assert [%Element{name: {:token, %{name: "VerDTD"}}} = ver] = devinf.children
      assert text(ver) == "1.1"
    end

    test "Data that does not parse as WBXML stays text" do
      doc = put_item(<<0xC3, 2, "zz">>)

      # SyncML > SyncBody > Put/Add > Item > [Meta, Data]
      %Element{children: [_meta, data]} = descend(parse!(doc, %{language: nil}).root, 3)

      assert [%Text{data: "zz"}] = data.children
    end

    test "vObject Data becomes a CDATA section (Add/Replace hack and Meta Type)" do
      # Replace (0x20) > Item > Data "BEGIN:VCARD"
      doc = @syncml <> <<0x60, 0x54, 0x4F, 3, "BEGIN:VCARD", 0, 1, 1, 1, 1, 1>>

      %Element{children: [data]} = descend(parse!(doc, %{language: nil}).root, 3)

      assert [%CData{children: [%Text{data: "BEGIN:VCARD"}]}] = data.children

      # Add (0x05) > Item > Meta > Type "text/x-vcard" ... Data: "B" then ENTITY "A" -> two
      # characters callbacks, hence upstream's nested CDATA node.
      doc =
        @syncml <>
          <<0x45, 0x54, 0x5A, 0, 1, 0x53, 3, "text/x-vcard", 0, 1, 1, 0, 0, 0x4F, 3, "B", 0, 2,
            0x41, 1, 1, 1, 1, 1>>

      # SyncML > SyncBody > Put/Add > Item > [Meta, Data]
      %Element{children: [_meta, data]} = descend(parse!(doc, %{language: nil}).root, 3)

      assert [%CData{children: [%Text{data: "B"}, %CData{children: [%Text{data: "A"}]}]}] =
               data.children
    end
  end
end
