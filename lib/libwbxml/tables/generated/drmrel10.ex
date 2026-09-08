# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Drmrel10 do
  @moduledoc false
  # WBXML token tables for language `:drmrel10` (WBXMLLanguage value 1801).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :drmrel10
  def lang_id, do: 1801

  @public_id %{
    wbxml_public_id: 0x0E,
    xml_public_id: "-//OMA//DTD DRMREL 1.0//EN",
    root_element: "o-ex:rights",
    dtd: "http://www.openmobilealliance.org/DTD/drmrel10.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "o-ex:rights", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "o-ex:context", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "o-dd:version", page: 0x00, token: 0x07, options: MapSet.new([])},
    %{name: "o-dd:uid", page: 0x00, token: 0x08, options: MapSet.new([])},
    %{name: "o-ex:agreement", page: 0x00, token: 0x09, options: MapSet.new([])},
    %{name: "o-ex:asset", page: 0x00, token: 0x0A, options: MapSet.new([])},
    %{name: "ds:KeyInfo", page: 0x00, token: 0x0B, options: MapSet.new([])},
    %{name: "ds:KeyValue", page: 0x00, token: 0x0C, options: MapSet.new([])},
    %{name: "o-ex:permission", page: 0x00, token: 0x0D, options: MapSet.new([])},
    %{name: "o-dd:play", page: 0x00, token: 0x0E, options: MapSet.new([])},
    %{name: "o-dd:display", page: 0x00, token: 0x0F, options: MapSet.new([])},
    %{name: "o-dd:execute", page: 0x00, token: 0x10, options: MapSet.new([])},
    %{name: "o-dd:print", page: 0x00, token: 0x11, options: MapSet.new([])},
    %{name: "o-ex:constraint", page: 0x00, token: 0x12, options: MapSet.new([])},
    %{name: "o-dd:count", page: 0x00, token: 0x13, options: MapSet.new([])},
    %{name: "o-dd:datetime", page: 0x00, token: 0x14, options: MapSet.new([])},
    %{name: "o-dd:start", page: 0x00, token: 0x15, options: MapSet.new([])},
    %{name: "o-dd:end", page: 0x00, token: 0x16, options: MapSet.new([])},
    %{name: "o-dd:interval", page: 0x00, token: 0x17, options: MapSet.new([])}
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

  @attrs [
    %{name: "xmlns:o-ex", value_prefix: nil, page: 0x00, token: 0x05},
    %{name: "xmlns:o-dd", value_prefix: nil, page: 0x00, token: 0x06},
    %{name: "xmlns:ds", value_prefix: nil, page: 0x00, token: 0x07}
  ]
  @attr_by_token Enum.reduce(@attrs, %{}, fn e, acc -> Map.put_new(acc, {e.page, e.token}, e) end)
  @attr_by_name Enum.group_by(@attrs, & &1.name)
  def attrs, do: @attrs
  def attr_by_token, do: @attr_by_token
  def attr_by_name, do: @attr_by_name

  @attr_values [
    %{value: "http://odrl.net/1.1/ODRL-EX", page: 0x00, token: 0x85},
    %{value: "http://odrl.net/1.1/ODRL-DD", page: 0x00, token: 0x86},
    %{value: "http://www.w3.org/2000/09/xmldsig#/", page: 0x00, token: 0x87}
  ]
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
