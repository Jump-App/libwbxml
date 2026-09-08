# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Dmddf12 do
  @moduledoc false
  # WBXML token tables for language `:dmddf12` (WBXMLLanguage value 2204).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :dmddf12
  def lang_id, do: 2204

  @public_id %{
    wbxml_public_id: nil,
    xml_public_id: "-//OMA//DTD-DM-DDF 1.2//EN",
    root_element: "MgmtTree",
    dtd: "http://www.openmobilealliance.org/tech/DTD/dm_ddf-v1_2.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "AccessType", page: 0x02, token: 0x05, options: MapSet.new([])},
    %{name: "ACL", page: 0x02, token: 0x06, options: MapSet.new([])},
    %{name: "Add", page: 0x02, token: 0x07, options: MapSet.new([])},
    %{name: "b64", page: 0x02, token: 0x08, options: MapSet.new([])},
    %{name: "bin", page: 0x02, token: 0x09, options: MapSet.new([])},
    %{name: "bool", page: 0x02, token: 0x0A, options: MapSet.new([])},
    %{name: "chr", page: 0x02, token: 0x0B, options: MapSet.new([])},
    %{name: "CaseSense", page: 0x02, token: 0x0C, options: MapSet.new([])},
    %{name: "CIS", page: 0x02, token: 0x0D, options: MapSet.new([])},
    %{name: "Copy", page: 0x02, token: 0x0E, options: MapSet.new([])},
    %{name: "CS", page: 0x02, token: 0x0F, options: MapSet.new([])},
    %{name: "date", page: 0x02, token: 0x10, options: MapSet.new([])},
    %{name: "DDFName", page: 0x02, token: 0x11, options: MapSet.new([])},
    %{name: "DefaultValue", page: 0x02, token: 0x12, options: MapSet.new([])},
    %{name: "Delete", page: 0x02, token: 0x13, options: MapSet.new([])},
    %{name: "Description", page: 0x02, token: 0x14, options: MapSet.new([])},
    %{name: "DFFormat", page: 0x02, token: 0x15, options: MapSet.new([])},
    %{name: "DFProperties", page: 0x02, token: 0x16, options: MapSet.new([])},
    %{name: "DFTitle", page: 0x02, token: 0x17, options: MapSet.new([])},
    %{name: "DFType", page: 0x02, token: 0x18, options: MapSet.new([])},
    %{name: "Dynamic", page: 0x02, token: 0x19, options: MapSet.new([])},
    %{name: "Exec", page: 0x02, token: 0x1A, options: MapSet.new([])},
    %{name: "float", page: 0x02, token: 0x1B, options: MapSet.new([])},
    %{name: "Format", page: 0x02, token: 0x1C, options: MapSet.new([])},
    %{name: "Get", page: 0x02, token: 0x1D, options: MapSet.new([])},
    %{name: "int", page: 0x02, token: 0x1E, options: MapSet.new([])},
    %{name: "Man", page: 0x02, token: 0x1F, options: MapSet.new([])},
    %{name: "MgmtTree", page: 0x02, token: 0x20, options: MapSet.new([])},
    %{name: "MIME", page: 0x02, token: 0x21, options: MapSet.new([])},
    %{name: "Mod", page: 0x02, token: 0x22, options: MapSet.new([])},
    %{name: "Name", page: 0x02, token: 0x23, options: MapSet.new([])},
    %{name: "Node", page: 0x02, token: 0x24, options: MapSet.new([])},
    %{name: "node", page: 0x02, token: 0x25, options: MapSet.new([])},
    %{name: "NodeName", page: 0x02, token: 0x26, options: MapSet.new([])},
    %{name: "null", page: 0x02, token: 0x27, options: MapSet.new([])},
    %{name: "Occurrence", page: 0x02, token: 0x28, options: MapSet.new([])},
    %{name: "One", page: 0x02, token: 0x29, options: MapSet.new([])},
    %{name: "OneOrMore", page: 0x02, token: 0x2A, options: MapSet.new([])},
    %{name: "OneOrN", page: 0x02, token: 0x2B, options: MapSet.new([])},
    %{name: "Path", page: 0x02, token: 0x2C, options: MapSet.new([])},
    %{name: "Permanent", page: 0x02, token: 0x2D, options: MapSet.new([])},
    %{name: "Replace", page: 0x02, token: 0x2E, options: MapSet.new([])},
    %{name: "RTProperties", page: 0x02, token: 0x2F, options: MapSet.new([])},
    %{name: "Scope", page: 0x02, token: 0x30, options: MapSet.new([])},
    %{name: "Size", page: 0x02, token: 0x31, options: MapSet.new([])},
    %{name: "time", page: 0x02, token: 0x32, options: MapSet.new([])},
    %{name: "Title", page: 0x02, token: 0x33, options: MapSet.new([])},
    %{name: "TStamp", page: 0x02, token: 0x34, options: MapSet.new([])},
    %{name: "Type", page: 0x02, token: 0x35, options: MapSet.new([])},
    %{name: "Value", page: 0x02, token: 0x36, options: MapSet.new([])},
    %{name: "VerDTD", page: 0x02, token: 0x37, options: MapSet.new([])},
    %{name: "VerNo", page: 0x02, token: 0x38, options: MapSet.new([])},
    %{name: "xml", page: 0x02, token: 0x39, options: MapSet.new([])},
    %{name: "ZeroOrMore", page: 0x02, token: 0x3A, options: MapSet.new([])},
    %{name: "ZeroOrN", page: 0x02, token: 0x3B, options: MapSet.new([])},
    %{name: "ZeroOrOne", page: 0x02, token: 0x3C, options: MapSet.new([])}
  ]
  @tag_by_token Enum.reduce(@tags, %{}, fn e, acc -> Map.put_new(acc, {e.page, e.token}, e) end)
  @tag_by_name Enum.group_by(@tags, & &1.name)
  def tags, do: @tags
  def tag_by_token, do: @tag_by_token
  def tag_by_name, do: @tag_by_name

  @namespaces [
    %{uri: "syncml:dmddf1.2", page: 0x02}
  ]
  @namespace_by_page Enum.reduce(@namespaces, %{}, fn e, acc -> Map.put_new(acc, e.page, e) end)
  @page_by_namespace Enum.reduce(@namespaces, %{}, fn e, acc -> Map.put_new(acc, e.uri, e) end)
  def namespaces, do: @namespaces
  def namespace_by_page, do: @namespace_by_page
  def page_by_namespace, do: @page_by_namespace

  @attrs []
  @attr_by_token Enum.reduce(@attrs, %{}, fn e, acc -> Map.put_new(acc, {e.page, e.token}, e) end)
  @attr_by_name Enum.group_by(@attrs, & &1.name)
  def attrs, do: @attrs
  def attr_by_token, do: @attr_by_token
  def attr_by_name, do: @attr_by_name

  @attr_values []
  @attr_value_by_token Enum.reduce(@attr_values, %{}, fn e, acc ->
                         Map.put_new(acc, {e.page, e.token}, e)
                       end)
  def attr_values, do: @attr_values
  def attr_value_by_token, do: @attr_value_by_token

  @ext_values []
  @ext_value_by_token Enum.reduce(@ext_values, %{}, fn e, acc -> Map.put_new(acc, e.token, e) end)
  def ext_values, do: @ext_values
  def ext_value_by_token, do: @ext_value_by_token
end
