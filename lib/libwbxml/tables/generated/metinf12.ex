# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Metinf12 do
  @moduledoc false
  # WBXML token tables for language `:metinf12` (WBXMLLanguage value 2203).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :metinf12
  def lang_id, do: 2203

  @public_id %{
    wbxml_public_id: 0x1202,
    xml_public_id: "-//SYNCML//DTD MetInf 1.2//EN",
    root_element: "MetInf",
    dtd: "http://www.openmobilealliance.org/tech/DTD/OMA-TS-SyncML_MetaInfo_DTD-V1_2.dtd"
  }
  def public_id, do: @public_id

  @tags [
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

  @namespaces []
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
