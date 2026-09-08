# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Wta10 do
  @moduledoc false
  # WBXML token tables for language `:wta10` (WBXMLLanguage value 1201).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :wta10
  def lang_id, do: 1201

  @public_id %{
    wbxml_public_id: 0x03,
    xml_public_id: "-//WAPFORUM//DTD WTA 1.0//EN",
    root_element: "wtai",
    dtd: "wtai.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "EVENT", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "EVENTTABLE", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "TYPE", page: 0x00, token: 0x07, options: MapSet.new([])},
    %{name: "URL", page: 0x00, token: 0x08, options: MapSet.new([])},
    %{name: "WTAI", page: 0x00, token: 0x09, options: MapSet.new([])}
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
    %{name: "NAME", value_prefix: nil, page: 0x00, token: 0x05},
    %{name: "VALUE", value_prefix: nil, page: 0x00, token: 0x06}
  ]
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
