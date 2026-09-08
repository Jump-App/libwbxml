defmodule Libwbxml.XML.ReaderTest do
  use ExUnit.Case, async: true

  alias Libwbxml.{Charset, Tables, Tree}
  alias Libwbxml.TestFixtures, as: Fixtures
  alias Libwbxml.Tree.{Attribute, CData, Element, SubTree, Text}
  alias Libwbxml.XML.Reader

  @si_doctype ~s(<!DOCTYPE si PUBLIC "-//WAPFORUM//DTD SI 1.0//EN" "http://www.wapforum.org/DTD/si.dtd">)
  @as_doctype ~s(<!DOCTYPE ActiveSync PUBLIC "-//MICROSOFT//DTD ActiveSync//EN" "http://www.microsoft.com/">)
  @syncml11_doctype ~s(<!DOCTYPE SyncML PUBLIC "-//SYNCML//DTD SyncML 1.1//EN" "http://www.syncml.org/docs/syncml_represent_v11_20020213.dtd">)
  @syncml12_doctype ~s(<!DOCTYPE SyncML PUBLIC "-//SYNCML//DTD SyncML 1.2//EN" "http://www.openmobilealliance.org/tech/DTD/OMA-TS-SyncML_RepPro_DTD-V1_2.dtd">)

  defp read!(xml, opts \\ %{}) do
    assert {:ok, %Tree{} = tree} = Reader.read(xml, opts)
    tree
  end

  defp token_name({:token, %{name: name}}), do: name

  describe "every upstream fixture" do
    for {key, entry} <- Fixtures.entries() do
      @tag fixture: key
      test "#{key} reads as #{inspect(entry.language)}" do
        xml = File.read!(unquote(Fixtures.input_path(entry)))
        assert {:ok, %Tree{lang: lang, root: %Element{}}} = Reader.read(xml)
        assert lang == unquote(entry.language)
      end
    end
  end

  describe "language detection" do
    test "from the DOCTYPE public identifier, case-insensitively" do
      assert read!(@si_doctype <> "<si/>").lang == :si10
      assert read!(~s(<!DOCTYPE si PUBLIC "-//wapforum//dtd si 1.0//en" "x"><si/>)).lang == :si10
    end

    test "from the DOCTYPE system identifier when the public one is unknown" do
      xml =
        ~s(<!DOCTYPE CHARACTERISTIC-LIST SYSTEM "characteristic-list.dtd"><CHARACTERISTIC-LIST/>)

      assert read!(xml).lang == :ota_settings
    end

    test "from the root element name without a DOCTYPE" do
      assert read!("<si><indication/></si>").lang == :si10
      assert read!("<SyncML xmlns='SYNCML:SYNCML1.1'><SyncHdr/></SyncML>").lang == :syncml11
      assert read!("<SyncML xmlns='syncml:syncml1.2'/>").lang == :syncml12
    end

    test "the DOCTYPE wins over the root element" do
      assert read!(@si_doctype <> "<SyncML/>").lang == :si10
    end

    test "unknown DOCTYPE and root" do
      xml = ~s(<!DOCTYPE Foo PUBLIC "-//UNKNOWN//DTD Foo//EN" "foo.dtd"><Foo/>)
      assert Reader.read(xml) == {:error, :unknown_xml_language}
      assert Reader.read("<Foo><Bar/></Foo>") == {:error, :unknown_xml_language}
    end

    test "a forced language skips detection" do
      tree =
        read!(~s(<!DOCTYPE Foo PUBLIC "-//UNKNOWN//DTD Foo//EN" "x"><Foo><Bar/></Foo>), %{
          language: :activesync
        })

      assert tree.lang == :activesync

      assert %Element{name: {:literal, "Foo"}, children: [%Element{name: {:literal, "Bar"}}]} =
               tree.root

      tree = read!(@si_doctype <> "<si/>", %{language: :sl10})
      assert tree.lang == :sl10
    end
  end

  describe "names" do
    test "elements are tokenised in the code page of their namespace" do
      tree =
        read!(@as_doctype <> ~s(<Ping xmlns="Ping:"><Status>1</Status><Bogus>2</Bogus></Ping>))

      assert {:token, %{name: "Ping", page: 0x0D, token: 0x05}} = tree.root.name

      assert [
               %Element{name: {:token, %{name: "Status", page: 0x0D}}},
               %Element{name: {:literal, "Bogus"}}
             ] = tree.root.children
    end

    test "an unknown namespace means code page 0" do
      tree = read!(@as_doctype <> ~s(<Ping xmlns="Ping"><Status>1</Status></Ping>))
      assert {:token, %{name: "Ping", page: 0x0D}} = tree.root.name
      assert [%Element{name: {:token, %{name: "Status", page: 0x00}}}] = tree.root.children
    end

    test "an element name shared by several code pages follows its namespace" do
      tree =
        read!(
          @as_doctype <>
            ~s(<Sync xmlns="AirSync:"><Collections><Collection><Commands><Add><ApplicationData><Subject xmlns="Email:">s</Subject><Subject xmlns="Calendar:">c</Subject></ApplicationData></Add></Commands></Collection></Collections></Sync>)
        )

      [
        %Element{
          children: [
            %Element{
              children: [%Element{children: [%Element{children: [%Element{children: subjects}]}]}]
            }
          ]
        }
      ] = tree.root.children

      assert [{:token, %{page: 2}}, {:token, %{page: 4}}] = Enum.map(subjects, & &1.name)
    end

    test "xmlns attributes are dropped and other attributes are resolved with their value" do
      tree =
        read!(
          @si_doctype <>
            ~s(<si xmlns:p="urn:p"><indication href="http://x/y" p:z="1" bogus="b">t</indication></si>)
        )

      [%Element{attrs: attrs}] = tree.root.children

      assert [
               %Attribute{
                 name: {:token, %{name: "href", value_prefix: "http://"}},
                 value: "http://x/y"
               },
               %Attribute{name: {:literal, "urn:p|z"}, value: "1"},
               %Attribute{name: {:literal, "bogus"}, value: "b"}
             ] = attrs
    end

    test "namespace prefixes are lost, as with expat: <o-ex:rights> is the literal 'rights'" do
      xml =
        ~s(<!DOCTYPE o-ex:rights PUBLIC "-//OMA//DTD DRMREL 1.0//EN" "x"><o-ex:rights xmlns:o-ex="http://odrl.net/1.1/ODRL-EX"><o-ex:context/></o-ex:rights>)

      tree = read!(xml)
      assert tree.lang == :drmrel10
      assert {:literal, "rights"} = tree.root.name
      assert [%Element{name: {:literal, "context"}}] = tree.root.children
    end
  end

  describe "text" do
    test "runs of text are one node, entities and comments included" do
      tree = read!(@si_doctype <> "<si><indication>a&amp;b<!-- c -->d&#233;</indication></si>")
      assert [%Element{children: [%Text{data: "a&bdé"}]}] = tree.root.children
    end

    test "whitespace-only text is kept in the tree" do
      tree = read!(@si_doctype <> "<si>\n  <indication> </indication>\n</si>")

      assert [%Text{data: "\n  "}, %Element{children: [%Text{data: " "}]}, %Text{data: "\n"}] =
               tree.root.children
    end

    test "non-ASCII text arrives as UTF-8 whatever the declared encoding" do
      utf8 =
        read!(
          ~s(<?xml version="1.0" encoding="UTF-8"?>) <>
            @si_doctype <> "<si><indication>café €</indication></si>"
        )

      assert [%Element{children: [%Text{data: "café €"}]}] = utf8.root.children
      assert utf8.orig_charset == Charset.utf_8()

      latin1 =
        read!(
          ~s(<?xml version="1.0" encoding="ISO-8859-1"?>) <>
            @si_doctype <> "<si><indication>caf\xE9</indication></si>"
        )

      assert [%Element{children: [%Text{data: "café"}]}] = latin1.root.children
      assert latin1.orig_charset == Charset.iso_8859_1()

      assert read!(@si_doctype <> "<si/>").orig_charset == nil
    end

    test "CDATA sections and processing instructions" do
      tree = read!(@si_doctype <> "<si><indication><?pi data?><![CDATA[<x>]]>t</indication></si>")

      assert [%Element{children: [%CData{children: [%Text{data: "<x>"}]}, %Text{data: "t"}]}] =
               tree.root.children
    end
  end

  describe "binary tags (ActiveSync)" do
    @sync_open ~s(<Sync xmlns="AirSync:"><Collections><Collection><Commands><Add><ApplicationData>)
    @sync_close "</ApplicationData></Add></Commands></Collection></Collections></Sync>"

    defp application_data(%Tree{root: root}) do
      [
        %Element{
          children: [%Element{children: [%Element{children: [%Element{children: [app]}]}]}]
        }
      ] = root.children

      app
    end

    test "base64 text is decoded into one text node, whitespace included" do
      tree =
        read!(
          @as_doctype <>
            @sync_open <>
            ~s(<ConversationId xmlns="Email2:">\n  AQ\n  ID\n</ConversationId>) <> @sync_close
        )

      %Element{children: [%Element{name: name, children: children}]} = application_data(tree)
      assert token_name(name) == "ConversationId"
      assert [%Text{data: <<1, 2, 3>>}] = children
    end

    test "undecodable base64 is an error" do
      xml =
        @as_doctype <>
          @sync_open <> ~s(<ConversationId xmlns="Email2:">!!</ConversationId>) <> @sync_close

      assert Reader.read(xml) == {:error, :b64_dec}
    end

    test "an empty binary tag has no content" do
      tree =
        read!(@as_doctype <> @sync_open <> ~s(<ConversationId xmlns="Email2:"/>) <> @sync_close)

      assert %Element{children: [%Element{children: []}]} = application_data(tree)
    end
  end

  describe "SyncML data" do
    defp data_element(%Tree{root: root}) do
      Tree.find_element(root.children, "Data", true)
    end

    test "vObject data gets CRLF line ends inside an implicit CDATA section" do
      xml =
        @syncml11_doctype <>
          ~s(<SyncML><SyncBody><Add><CmdID>1</CmdID><Meta><Type xmlns="syncml:metinf">text/x-vcard</Type></Meta><Item><Data>BEGIN:VCARD\nN:x\r\nEND:VCARD</Data></Item></Add></SyncBody></SyncML>)

      assert %Element{
               children: [%CData{children: [%Text{data: "BEGIN:VCARD\r\nN:x\r\nEND:VCARD"}]}]
             } = data_element(read!(xml))
    end

    test "any <Data> in an <Add> or <Replace> item is treated as a vObject" do
      xml =
        @syncml11_doctype <>
          ~s(<SyncML><SyncBody><Replace><Item><Data>a\nb</Data></Item></Replace></SyncBody></SyncML>)

      assert %Element{children: [%CData{children: [%Text{data: "a\r\nb"}]}]} =
               data_element(read!(xml))

      xml =
        @syncml11_doctype <>
          ~s(<SyncML><SyncBody><Alert><Item><Data>a\nb</Data></Item></Alert></SyncBody></SyncML>)

      assert %Element{children: [%Text{data: "a\nb"}]} = data_element(read!(xml))
    end

    test "text/clear data is wrapped in a CDATA section without CRLF conversion" do
      xml =
        @syncml11_doctype <>
          ~s(<SyncML><SyncBody><Alert><Meta><Type xmlns="syncml:metinf">text/clear</Type></Meta><Item><Data>a\nb</Data></Item></Alert></SyncBody></SyncML>)

      assert %Element{children: [%CData{children: [%Text{data: "a\nb"}]}]} =
               data_element(read!(xml))
    end

    test "text after an explicit CDATA section is not wrapped again" do
      xml =
        @syncml11_doctype <>
          ~s(<SyncML><SyncBody><Add><Item><Data><![CDATA[x\ny]]>\n</Data></Item></Add></SyncBody></SyncML>)

      assert %Element{children: [%CData{children: [%Text{data: "x\r\ny"}]}, %Text{data: "\r\n"}]} =
               data_element(read!(xml))
    end

    test "an embedded DevInf document becomes a SubTree using the matching DevInf tables" do
      xml =
        @syncml11_doctype <>
          ~s(<SyncML><SyncBody><Put><Item><Data>\n<DevInf xmlns="syncml:devinf"><Man>Acme</Man></DevInf>\n</Data></Item></Put></SyncBody></SyncML>)

      assert %Element{children: [%Text{data: "\n"}, %SubTree{tree: sub}, %Text{data: "\n"}]} =
               data_element(read!(xml))

      assert %Tree{lang: :devinf11, orig_charset: nil, root: root} = sub
      assert {:token, %{name: "DevInf", page: 0}} = root.name

      assert [%Element{name: {:token, %{name: "Man"}}, children: [%Text{data: "Acme"}]}] =
               root.children

      xml12 = String.replace(xml, @syncml11_doctype, @syncml12_doctype)

      assert %Element{children: [_, %SubTree{tree: %Tree{lang: :devinf12}}, _]} =
               data_element(read!(xml12))
    end

    test "an embedded MgmtTree requires SyncML 1.2" do
      body =
        ~s(<SyncML><SyncBody><Replace><Item><Data><MgmtTree xmlns="syncml:dmddf1.2"><VerDTD>1.2</VerDTD></MgmtTree></Data></Item></Replace></SyncBody></SyncML>)

      assert %Element{children: [%SubTree{tree: %Tree{lang: :dmddf12}}]} =
               data_element(read!(@syncml12_doctype <> body))

      assert Reader.read(@syncml11_doctype <> body) == {:error, :unknown_xml_language}
    end

    test "a root DevInf document is not embedded" do
      xml =
        ~s(<!DOCTYPE DevInf PUBLIC "-//SYNCML//DTD DevInf 1.1//EN" "x"><DevInf xmlns="syncml:devinf"><Man>Acme</Man></DevInf>)

      tree = read!(xml)
      assert tree.lang == :devinf11
      assert [%Element{}] = tree.root.children
    end
  end

  describe "errors" do
    test "malformed XML" do
      assert Reader.read("not xml") == {:error, :xml_parsing_failed}
      assert Reader.read("<") == {:error, :xml_parsing_failed}
      assert Reader.read("<si><indication></si>") == {:error, :xml_parsing_failed}
      assert Reader.read("<si>&nbsp;</si>") == {:error, :xml_parsing_failed}
      assert Reader.read(@si_doctype <> "<si>&nbsp;</si>") == {:error, :xml_parsing_failed}
      assert Reader.read(<<"<si>", 0xFF, 0xFE, "</si>">>) == {:error, :xml_parsing_failed}
      assert Reader.read("<si/><si/>") == {:error, :xml_parsing_failed}
      assert Reader.read("<si/>junk") == {:error, :xml_parsing_failed}
    end

    test "entities declared in the internal subset are expanded" do
      assert {:ok, %Tree{root: %Element{children: [%Text{data: "\u00A0"}]}}} =
               Reader.read(~s(<!DOCTYPE si [<!ENTITY nbsp "&#160;">]><si>&nbsp;</si>))
    end

    test "trailing whitespace and comments are fine" do
      assert {:ok, _} = Reader.read("<si/>\n<!-- c -->\n")
    end

    test "empty input" do
      assert Reader.read("") == {:error, :bad_parameter}
    end

    test "a syntax error wins over an earlier language error, as in C" do
      assert Reader.read("<Foo><Bar></Foo>") == {:error, :xml_parsing_failed}
    end

    test "random bytes and deep nesting never raise" do
      for _ <- 1..20 do
        assert {:error, _} = Reader.read(:crypto.strong_rand_bytes(64))
      end

      deep = String.duplicate("<Ping xmlns=\"Ping\">", 2000) <> String.duplicate("</Ping>", 2000)
      assert {:ok, %Tree{}} = Reader.read(@as_doctype <> deep)
    end
  end

  test "tables are consistent with the tree's language" do
    tree = read!(@as_doctype <> ~s(<Ping xmlns="Ping:"><Status>1</Status></Ping>))
    lang = Tables.get(tree.lang)
    [%Element{name: {:token, entry}}] = tree.root.children
    assert Tables.tag_from_token(lang, entry.page, entry.token) == entry
  end
end
