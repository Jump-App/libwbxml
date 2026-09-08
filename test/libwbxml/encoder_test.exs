defmodule Libwbxml.EncoderTest do
  @moduledoc """
  Unit tests for `Libwbxml.Encoder` (through `Libwbxml.encode/2` for XML
  input). Every expected byte string below was produced by the upstream C
  tool on the same input: `xml2wbxml [-n] [-a] [-k] [-v 1.x] -o out.wbxml in.xml`
  (libwbxml 0.11.10), then `xxd -p`.
  """
  use ExUnit.Case, async: true

  import Bitwise

  alias Libwbxml.{Encoder, Tables, Tree}
  alias Libwbxml.Tree.{Element, Text}

  @si_doctype ~s(<!DOCTYPE si PUBLIC "-//WAPFORUM//DTD SI 1.0//EN" "http://www.wapforum.org/DTD/si.dtd">)
  @as_doctype ~s(<!DOCTYPE ActiveSync PUBLIC "-//MICROSOFT//DTD ActiveSync//EN" "http://www.microsoft.com/">)
  @wv_doctype ~s(<!DOCTYPE WV-CSP-Message PUBLIC "-//OMA//DTD WV-CSP 1.1//EN" "http://www.openmobilealliance.org/DTD/WV-CSP.DTD">)
  @syncml11_doctype ~s(<!DOCTYPE SyncML PUBLIC "-//SYNCML//DTD SyncML 1.1//EN" "http://www.syncml.org/docs/syncml_represent_v11_20020213.dtd">)

  @ping @as_doctype <> ~s(<Ping xmlns="Ping"><Status>1</Status></Ping>)
  @ping_public_id "0300006a212d2f2f4d4943524f534f46542f2f4454442041637469766553796e632f2f454e00000d4500004e0331000101"
  @ping_anonymous "03016a00000d4500004e0331000101"

  # <si> with an attribute value used twice ("alpha beta"), text used once
  # and words ("hello", "world") shared by two text nodes.
  @strtbl_xml @si_doctype <>
                ~s(<si><indication href="http://example.com/a" si-id="alpha beta">hello world</indication>) <>
                ~s(<info><item class="alpha beta">hello world again</item><item class="x">alpha gamma</item></info></si>)
  @strtbl_wbxml "03056a17616c70686120626574610068656c6c6f00776f726c640045c60c036578616d706c65008503610011830001830b03200083110147c812830001830b03200083110320616761696e0001c8120378000103616c7068612067616d6d6100010101"
  @strtbl_nostrtbl "03056a0045c60c036578616d706c6500850361001103616c706861206265746100010368656c6c6f20776f726c64000147c81203616c706861206265746100010368656c6c6f20776f726c6420616761696e0001c8120378000103616c7068612067616d6d6100010101"

  defp hex(hex), do: Base.decode16!(hex, case: :lower)

  defp encode!(xml, opts \\ []) do
    assert {:ok, wbxml} = Libwbxml.encode(xml, opts)
    wbxml
  end

  describe "header" do
    test "WBXML public ID of the language" do
      assert <<0x03, 0x05, 0x6A, 0x00, _::binary>> = encode!(@si_doctype <> "<si/>")
    end

    test "languages without a WBXML public ID reference their XML public ID in the string table" do
      assert encode!(@ping, anonymous: false) == hex(@ping_public_id)
      # ... which is the only table entry when the string table is disabled.
      assert encode!(@ping, anonymous: false, string_table: false) == hex(@ping_public_id)
    end

    test "anonymous documents write 0x01 instead, but keep a real public ID" do
      assert encode!(@ping) == hex(@ping_anonymous)
      assert encode!(@ping, string_table: false) == hex(@ping_anonymous)
      assert <<0x03, 0x05, 0x6A, _::binary>> = encode!(@si_doctype <> "<si/>", anonymous: true)
    end

    test "version byte" do
      for {version, byte} <- [{:"1.0", 0x00}, {:"1.1", 0x01}, {:"1.2", 0x02}, {:"1.3", 0x03}] do
        assert <<^byte, 0x05, 0x6A, _::binary>> =
                 encode!(@si_doctype <> "<si/>", version: version)
      end
    end

    test "charset is always UTF-8 (0x6A), even for ISO-8859-1 input" do
      xml =
        ~s(<?xml version="1.0" encoding="ISO-8859-1"?>) <>
          @si_doctype <> "<si><indication>caf\xE9</indication></si>"

      assert <<0x03, 0x05, 0x6A, 0x00, 0x45, 0x46, 0x03, "café", 0x00, 0x01, 0x01>> = encode!(xml)
    end
  end

  describe "string table" do
    test "strings referenced twice, then words referenced twice, in document order" do
      assert encode!(@strtbl_xml, anonymous: false) == hex(@strtbl_wbxml)
    end

    test "disabled: everything inline" do
      assert encode!(@strtbl_xml, anonymous: false, string_table: false) == hex(@strtbl_nostrtbl)
    end

    test "literal names are appended to the table" do
      xml =
        @si_doctype <>
          ~s(<si><indication bogus="v" href="ftp://x/y" action="signal-high">t</indication></si>)

      # LITERAL 0 for `bogus`, plain `href` start (no matching prefix) with an
      # inline value, `action="signal-high"` fully tokenised.
      assert encode!(xml) ==
               hex("03056a06626f6775730045c604000376000b036674703a2f2f782f790008010374000101")
    end

    test "a literal without a string table is an error" do
      xml = @as_doctype <> ~s(<Ping xmlns="Ping"><Bogus>1</Bogus></Ping>)
      assert {:ok, _} = Libwbxml.encode(xml)
      assert Libwbxml.encode(xml, string_table: false) == {:error, :strtbl_disabled}
    end

    test "upstream quirk: a table entry shared with a text node is stripped with it" do
      # "  hello world  " is collected (15 bytes, used twice) before the text
      # is stripped, so the header announces 16 table bytes but only
      # "hello world\0" (12) are written, and both nodes reference offset 0.
      xml =
        @si_doctype <>
          ~s(<si><indication>  hello world  </indication><info><item class="x">  hello world  </item></info></si>)

      assert encode!(xml) ==
               hex("03056a1068656c6c6f20776f726c6400454683000147c812037800018300010101")
    end
  end

  describe "text" do
    test "whitespace-only text is dropped but still counts as content; blanks are stripped" do
      xml = @as_doctype <> ~s(<Ping xmlns="Ping"><Status> 1 </Status><Bogus> </Bogus></Ping>)
      assert encode!(xml) == hex("03016a06426f67757300000d4500004e0331000144000101")
    end

    test "preserve_whitespace keeps it all" do
      xml = @as_doctype <> ~s(<Ping xmlns="Ping"><Status> 1 </Status><Bogus> </Bogus></Ping>)

      assert encode!(xml, preserve_whitespace: true) ==
               hex("03016a06426f67757300000d4500004e03203120000144000320000101")
    end

    test "attribute values: start-token prefix, value tokens and the remaining string" do
      xml =
        ~s(<!DOCTYPE emn PUBLIC "-//WAPFORUM//DTD EMN 1.0//EN" "http://www.wapforum.org/DTD/emn.dtd"><emn mailbox="mailat:a@b.com" timestamp="2002-04-16T06:40:12Z"/>)

      # mailbox="mailat: (0x07) STR_I "a@b" ".com" (0x85); timestamp opaque datetime
      assert encode!(xml) == hex("030d6a00850703614062008505c3072002041606401201")
    end
  end

  describe "opaque content" do
    test "SI datetime attributes (trailing zero bytes removed)" do
      xml =
        @si_doctype <>
          ~s(<si><indication created="2002-04-16T06:40:12Z" si-expires="2002-04-16T00:00:00Z">x</indication></si>)

      assert encode!(xml) == hex("03056a0045c60ac3072002041606401210c30420020416010378000101")

      assert Libwbxml.encode(
               @si_doctype <> ~s(<si><indication created="2002/04/16">x</indication></si>)
             ) ==
               {:error, :bad_datetime}
    end

    test "Wireless-Village integers, datetimes and extension tokens (no string table)" do
      xml =
        @wv_doctype <>
          ~s(<WV-CSP-Message xmlns="http://www.wireless-village.org/CSP1.1"><Session><SessionDescriptor><SessionType>Inband</SessionType><Code>200</Code><DateTime>20020416T064012</DateTime><Poll>T</Poll></SessionDescriptor></Session></WV-CSP-Message>)

      assert encode!(xml) ==
               hex("03106a00496d6e708011014bc301c80151c3061f49206a0c000161802c01010101")

      inline =
        @wv_doctype <>
          ~s(<WV-CSP-Message><DateTime>2002-04-16T06:40:12Z</DateTime></WV-CSP-Message>)

      assert encode!(inline) ==
               hex("03106a00495103323030322d30342d31365430363a34303a31325a000101")
    end

    test "ActiveSync binary tags" do
      xml =
        @as_doctype <>
          ~s(<Sync xmlns="AirSync"><Collections><Collection><Commands><Add><ApplicationData><ConversationId xmlns="Email2">AQID</ConversationId></ApplicationData></Add></Commands></Collection></Collections></Sync>)

      assert encode!(xml, anonymous: false) ==
               hex(
                 "0300006a212d2f2f4d4943524f534f46542f2f4454442041637469766553796e632f2f454e00455c4f56475d000f60c30301020301010101010101"
               )
    end

    test "OTA Settings Nokia icon" do
      xml =
        ~s(<!DOCTYPE CHARACTERISTIC-LIST SYSTEM "characteristic-list.dtd"><CHARACTERISTIC-LIST><CHARACTERISTIC TYPE="BOOKMARK"><PARM NAME="ICON" VALUE="R0lGODlh"/><PARM NAME="URL" VALUE="R0lGODlh"/></CHARACTERISTIC></CHARACTERISTIC-LIST>)

      assert encode!(xml) ==
               hex(
                 "03016a0045c67f0187100349434f4e0011c306474946383961018717110352306c474f446c6800010101"
               )
    end

    test "SyncML vObject data: CDATA section as opaque with CRLF line ends" do
      xml =
        @syncml11_doctype <>
          "<SyncML><SyncBody><Add><CmdID>1</CmdID><Meta><Type xmlns=\"syncml:metinf\">text/x-vcard</Type></Meta><Item><Data>BEGIN:VCARD\nEND:VCARD</Data></Item></Add></SyncBody></SyncML>"

      assert encode!(xml) ==
               hex(
                 "039f536a006d6b454b033100015a00015303746578742f782d76636172640001010000544fc316424547494e3a56434152440d0a454e443a56434152440101010101"
               )
    end

    test "SyncML embedded DevInf: a complete WBXML document inside OPAQUE, +xml type rewritten" do
      xml =
        @syncml11_doctype <>
          ~s(<SyncML><SyncBody><Put><CmdID>2</CmdID><Meta><Type xmlns="syncml:metinf">application/vnd.syncml-devinf+xml</Type></Meta><Item><Data><DevInf xmlns="syncml:devinf"><Man>Acme</Man></DevInf></Data></Item></Put></SyncBody></SyncML>)

      assert encode!(xml) ==
               hex(
                 "039f536a006d6b5f4b033200015a000153036170706c69636174696f6e2f766e642e73796e636d6c2d646576696e662b7762786d6c0001010000544fc30f039f546a004a510341636d650001010101010101"
               )
    end

    test "DRMREL <ds:KeyValue> is base64 in XML and binary in WBXML" do
      # Not reachable from XML (expat strips the `ds:` prefix, making the
      # element a literal), so the tree is built by hand.
      lang = Tables.get(:drmrel10)
      rights = Tables.tag_from_xml(lang, 0, "o-ex:rights")
      key_value = Tables.tag_from_xml(lang, 0, "ds:KeyValue")
      assert %{page: 0x00, token: 0x0C} = key_value

      tree = %Tree{
        lang: :drmrel10,
        root: %Element{
          name: {:token, rights},
          children: [%Element{name: {:token, key_value}, children: [%Text{data: "AQID"}]}]
        }
      }

      assert Encoder.encode(tree, %{anonymous: false}) ==
               {:ok,
                <<0x03, Tables.wbxml_public_id(:drmrel10), 0x6A, 0x00, rights.token ||| 0x40,
                  0x0C ||| 0x40, 0xC3, 3, 1, 2, 3, 0x01, 0x01>>}
    end
  end

  describe "robustness" do
    test "never raises on arbitrary input" do
      assert Libwbxml.encode(<<>>) == {:error, :bad_parameter}
      assert Libwbxml.encode("<") == {:error, :xml_parsing_failed}
      assert {:error, :xml_parsing_failed} = Libwbxml.encode(:crypto.strong_rand_bytes(100))

      assert Libwbxml.encode(~s(<!DOCTYPE Foo PUBLIC "-//UNKNOWN//DTD Foo//EN" "x"><Foo/>)) ==
               {:error, :unknown_xml_language}

      deep = String.duplicate("<Ping xmlns=\"Ping\">", 3000) <> String.duplicate("</Ping>", 3000)
      assert {:ok, <<0x03, 0x01, 0x6A, 0x00, _::binary>>} = Libwbxml.encode(@as_doctype <> deep)
    end

    test "a tree without a language or root is rejected" do
      assert Encoder.encode(%Tree{lang: nil, root: %Element{name: {:literal, "x"}}}, %{}) ==
               {:error, :bad_parameter}

      assert Encoder.encode(%Tree{lang: :si10, root: nil}, %{}) == {:error, :bad_parameter}
    end

    test "a processing instruction node cannot be encoded" do
      tree = %Tree{
        lang: :si10,
        root: %Element{name: {:literal, "si"}, children: [%Tree.PI{target: "x"}]}
      }

      assert Encoder.encode(tree, %{}) == {:error, :not_implemented}
    end
  end
end
