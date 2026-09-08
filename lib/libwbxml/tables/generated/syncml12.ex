# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Syncml12 do
  @moduledoc false
  # WBXML token tables for language `:syncml12` (WBXMLLanguage value 2201).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :syncml12
  def lang_id, do: 2201

  @public_id %{
    wbxml_public_id: 0x1201,
    xml_public_id: "-//SYNCML//DTD SyncML 1.2//EN",
    root_element: "SyncML",
    dtd: "http://www.openmobilealliance.org/tech/DTD/OMA-TS-SyncML_RepPro_DTD-V1_2.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "Add", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "Alert", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "Archive", page: 0x00, token: 0x07, options: MapSet.new([])},
    %{name: "Atomic", page: 0x00, token: 0x08, options: MapSet.new([])},
    %{name: "Chal", page: 0x00, token: 0x09, options: MapSet.new([])},
    %{name: "Cmd", page: 0x00, token: 0x0A, options: MapSet.new([])},
    %{name: "CmdID", page: 0x00, token: 0x0B, options: MapSet.new([])},
    %{name: "CmdRef", page: 0x00, token: 0x0C, options: MapSet.new([])},
    %{name: "Copy", page: 0x00, token: 0x0D, options: MapSet.new([])},
    %{name: "Cred", page: 0x00, token: 0x0E, options: MapSet.new([])},
    %{name: "Data", page: 0x00, token: 0x0F, options: MapSet.new([])},
    %{name: "Delete", page: 0x00, token: 0x10, options: MapSet.new([])},
    %{name: "Exec", page: 0x00, token: 0x11, options: MapSet.new([])},
    %{name: "Final", page: 0x00, token: 0x12, options: MapSet.new([])},
    %{name: "Get", page: 0x00, token: 0x13, options: MapSet.new([])},
    %{name: "Item", page: 0x00, token: 0x14, options: MapSet.new([])},
    %{name: "Lang", page: 0x00, token: 0x15, options: MapSet.new([])},
    %{name: "LocName", page: 0x00, token: 0x16, options: MapSet.new([])},
    %{name: "LocURI", page: 0x00, token: 0x17, options: MapSet.new([])},
    %{name: "Map", page: 0x00, token: 0x18, options: MapSet.new([])},
    %{name: "MapItem", page: 0x00, token: 0x19, options: MapSet.new([])},
    %{name: "Meta", page: 0x00, token: 0x1A, options: MapSet.new([])},
    %{name: "MsgID", page: 0x00, token: 0x1B, options: MapSet.new([])},
    %{name: "MsgRef", page: 0x00, token: 0x1C, options: MapSet.new([])},
    %{name: "NoResp", page: 0x00, token: 0x1D, options: MapSet.new([])},
    %{name: "NoResults", page: 0x00, token: 0x1E, options: MapSet.new([])},
    %{name: "Put", page: 0x00, token: 0x1F, options: MapSet.new([])},
    %{name: "Replace", page: 0x00, token: 0x20, options: MapSet.new([])},
    %{name: "RespURI", page: 0x00, token: 0x21, options: MapSet.new([])},
    %{name: "Results", page: 0x00, token: 0x22, options: MapSet.new([])},
    %{name: "Search", page: 0x00, token: 0x23, options: MapSet.new([])},
    %{name: "Sequence", page: 0x00, token: 0x24, options: MapSet.new([])},
    %{name: "SessionID", page: 0x00, token: 0x25, options: MapSet.new([])},
    %{name: "SftDel", page: 0x00, token: 0x26, options: MapSet.new([])},
    %{name: "Source", page: 0x00, token: 0x27, options: MapSet.new([])},
    %{name: "SourceRef", page: 0x00, token: 0x28, options: MapSet.new([])},
    %{name: "Status", page: 0x00, token: 0x29, options: MapSet.new([])},
    %{name: "Sync", page: 0x00, token: 0x2A, options: MapSet.new([])},
    %{name: "SyncBody", page: 0x00, token: 0x2B, options: MapSet.new([])},
    %{name: "SyncHdr", page: 0x00, token: 0x2C, options: MapSet.new([])},
    %{name: "SyncML", page: 0x00, token: 0x2D, options: MapSet.new([])},
    %{name: "Target", page: 0x00, token: 0x2E, options: MapSet.new([])},
    %{name: "TargetRef", page: 0x00, token: 0x2F, options: MapSet.new([])},
    %{name: "Reserved for future use", page: 0x00, token: 0x30, options: MapSet.new([])},
    %{name: "VerDTD", page: 0x00, token: 0x31, options: MapSet.new([])},
    %{name: "VerProto", page: 0x00, token: 0x32, options: MapSet.new([])},
    %{name: "NumberOfChanges", page: 0x00, token: 0x33, options: MapSet.new([])},
    %{name: "MoreData", page: 0x00, token: 0x34, options: MapSet.new([])},
    %{name: "Field", page: 0x00, token: 0x35, options: MapSet.new([])},
    %{name: "Filter", page: 0x00, token: 0x36, options: MapSet.new([])},
    %{name: "Record", page: 0x00, token: 0x37, options: MapSet.new([])},
    %{name: "FilterType", page: 0x00, token: 0x38, options: MapSet.new([])},
    %{name: "SourceParent", page: 0x00, token: 0x39, options: MapSet.new([])},
    %{name: "TargetParent", page: 0x00, token: 0x3A, options: MapSet.new([])},
    %{name: "Move", page: 0x00, token: 0x3B, options: MapSet.new([])},
    %{name: "Correlator", page: 0x00, token: 0x3C, options: MapSet.new([])},
    %{name: "Anchor", page: 0x01, token: 0x05, options: MapSet.new([])},
    %{name: "EMI", page: 0x01, token: 0x06, options: MapSet.new([])},
    %{name: "Format", page: 0x01, token: 0x07, options: MapSet.new([])},
    %{name: "FreeID", page: 0x01, token: 0x08, options: MapSet.new([])},
    %{name: "FreeMem", page: 0x01, token: 0x09, options: MapSet.new([])},
    %{name: "Last", page: 0x01, token: 0x0A, options: MapSet.new([])},
    %{name: "Mark", page: 0x01, token: 0x0B, options: MapSet.new([])},
    %{name: "MaxMsgSize", page: 0x01, token: 0x0C, options: MapSet.new([])},
    %{name: "Mem", page: 0x01, token: 0x0D, options: MapSet.new([])},
    %{name: "MetInf", page: 0x01, token: 0x0E, options: MapSet.new([])},
    %{name: "Next", page: 0x01, token: 0x0F, options: MapSet.new([])},
    %{name: "NextNonce", page: 0x01, token: 0x10, options: MapSet.new([])},
    %{name: "SharedMem", page: 0x01, token: 0x11, options: MapSet.new([])},
    %{name: "Size", page: 0x01, token: 0x12, options: MapSet.new([])},
    %{name: "Type", page: 0x01, token: 0x13, options: MapSet.new([])},
    %{name: "Version", page: 0x01, token: 0x14, options: MapSet.new([])},
    %{name: "MaxObjSize", page: 0x01, token: 0x15, options: MapSet.new([])},
    %{name: "FieldLevel", page: 0x01, token: 0x16, options: MapSet.new([])}
  ]
  @tag_by_token Enum.reduce(@tags, %{}, fn e, acc -> Map.put_new(acc, {e.page, e.token}, e) end)
  @tag_by_name Enum.group_by(@tags, & &1.name)
  def tags, do: @tags
  def tag_by_token, do: @tag_by_token
  def tag_by_name, do: @tag_by_name

  @namespaces [
    %{uri: "SYNCML:SYNCML1.2", page: 0x00},
    %{uri: "syncml:metinf", page: 0x01}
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
