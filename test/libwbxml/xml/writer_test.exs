defmodule Libwbxml.XML.WriterTest do
  use ExUnit.Case, async: true

  alias Libwbxml.{Parser, Tables, Tree}
  alias Libwbxml.Tree.{Attribute, CData, Element, PI, SubTree, Text}
  alias Libwbxml.XML.Writer

  doctest Libwbxml.XML.Writer

  # Every expected document below was produced by `wbxml2xml` (libwbxml
  # 0.11.10) from the equivalent WBXML; see the vectors in the task report.

  @as_doctype ~s(<!DOCTYPE ActiveSync PUBLIC "-//MICROSOFT//DTD ActiveSync//EN" "http://www.microsoft.com/">)
  @si_doctype ~s(<!DOCTYPE si PUBLIC "-//WAPFORUM//DTD SI 1.0//EN" "http://www.wapforum.org/DTD/si.dtd">)
  @syncml_doctype ~s(<!DOCTYPE SyncML PUBLIC "-//SYNCML//DTD SyncML 1.1//EN" "http://www.syncml.org/docs/syncml_represent_v11_20020213.dtd">)

  defp tag(lang, name, page \\ nil) do
    {:token, Tables.tag_from_xml(Tables.get(lang), page, name) || raise("no tag #{name}")}
  end

  defp attr(lang, name, value) do
    {entry, _left} = Tables.attr_from_xml(Tables.get(lang), name, nil)
    %Attribute{name: {:token, entry}, value: value}
  end

  defp el(name, children), do: %Element{name: name, children: children}
  defp el(name, attrs, children), do: %Element{name: name, attrs: attrs, children: children}
  defp text(data), do: %Text{data: data}

  defp tree(lang, root), do: %Tree{lang: lang, orig_charset: 106, root: root}

  defp write!(tree, opts \\ %{}) do
    assert {:ok, xml} = Writer.write(tree, opts)
    xml
  end

  # ActiveSync <Ping xmlns="Ping:">children</Ping>
  defp ping(children), do: tree(:activesync, el(tag(:activesync, "Ping", 0x0D), children))

  describe "header and DOCTYPE" do
    test "PUBLIC form with newlines in indent format only" do
      doc = tree(:si10, el(tag(:si10, "si"), []))

      assert write!(doc) == ~s(<?xml version="1.0"?>\n#{@si_doctype}\n<si/>\n)
      assert write!(doc, %{format: :compact}) == ~s(<?xml version="1.0"?>#{@si_doctype}<si/>)
      assert write!(doc, %{format: :canonical}) == ~s(<?xml version="1.0"?>#{@si_doctype}<si/>)
    end

    test "SYSTEM form for a language without an XML public ID (OTA Settings)" do
      doc = tree(:ota_settings, el(tag(:ota_settings, "CHARACTERISTIC-LIST"), []))

      assert write!(doc) ==
               ~s(<?xml version="1.0"?>\n<!DOCTYPE CHARACTERISTIC-LIST SYSTEM "characteristic-list.dtd">\n<CHARACTERISTIC-LIST/>\n)
    end

    test "a tree without a language or root cannot be written" do
      root = el({:literal, "x"}, [])
      assert Writer.write(%Tree{lang: nil, root: root}) == {:error, :lang_table_undefined}
      assert Writer.write(%Tree{lang: :nope, root: root}) == {:error, :lang_table_undefined}
      assert Writer.write(%Tree{lang: :si10, root: nil}) == {:error, :bad_parameter}
    end
  end

  describe "elements and namespaces" do
    test "xmlns is written for the root and on every code page change" do
      # Ping (page 0x0D) > Status (page 0)
      doc = ping([el(tag(:activesync, "Status", 0), [text("s")])])

      assert write!(doc) ==
               ~s(<?xml version="1.0"?>\n#{@as_doctype}\n<Ping xmlns="Ping:">\n<Status xmlns="AirSync:">s</Status>\n</Ping>\n)
    end

    test "literal elements get no namespace, except a literal root (upstream quirk)" do
      assert write!(ping([el({:literal, "foo"}, [text("t")])])) =~
               ~s(<Ping xmlns="Ping:">\n<foo>t</foo>\n</Ping>)

      # NOTE(upstream-quirk): the code page of a literal root is its name length.
      literal_root = fn name -> tree(:activesync, el({:literal, name}, [])) end
      assert write!(literal_root.("unknown")) =~ ~s(<unknown xmlns="FolderHierarchy:"/>)
      assert write!(literal_root.("Ping")) =~ ~s(<Ping xmlns="Calendar:"/>)
      assert write!(literal_root.("x")) =~ ~s(<x xmlns="Contacts:"/>)
      # Page 0x20 has no namespace in ActiveSync.
      assert write!(literal_root.(String.duplicate("a", 32))) =~
               ~s(<#{String.duplicate("a", 32)}/>)
    end

    test "languages without a namespace table never write xmlns" do
      assert write!(tree(:si10, el(tag(:si10, "si"), []))) =~ "<si/>"
    end

    test "empty elements are self-closing, others get an end tag" do
      doc = ping([el(tag(:activesync, "Status", 0x0D), [])])
      assert write!(doc) =~ ~s(<Ping xmlns="Ping:">\n<Status/>\n</Ping>\n)
    end

    test "attributes are escaped, and dropped for languages without an attribute table" do
      si =
        tree(
          :si10,
          el(tag(:si10, "si"), [
            el(tag(:si10, "indication"), [attr(:si10, "href", ~s(a&"<>'\n))], [])
          ])
        )

      assert write!(si, %{format: :compact}) =~
               ~s(<indication href="a&amp;&quot;&lt;&gt;&apos;\n"/>)

      assert write!(si, %{format: :canonical}) =~
               ~s(<indication href="a&amp;&quot;&lt;&gt;&apos;&#10;"/>)

      conml =
        tree(:conml, el(tag(:conml, "All"), [%Attribute{name: {:literal, "a"}, value: "v"}], []))

      assert write!(conml) ==
               ~s(<?xml version="1.0"?>\n<!DOCTYPE ConML PUBLIC "-//CONML//DTD ConML//EN" "http://www.nokia.com/">\n<All/>\n)
    end
  end

  describe "text" do
    test "special characters are escaped; canonical format also normalises line ends and tabs" do
      doc = ping([text("t<>&'\"\r\n\t")])

      assert write!(doc, %{format: :compact}) =~
               ~s(<Ping xmlns="Ping:">t&lt;&gt;&amp;&apos;&quot;</Ping>)

      assert write!(doc, %{format: :canonical}) =~
               ~s(<Ping xmlns="Ping:">t&lt;&gt;&amp;&apos;&quot;&#13;&#10;&#9;</Ping>)
    end

    test "escape/2 returns the input unchanged when nothing needs escaping" do
      assert Writer.escape("plain", false) == "plain"
      assert IO.iodata_to_binary(Writer.escape("a\tb", false)) == "a\tb"
      assert IO.iodata_to_binary(Writer.escape("a\tb", true)) == "a&#9;b"
    end

    test "whitespace-only text is dropped and blanks are stripped unless preserved or canonical" do
      ws = tree(:activesync, el(tag(:activesync, "ServerId", 0), [text(" ")]))
      assert write!(ws) =~ ~s(<ServerId xmlns="AirSync:"></ServerId>\n)
      assert write!(ws, %{format: :compact}) =~ ~s(<ServerId xmlns="AirSync:"></ServerId>)
      assert write!(ws, %{format: :canonical}) =~ ~s(<ServerId xmlns="AirSync:"> </ServerId>)

      assert write!(ws, %{preserve_whitespace: true}) =~
               ~s(<ServerId xmlns="AirSync:"> </ServerId>\n)

      mixed =
        tree(
          :activesync,
          el(tag(:activesync, "ServerId", 0), [
            text(" a "),
            el(tag(:activesync, "Status", 0), [text(" b ")])
          ])
        )

      assert write!(mixed) =~ ~s(<ServerId xmlns="AirSync:">\na<Status>b</Status>\n</ServerId>\n)

      assert write!(mixed, %{preserve_whitespace: true}) =~
               ~s(<ServerId xmlns="AirSync:">\n a <Status> b </Status>\n</ServerId>\n)
    end

    test "text followed by an empty element reproduces upstream's in_content newline" do
      doc = ping([text("text"), el(tag(:activesync, "Status", 0x0D), [])])
      assert write!(doc) =~ ~s(<Ping xmlns="Ping:">\ntext<Status/>\n\n</Ping>\n)
      assert write!(doc, %{indent: 2}) =~ ~s(<Ping xmlns="Ping:">\ntext  <Status/>\n\n</Ping>\n)
      assert write!(doc, %{format: :compact}) =~ ~s(<Ping xmlns="Ping:">text<Status/></Ping>)
    end

    test "indent delta applies per nesting level, only to elements with element children" do
      doc =
        ping([
          el(tag(:activesync, "Folders", 0x0D), [
            el(tag(:activesync, "Folder", 0x0D), [text("f")])
          ])
        ])

      assert write!(doc, %{indent: 2}) =~
               ~s(<Ping xmlns="Ping:">\n  <Folders>\n    <Folder>f</Folder>\n  </Folders>\n</Ping>\n)

      # The delta is ignored outside the indent format.
      assert write!(doc, %{format: :compact, indent: 2}) =~
               ~s(<Ping xmlns="Ping:"><Folders><Folder>f</Folder></Folders></Ping>)
    end

    test "binary tags are base64-encoded, even when their content is blank" do
      # AirSyncBase (page 0x11) Content is a :binary tag; Data of the same page is not.
      content = tag(:activesync, "Content", 0x11)
      data = tag(:activesync, "Data", 0x11)

      assert write!(tree(:activesync, el(content, [text(<<1, 2, 3>>)]))) =~
               ~s(<Content xmlns="AirSyncBase:">AQID</Content>)

      assert write!(tree(:activesync, el(content, [text(" ")]))) =~
               ~s(<Content xmlns="AirSyncBase:">IA==</Content>)

      assert Writer.write(tree(:activesync, el(content, [text("")]))) == {:error, :b64_enc}

      assert write!(tree(:activesync, el(data, [text(<<1, 2, 3>>)]))) =~
               ~s(<Data xmlns="AirSyncBase:">) <> <<1, 2, 3>> <> "</Data>"
    end

    test "SyncML <Type> announcing embedded WBXML is rewritten to the XML type" do
      type = fn lang, value -> tree(lang, el(tag(lang, "Type", 1), [text(value)])) end

      assert write!(type.(:syncml11, "application/vnd.syncml-devinf+wbxml"), %{format: :compact}) =~
               ~s(<Type xmlns="syncml:metinf">application/vnd.syncml-devinf+xml</Type>)

      assert write!(type.(:syncml12, "application/vnd.syncml.dmtnds+wbxml"), %{format: :compact}) =~
               ~s(<Type xmlns="syncml:metinf">application/vnd.syncml.dmtnds+xml</Type>)

      assert write!(type.(:syncml11, "application/vnd.syncml.dmtnds+wbxml"), %{format: :compact}) =~
               ~s(<Type xmlns="syncml:metinf">application/vnd.syncml.dmtnds+wbxml</Type>)

      assert write!(type.(:syncml11, "text/x-vcard"), %{format: :compact}) =~
               ~s(<Type xmlns="syncml:metinf">text/x-vcard</Type>)
    end
  end

  describe "CDATA, sub-trees and other nodes" do
    test "CDATA sections are written verbatim" do
      data = el(tag(:syncml11, "Data", 0), [%CData{children: [text("a<b\n")]}])

      assert write!(tree(:syncml11, data), %{format: :canonical}) =~
               ~s(<Data xmlns="SYNCML:SYNCML1.1"><![CDATA[a<b\n]]></Data>)

      nested =
        el(tag(:syncml11, "Data", 0), [
          %CData{children: [text("B"), %CData{children: [text("A")]}]}
        ])

      assert write!(tree(:syncml11, nested)) =~
               ~s(<Data xmlns="SYNCML:SYNCML1.1"><![CDATA[B<![CDATA[A]]>]]></Data>\n)
    end

    test "embedded documents are written inline without header at the current indentation" do
      devinf =
        tree(
          :devinf11,
          el(tag(:devinf11, "DevInf"), [el(tag(:devinf11, "VerDTD"), [text("1.1")])])
        )

      doc =
        tree(
          :syncml11,
          el(tag(:syncml11, "SyncML"), [el(tag(:syncml11, "Data", 0), [%SubTree{tree: devinf}])])
        )

      assert write!(doc) ==
               ~s(<?xml version="1.0"?>\n#{@syncml_doctype}\n<SyncML xmlns="SYNCML:SYNCML1.1">\n) <>
                 ~s(<Data><DevInf xmlns="syncml:devinf">\n<VerDTD>1.1</VerDTD>\n</DevInf>\n</Data>\n</SyncML>\n)

      assert write!(doc, %{indent: 2}) =~
               ~s(<SyncML xmlns="SYNCML:SYNCML1.1">\n  <Data>  <DevInf xmlns="syncml:devinf">\n    <VerDTD>1.1</VerDTD>\n  </DevInf>\n</Data>\n</SyncML>\n)

      assert Writer.write(
               tree(:syncml11, el(tag(:syncml11, "SyncML"), [%SubTree{tree: %Tree{lang: nil}}]))
             ) ==
               {:error, :bad_parameter}
    end

    test "processing instructions and unknown nodes are rejected" do
      assert Writer.write(ping([%PI{target: "x", data: "y"}])) == {:error, :not_implemented}
      assert Writer.write(ping([:bogus])) == {:error, :xml_node_not_allowed}
    end
  end

  describe "end to end" do
    test "a parsed ActiveSync document renders as wbxml2xml does" do
      wbxml = <<3, 1, 0x6A, 0, 0, 0x0D, 0x45, 0x47, 3, "1", 0, 1, 1>>
      {:ok, tree} = Parser.parse(wbxml, %{language: :activesync})

      assert write!(tree, %{format: :indent, indent: 0}) ==
               ~s(<?xml version="1.0"?>\n#{@as_doctype}\n<Ping xmlns="Ping:">\n<Status>1</Status>\n</Ping>\n)
    end
  end
end
