defmodule Libwbxml.TablesTest do
  use ExUnit.Case, async: true

  alias Libwbxml.Tables
  alias Libwbxml.Tables.Language

  @counts_fixture Path.expand("../fixtures/tables_counts.exs", __DIR__)

  @languages [
    :wml10,
    :wml11,
    :wml12,
    :wml13,
    :wta10,
    :wtawml12,
    :channel11,
    :channel12,
    :si10,
    :sl10,
    :co10,
    :prov10,
    :emn10,
    :drmrel10,
    :ota_settings,
    :syncml10,
    :devinf10,
    :syncml11,
    :devinf11,
    :metinf11,
    :syncml12,
    :devinf12,
    :metinf12,
    :dmddf12,
    :wv_csp11,
    :wv_csp12,
    :airsync,
    :activesync,
    :conml
  ]

  describe "languages/0 and get/1" do
    test "lists the 29 languages of this build in WBXMLLanguage enum order" do
      assert Tables.languages() == @languages
    end

    test "main_table_order/0 has the same languages in C main-table order" do
      order = Tables.main_table_order()
      assert Enum.sort(order) == Enum.sort(@languages)
      # SyncML 1.2 precedes 1.1 and 1.0 in sv_table_entry[].
      assert Enum.find_index(order, &(&1 == :syncml12)) <
               Enum.find_index(order, &(&1 == :syncml11))

      assert List.first(order) == :wml10
      assert List.last(order) == :conml
    end

    test "every language resolves to a Language struct with its own lang" do
      for lang <- Tables.languages() do
        assert %Language{lang: ^lang, lang_id: id} = Tables.get(lang)
        assert is_integer(id) and id > 0
      end
    end

    test "unknown languages return nil / raise" do
      assert Tables.get(:metinf10) == nil
      assert Tables.get(:nope) == nil
      assert_raise ArgumentError, fn -> Tables.get!(:nope) end
    end

    test "WML 1.0-1.2 share the WML 1.3 tables (WBXML_TABLES_SEPARATE_WML_VERSIONS off)" do
      wml13 = Tables.get(:wml13)

      for lang <- [:wml10, :wml11, :wml12] do
        t = Tables.get(lang)
        assert t.tags == wml13.tags
        assert t.attrs == wml13.attrs
        assert t.attr_values == wml13.attr_values
        assert t.public_id != wml13.public_id
      end
    end

    test "AirSync and ActiveSync share tags and attrs but not namespaces" do
      airsync = Tables.get(:airsync)
      activesync = Tables.get(:activesync)
      assert airsync.tags == activesync.tags
      assert airsync.attrs == activesync.attrs
      assert airsync.namespaces != activesync.namespaces
      assert hd(airsync.namespaces).uri == "http://synce.org/formats/airsync_wm5/airsync"
      assert hd(activesync.namespaces).uri == "AirSync:"
    end
  end

  describe "table counts" do
    test "match the generator's counts fixture" do
      {counts, _} = Code.eval_file(@counts_fixture)
      assert map_size(counts) == length(@languages)

      for {lang, expected} <- counts do
        t = Tables.get(lang)

        actual = %{
          tags: length(t.tags),
          namespaces: length(t.namespaces),
          attrs: length(t.attrs),
          attr_values: length(t.attr_values),
          ext_values: length(t.ext_values)
        }

        assert actual == expected, "counts for #{lang}"
      end
    end

    test "reverse maps are consistent with the lists" do
      for lang <- Tables.languages() do
        t = Tables.get(lang)

        assert Enum.uniq_by(t.tags, &{&1.page, &1.token}) |> length() ==
                 map_size(t.tag_by_token)

        assert t.tag_by_name |> Map.values() |> List.flatten() |> Enum.sort() ==
                 Enum.sort(t.tags)

        assert map_size(t.attr_by_token) ==
                 Enum.uniq_by(t.attrs, &{&1.page, &1.token}) |> length()

        assert map_size(t.attr_value_by_token) == length(t.attr_values)
        assert map_size(t.ext_value_by_token) == length(t.ext_values)
        assert map_size(t.namespace_by_page) == length(t.namespaces)
        assert map_size(t.page_by_namespace) == length(t.namespaces)
      end
    end

    test "tag code pages form contiguous runs (tag_from_xml relies on it, as C does)" do
      for lang <- Tables.languages() do
        pages = Tables.get(lang).tags |> Enum.map(& &1.page) |> Enum.dedup()
        assert pages == Enum.uniq(pages), "non-contiguous tag pages in #{lang}"
      end
    end
  end

  describe "spot checks against wbxml_tables.c" do
    test "ActiveSync Ping is page 0x0D token 0x05" do
      t = Tables.get(:activesync)

      assert %{name: "Ping", page: 0x0D, token: 0x05, options: options} =
               Tables.tag_from_token(t, 0x0D, 0x05)

      assert options == MapSet.new()
      assert Tables.tag_from_xml(t, 0x0D, "Ping").token == 0x05
    end

    test "ActiveSync binary tags carry the :binary option" do
      t = Tables.get(:activesync)
      assert Tables.tag_from_token(t, 0x0A, 0x1C).name == "Data"
      assert Tables.tag_from_token(t, 0x0A, 0x1C).options == MapSet.new([:binary])
      assert Tables.tag_from_token(t, 0x11, 0x1F).name == "Content"
      assert Tables.tag_from_token(t, 0x11, 0x1F).options == MapSet.new([:binary])
      assert Tables.tag_from_token(t, 0x0E, 0x0A).options == MapSet.new()

      binary_tags = for tag <- t.tags, :binary in tag.options, do: {tag.page, tag.token}

      assert binary_tags == [
               {0x0A, 0x1C},
               {0x0F, 0x20},
               {0x10, 0x12},
               {0x11, 0x1F},
               {0x14, 0x18},
               {0x15, 0x10},
               {0x16, 0x09},
               {0x16, 0x0A}
             ]
    end

    test "SI si tag is page 0 token 0x05 and href has value prefixes" do
      t = Tables.get(:si10)
      assert %{name: "si", page: 0x00, token: 0x05} = Tables.tag_from_token(t, 0, 0x05)
      assert %{name: "href", value_prefix: nil, token: 0x0B} = Tables.attr_from_token(t, 0, 0x0B)

      assert %{name: "href", value_prefix: "http://www.", token: 0x0D} =
               Tables.attr_from_token(t, 0, 0x0D)

      assert %{name: "action", value_prefix: "signal-high", token: 0x08} =
               Tables.attr_from_token(t, 0, 0x08)
    end

    test "WML 1.3 href https:// prefix is token 0x4C, shared by WML 1.1" do
      for lang <- [:wml13, :wml11] do
        t = Tables.get(lang)

        assert %{name: "href", value_prefix: "https://", page: 0x00, token: 0x4C} =
                 Tables.attr_from_token(t, 0, 0x4C)

        assert %{name: "http-equiv", value_prefix: "Content-Type", token: 0x5B} =
                 Tables.attr_from_token(t, 0, 0x5B)
      end
    end

    test "WV-CSP extension values" do
      t = Tables.get(:wv_csp12)
      assert %{value: "www.wireless-village.org", token: 0x30} = Tables.ext_from_token(t, 0x30)

      assert %{value: "application/vnd.wap.mms-message", token: 0x04} =
               Tables.ext_from_xml(t, "application/vnd.wap.mms-message")

      assert Tables.ext_from_token(t, 0xFF) == nil
      assert Tables.ext_from_xml(t, "nope") == nil
      # First entry is the longest: the table is sorted by length for the encoder.
      assert hd(t.ext_values).value == "application/vnd.wap.mms-message"
    end

    test "namespaces map to code pages" do
      assert Tables.page_for_xmlns(Tables.get(:activesync), "Ping:") == 0x0D
      assert Tables.xmlns_for_page(Tables.get(:activesync), 0x0D) == "Ping:"
      assert Tables.page_for_xmlns(Tables.get(:syncml11), "syncml:metinf") == 0x01
      assert Tables.xmlns_for_page(Tables.get(:syncml11), 0) == "SYNCML:SYNCML1.1"
      assert Tables.page_for_xmlns(Tables.get(:dmddf12), "syncml:dmddf1.2") == 0x02
      assert Tables.xmlns_for_page(Tables.get(:devinf10), 0) == "syncml:devinf"
      # C returns 0 for unknown namespaces and for languages without a table.
      assert Tables.page_for_xmlns(Tables.get(:activesync), "ping:") == 0
      assert Tables.page_for_xmlns(Tables.get(:si10), "anything") == 0
      assert Tables.xmlns_for_page(Tables.get(:si10), 0) == nil
      assert Tables.xmlns_for_page(Tables.get(:activesync), 0x7F) == nil
    end

    test "public IDs" do
      assert Tables.get(:activesync).public_id == %{
               wbxml_public_id: nil,
               xml_public_id: "-//MICROSOFT//DTD ActiveSync//EN",
               root_element: "ActiveSync",
               dtd: "http://www.microsoft.com/"
             }

      assert Tables.get(:ota_settings).public_id == %{
               wbxml_public_id: nil,
               xml_public_id: nil,
               root_element: "CHARACTERISTIC-LIST",
               dtd: "characteristic-list.dtd"
             }

      assert Tables.get(:syncml11).public_id.wbxml_public_id == 0x0FD3
      assert Tables.get(:wml13).public_id.wbxml_public_id == 0x0A
      assert Tables.get(:conml).public_id.wbxml_public_id == 0x8F
      assert Tables.get(:channel11).public_id.dtd == ""
    end

    test "wbxml_public_id/1 returns 0x01 for languages without one, like C" do
      assert Tables.wbxml_public_id(:syncml11) == 0x0FD3
      assert Tables.wbxml_public_id(:activesync) == 0x01
      assert Tables.wbxml_public_id(:nope) == 0x01
    end

    test "the duplicated AirSync token {0x0E, 0x10} resolves to the first entry" do
      t = Tables.get(:airsync)
      assert Tables.tag_from_token(t, 0x0E, 0x10).name == "DeviceEncryptionEnabled"
      assert Tables.tag_from_xml(t, 0x0E, "RequireStorageCardEncryption").token == 0x10
    end
  end

  describe "get_by_wbxml_public_id/1 and get_by_xml_public_id/1" do
    test "finds languages by WBXML public ID in main-table order" do
      assert %Language{lang: :syncml11} = Tables.get_by_wbxml_public_id(0x0FD3)
      assert %Language{lang: :wml13} = Tables.get_by_wbxml_public_id(0x0A)
      assert %Language{lang: :wv_csp11} = Tables.get_by_wbxml_public_id(0x10)
      assert Tables.get_by_wbxml_public_id(0x01) == nil
      assert Tables.get_by_wbxml_public_id(0x7FFF) == nil
    end

    test "finds languages by XML public ID case-insensitively" do
      assert %Language{lang: :activesync} =
               Tables.get_by_xml_public_id("-//microsoft//dtd activesync//en")

      assert %Language{lang: :wv_csp11} =
               Tables.get_by_xml_public_id("-//OMA//DTD WV-CSP 1.1//EN")

      assert Tables.get_by_xml_public_id("-//NOPE//EN") == nil
    end
  end

  describe "search/3" do
    test "finds ActiveSync by public ID case-insensitively" do
      assert %Language{lang: :activesync} =
               Tables.search("-//MICROSOFT//DTD ACTIVESYNC//EN", nil, nil)

      assert %Language{lang: :activesync} =
               Tables.search("-//microsoft//dtd activesync//en", "ignored", "ignored")

      assert %Language{lang: :airsync} = Tables.search("-//AIRSYNC//DTD AirSync//EN", nil, nil)
    end

    test "falls back to the system ID (exact match) - OTA has no public ID" do
      assert %Language{lang: :ota_settings} = Tables.search(nil, "characteristic-list.dtd", nil)

      assert %Language{lang: :ota_settings} =
               Tables.search("-//NOT//A//DTD", "characteristic-list.dtd", nil)

      assert Tables.search(nil, "CHARACTERISTIC-LIST.DTD", nil) == nil

      assert %Language{lang: :syncml11} =
               Tables.search(
                 nil,
                 "http://www.syncml.org/docs/syncml_represent_v11_20020213.dtd",
                 nil
               )

      # Channel 1.1's DTD is "" in C, so the empty system ID matches it.
      assert %Language{lang: :channel11} = Tables.search(nil, "", nil)
    end

    test "falls back to the root element: SyncML resolves to 1.2 (first in main table)" do
      assert %Language{lang: :syncml12} = Tables.search(nil, nil, "SyncML")
      assert %Language{lang: :syncml12} = Tables.search(nil, nil, {nil, "SyncML"})
      assert %Language{lang: :syncml12} = Tables.search(nil, nil, {"", "SyncML"})
      assert %Language{lang: :devinf12} = Tables.search(nil, nil, "DevInf")
      assert %Language{lang: :si10} = Tables.search(nil, nil, "si")
      assert %Language{lang: :wml10} = Tables.search(nil, nil, "wml")
      assert Tables.search(nil, nil, "SYNCML") == nil
      assert Tables.search(nil, nil, "nope") == nil
    end

    test "a namespaced root (uri|local) is matched against the first namespace entry as a prefix" do
      assert %Language{lang: :syncml11} = Tables.search(nil, nil, "SYNCML:SYNCML1.1|SyncML")
      assert %Language{lang: :syncml11} = Tables.search(nil, nil, {"syncml:syncml1.1", "SyncML"})
      assert %Language{lang: :syncml10} = Tables.search(nil, nil, "SYNCML:SYNCML1.0|SyncML")
      assert %Language{lang: :activesync} = Tables.search(nil, nil, {"AirSync:", "Ping"})

      assert %Language{lang: :airsync} =
               Tables.search(nil, nil, "http://synce.org/formats/airsync_wm5/airsync|Sync")

      assert %Language{lang: :devinf12} = Tables.search(nil, nil, "syncml:devinf|DevInf")
      assert %Language{lang: :dmddf12} = Tables.search(nil, nil, "syncml:dmddf1.2|MgmtTree")
      # Only the first namespace entry is considered.
      assert Tables.search(nil, nil, "syncml:metinf|MetInf") == nil
      # With a separator present, the root element scan never matches.
      assert Tables.search(nil, nil, "urn:unknown|SyncML") == nil
    end

    test "nil everywhere finds nothing" do
      assert Tables.search(nil, nil, nil) == nil
    end
  end

  describe "tag_from_xml/3" do
    test "prefers the current code page, then the first entry in table order" do
      t = Tables.get(:activesync)
      pages = for %{name: "Data"} = e <- t.tags, do: e.page
      assert pages == [0x0A, 0x0E, 0x10, 0x11, 0x14]

      assert %{page: 0x11, token: 0x0B} = Tables.tag_from_xml(t, 0x11, "Data")
      assert %{page: 0x14, token: 0x0C} = Tables.tag_from_xml(t, 0x14, "Data")
      assert %{page: 0x0A, token: 0x1C} = Tables.tag_from_xml(t, nil, "Data")
      assert %{page: 0x0A, token: 0x1C} = Tables.tag_from_xml(t, -1, "Data")
      # Current page without the tag: first entry in another page.
      assert %{page: 0x0A, token: 0x1C} = Tables.tag_from_xml(t, 0x0D, "Data")
      assert Tables.tag_from_xml(t, 0, "NoSuchTag") == nil
    end

    test "returns nil for languages without a tag table entry" do
      assert Tables.tag_from_xml(Tables.get(:sl10), 0, "si") == nil
      assert Tables.tag_from_token(Tables.get(:sl10), 0, 0x06) == nil
    end
  end

  describe "attr_from_xml/3" do
    test "picks the longest matching value prefix and returns the remainder" do
      t = Tables.get(:sl10)

      assert {%{token: 0x0C, value_prefix: "https://www."}, "example.com/"} =
               Tables.attr_from_xml(t, "href", "https://www.example.com/")

      assert {%{token: 0x0B, value_prefix: "https://"}, "example.com/"} =
               Tables.attr_from_xml(t, "href", "https://example.com/")

      assert {%{token: 0x0A, value_prefix: "http://www."}, "x"} =
               Tables.attr_from_xml(t, "href", "http://www.x")

      assert {%{token: 0x09, value_prefix: "http://"}, "x"} =
               Tables.attr_from_xml(t, "href", "http://x")
    end

    test "an exact value match leaves nothing to encode" do
      t = Tables.get(:sl10)

      assert {%{token: 0x07, value_prefix: "cache"}, nil} =
               Tables.attr_from_xml(t, "action", "cache")

      assert {%{token: 0x09, value_prefix: "http://"}, nil} =
               Tables.attr_from_xml(t, "href", "http://")
    end

    test "falls back to the plain-name entry with the whole value left" do
      t = Tables.get(:sl10)

      assert {%{token: 0x08, value_prefix: nil}, "ftp://x"} =
               Tables.attr_from_xml(t, "href", "ftp://x")

      assert {%{token: 0x08, value_prefix: nil}, nil} = Tables.attr_from_xml(t, "href", nil)
      # No plain-name entry for "action": an unknown value finds nothing.
      assert Tables.attr_from_xml(t, "action", "explode") == nil
      assert Tables.attr_from_xml(t, "action", nil) == nil
      assert Tables.attr_from_xml(t, "nope", "x") == nil
    end

    test "a value equal to a prefix but shorter than a later prefix matches exactly" do
      t = Tables.get(:si10)
      assert {%{token: 0x0C}, nil} = Tables.attr_from_xml(t, "href", "http://")
      assert {%{token: 0x0D}, "a"} = Tables.attr_from_xml(t, "href", "http://www.a")
    end

    test "languages without an attribute table find nothing" do
      assert Tables.attr_from_xml(Tables.get(:syncml11), "href", "x") == nil
    end
  end

  describe "attribute values" do
    test "attr_value_from_token/3 and contains_attr_value?/2" do
      t = Tables.get(:sl10)
      assert %{value: ".com/", page: 0, token: 0x85} = Tables.attr_value_from_token(t, 0, 0x85)
      assert Tables.attr_value_from_token(t, 0, 0x05) == nil
      assert Tables.contains_attr_value?(t, "http://example.com/x")
      refute Tables.contains_attr_value?(t, "http://example.com")
      refute Tables.contains_attr_value?(Tables.get(:syncml11), ".com/")
    end
  end

  describe "CLI names" do
    test "round-trip for every language" do
      for lang <- Tables.languages() do
        name = Tables.cli_name(lang)
        assert is_binary(name)
        assert Tables.from_cli_name(name) == lang
      end

      assert Tables.from_cli_name("ACTIVESYNC") == :activesync
      assert Tables.from_cli_name("CSP11") == :wv_csp11
      assert Tables.from_cli_name("OTA") == :ota_settings
      assert Tables.from_cli_name("activesync") == nil
    end
  end
end
