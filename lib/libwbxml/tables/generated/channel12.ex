# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Channel12 do
  @moduledoc false
  # WBXML token tables for language `:channel12` (WBXMLLanguage value 1204).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :channel12
  def lang_id, do: 1204

  @public_id %{
    wbxml_public_id: nil,
    xml_public_id: "-//WAPFORUM//DTD CHANNEL 1.2//EN",
    root_element: "channel",
    dtd: "http://www.wapforum.org/DTD/channel12.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "channel", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "title", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "abstract", page: 0x00, token: 0x07, options: MapSet.new([])},
    %{name: "resource", page: 0x00, token: 0x08, options: MapSet.new([])}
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
    %{name: "maxspace", value_prefix: nil, page: 0x00, token: 0x05},
    %{name: "base", value_prefix: nil, page: 0x00, token: 0x06},
    %{name: "href", value_prefix: nil, page: 0x00, token: 0x07},
    %{name: "href", value_prefix: "http://", page: 0x00, token: 0x08},
    %{name: "href", value_prefix: "https://", page: 0x00, token: 0x09},
    %{name: "lastmod", value_prefix: nil, page: 0x00, token: 0x0A},
    %{name: "etag", value_prefix: nil, page: 0x00, token: 0x0B},
    %{name: "md5", value_prefix: nil, page: 0x00, token: 0x0C},
    %{name: "success", value_prefix: nil, page: 0x00, token: 0x0D},
    %{name: "success", value_prefix: "http://", page: 0x00, token: 0x0E},
    %{name: "success", value_prefix: "https://", page: 0x00, token: 0x0F},
    %{name: "failure", value_prefix: nil, page: 0x00, token: 0x10},
    %{name: "failure", value_prefix: "http://", page: 0x00, token: 0x11},
    %{name: "failure", value_prefix: "https://", page: 0x00, token: 0x12},
    %{name: "eventid", value_prefix: nil, page: 0x00, token: 0x13},
    %{name: "eventid", value_prefix: "wtaev-", page: 0x00, token: 0x14},
    %{name: "channelid", value_prefix: nil, page: 0x00, token: 0x15},
    %{name: "useraccessible", value_prefix: nil, page: 0x00, token: 0x16}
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
