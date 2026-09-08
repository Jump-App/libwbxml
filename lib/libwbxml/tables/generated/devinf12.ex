# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Devinf12 do
  @moduledoc false
  # WBXML token tables for language `:devinf12` (WBXMLLanguage value 2202).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :devinf12
  def lang_id, do: 2202

  @public_id %{
    wbxml_public_id: 0x1203,
    xml_public_id: "-//SYNCML//DTD DevInf 1.2//EN",
    root_element: "DevInf",
    dtd: "http://www.openmobilealliance.org/tech/DTD/OMA-SyncML-Device_Information-DTD-1.2.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "CTCap", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "CTType", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "DataStore", page: 0x00, token: 0x07, options: MapSet.new([])},
    %{name: "DataType", page: 0x00, token: 0x08, options: MapSet.new([])},
    %{name: "DevID", page: 0x00, token: 0x09, options: MapSet.new([])},
    %{name: "DevInf", page: 0x00, token: 0x0A, options: MapSet.new([])},
    %{name: "DevTyp", page: 0x00, token: 0x0B, options: MapSet.new([])},
    %{name: "DisplayName", page: 0x00, token: 0x0C, options: MapSet.new([])},
    %{name: "DSMem", page: 0x00, token: 0x0D, options: MapSet.new([])},
    %{name: "Ext", page: 0x00, token: 0x0E, options: MapSet.new([])},
    %{name: "FwV", page: 0x00, token: 0x0F, options: MapSet.new([])},
    %{name: "HwV", page: 0x00, token: 0x10, options: MapSet.new([])},
    %{name: "Man", page: 0x00, token: 0x11, options: MapSet.new([])},
    %{name: "MaxGUIDSize", page: 0x00, token: 0x12, options: MapSet.new([])},
    %{name: "MaxID", page: 0x00, token: 0x13, options: MapSet.new([])},
    %{name: "MaxMem", page: 0x00, token: 0x14, options: MapSet.new([])},
    %{name: "Mod", page: 0x00, token: 0x15, options: MapSet.new([])},
    %{name: "OEM", page: 0x00, token: 0x16, options: MapSet.new([])},
    %{name: "ParamName", page: 0x00, token: 0x17, options: MapSet.new([])},
    %{name: "PropName", page: 0x00, token: 0x18, options: MapSet.new([])},
    %{name: "Rx", page: 0x00, token: 0x19, options: MapSet.new([])},
    %{name: "Rx-Pref", page: 0x00, token: 0x1A, options: MapSet.new([])},
    %{name: "SharedMem", page: 0x00, token: 0x1B, options: MapSet.new([])},
    %{name: "MaxSize", page: 0x00, token: 0x1C, options: MapSet.new([])},
    %{name: "SourceRef", page: 0x00, token: 0x1D, options: MapSet.new([])},
    %{name: "SwV", page: 0x00, token: 0x1E, options: MapSet.new([])},
    %{name: "SyncCap", page: 0x00, token: 0x1F, options: MapSet.new([])},
    %{name: "SyncType", page: 0x00, token: 0x20, options: MapSet.new([])},
    %{name: "Tx", page: 0x00, token: 0x21, options: MapSet.new([])},
    %{name: "Tx-Pref", page: 0x00, token: 0x22, options: MapSet.new([])},
    %{name: "ValEnum", page: 0x00, token: 0x23, options: MapSet.new([])},
    %{name: "VerCT", page: 0x00, token: 0x24, options: MapSet.new([])},
    %{name: "VerDTD", page: 0x00, token: 0x25, options: MapSet.new([])},
    %{name: "XNam", page: 0x00, token: 0x26, options: MapSet.new([])},
    %{name: "XVal", page: 0x00, token: 0x27, options: MapSet.new([])},
    %{name: "UTC", page: 0x00, token: 0x28, options: MapSet.new([])},
    %{name: "SupportNumberOfChanges", page: 0x00, token: 0x29, options: MapSet.new([])},
    %{name: "SupportLargeObjs", page: 0x00, token: 0x2A, options: MapSet.new([])},
    %{name: "Property", page: 0x00, token: 0x2B, options: MapSet.new([])},
    %{name: "PropParam", page: 0x00, token: 0x2C, options: MapSet.new([])},
    %{name: "MaxOccur", page: 0x00, token: 0x2D, options: MapSet.new([])},
    %{name: "NoTruncate", page: 0x00, token: 0x2E, options: MapSet.new([])},
    %{name: "Filter-Rx", page: 0x00, token: 0x30, options: MapSet.new([])},
    %{name: "FilterCap", page: 0x00, token: 0x31, options: MapSet.new([])},
    %{name: "FilterKeyword", page: 0x00, token: 0x32, options: MapSet.new([])},
    %{name: "FieldLevel", page: 0x00, token: 0x33, options: MapSet.new([])},
    %{name: "SupportHierarchicalSync", page: 0x00, token: 0x34, options: MapSet.new([])}
  ]
  @tag_by_token Enum.reduce(@tags, %{}, fn e, acc -> Map.put_new(acc, {e.page, e.token}, e) end)
  @tag_by_name Enum.group_by(@tags, & &1.name)
  def tags, do: @tags
  def tag_by_token, do: @tag_by_token
  def tag_by_name, do: @tag_by_name

  @namespaces [
    %{uri: "syncml:devinf", page: 0x00}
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
