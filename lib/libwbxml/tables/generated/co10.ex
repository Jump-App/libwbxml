# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Co10 do
  @moduledoc false
  # WBXML token tables for language `:co10` (WBXMLLanguage value 1501).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :co10
  def lang_id, do: 1501

  @public_id %{
    wbxml_public_id: 0x07,
    xml_public_id: "-//WAPFORUM//DTD CO 1.0//EN",
    root_element: "co",
    dtd: "http://www.wapforum.org/DTD/co_1.0.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "co", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "invalidate-object", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "invalidate-service", page: 0x00, token: 0x07, options: MapSet.new([])}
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
    %{name: "uri", value_prefix: nil, page: 0x00, token: 0x05},
    %{name: "uri", value_prefix: "http://www.", page: 0x00, token: 0x07},
    %{name: "uri", value_prefix: "http://", page: 0x00, token: 0x06},
    %{name: "uri", value_prefix: "https://www.", page: 0x00, token: 0x09},
    %{name: "uri", value_prefix: "https://", page: 0x00, token: 0x08}
  ]
  @attr_by_token Enum.reduce(@attrs, %{}, fn e, acc -> Map.put_new(acc, {e.page, e.token}, e) end)
  @attr_by_name Enum.group_by(@attrs, & &1.name)
  def attrs, do: @attrs
  def attr_by_token, do: @attr_by_token
  def attr_by_name, do: @attr_by_name

  @attr_values [
    %{value: ".com/", page: 0x00, token: 0x85},
    %{value: ".edu/", page: 0x00, token: 0x86},
    %{value: ".net/", page: 0x00, token: 0x87},
    %{value: ".org/", page: 0x00, token: 0x88}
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
