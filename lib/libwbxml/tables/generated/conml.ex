# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Conml do
  @moduledoc false
  # WBXML token tables for language `:conml` (WBXMLLanguage value 2501).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :conml
  def lang_id, do: 2501

  @public_id %{
    wbxml_public_id: 0x8F,
    xml_public_id: "-//CONML//DTD ConML//EN",
    root_element: "ConML",
    dtd: "http://www.nokia.com/"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "All", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "Application", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "Applications", page: 0x00, token: 0x07, options: MapSet.new([])},
    %{name: "Unknown_0x08", page: 0x00, token: 0x08, options: MapSet.new([])},
    %{name: "Cancel", page: 0x00, token: 0x09, options: MapSet.new([])},
    %{name: "Complete", page: 0x00, token: 0x0A, options: MapSet.new([])},
    %{name: "ConML", page: 0x00, token: 0x0B, options: MapSet.new([])},
    %{name: "Data", page: 0x00, token: 0x0C, options: MapSet.new([])},
    %{name: "Unknown_0x0d", page: 0x00, token: 0x0D, options: MapSet.new([])},
    %{name: "Unknown_0x0e", page: 0x00, token: 0x0E, options: MapSet.new([])},
    %{name: "Unknown_0x0f", page: 0x00, token: 0x0F, options: MapSet.new([])},
    %{name: "DeviceInfo", page: 0x00, token: 0x10, options: MapSet.new([])},
    %{name: "Unknown_0x11", page: 0x00, token: 0x11, options: MapSet.new([])},
    %{name: "Drives", page: 0x00, token: 0x12, options: MapSet.new([])},
    %{name: "Execute", page: 0x00, token: 0x13, options: MapSet.new([])},
    %{name: "Unknown_0x14", page: 0x00, token: 0x14, options: MapSet.new([])},
    %{name: "Unknown_0x15", page: 0x00, token: 0x15, options: MapSet.new([])},
    %{name: "Unknown_0x16", page: 0x00, token: 0x16, options: MapSet.new([])},
    %{name: "GetDataSize", page: 0x00, token: 0x17, options: MapSet.new([])},
    %{name: "GetStatus", page: 0x00, token: 0x18, options: MapSet.new([])},
    %{name: "HasFiles", page: 0x00, token: 0x19, options: MapSet.new([])},
    %{name: "ID", page: 0x00, token: 0x1A, options: MapSet.new([])},
    %{name: "IncType", page: 0x00, token: 0x1B, options: MapSet.new([])},
    %{name: "Install", page: 0x00, token: 0x1C, options: MapSet.new([])},
    %{name: "InstParams", page: 0x00, token: 0x1D, options: MapSet.new([])},
    %{name: "ListInstalledApps", page: 0x00, token: 0x1F, options: MapSet.new([])},
    %{name: "Unknown_0x20", page: 0x00, token: 0x20, options: MapSet.new([])},
    %{name: "MaxObjectSize", page: 0x00, token: 0x21, options: MapSet.new([])},
    %{name: "Modified", page: 0x00, token: 0x22, options: MapSet.new([])},
    %{name: "MoreData", page: 0x00, token: 0x23, options: MapSet.new([])},
    %{name: "Name", page: 0x00, token: 0x24, options: MapSet.new([])},
    %{name: "PackageInfo", page: 0x00, token: 0x25, options: MapSet.new([])},
    %{name: "Param", page: 0x00, token: 0x26, options: MapSet.new([])},
    %{name: "PartialType", page: 0x00, token: 0x27, options: MapSet.new([])},
    %{name: "Progress", page: 0x00, token: 0x28, options: MapSet.new([])},
    %{name: "Reboot", page: 0x00, token: 0x29, options: MapSet.new([])},
    %{name: "Unknown_0x2a", page: 0x00, token: 0x2A, options: MapSet.new([])},
    %{name: "Unknown_0x2b", page: 0x00, token: 0x2B, options: MapSet.new([])},
    %{name: "Results", page: 0x00, token: 0x2C, options: MapSet.new([])},
    %{name: "Unknown_0x2d", page: 0x00, token: 0x2D, options: MapSet.new([])},
    %{name: "Unknown_0x2e", page: 0x00, token: 0x2E, options: MapSet.new([])},
    %{name: "Unknown_0x2f", page: 0x00, token: 0x2F, options: MapSet.new([])},
    %{name: "Unknown_0x30", page: 0x00, token: 0x30, options: MapSet.new([])},
    %{name: "Status", page: 0x00, token: 0x31, options: MapSet.new([])},
    %{name: "Unknown_0x32", page: 0x00, token: 0x32, options: MapSet.new([])},
    %{name: "Unknown_0x33", page: 0x00, token: 0x33, options: MapSet.new([])},
    %{name: "Unknown_0x34", page: 0x00, token: 0x34, options: MapSet.new([])},
    %{name: "Task", page: 0x00, token: 0x35, options: MapSet.new([])},
    %{name: "Unknown_0x36", page: 0x00, token: 0x36, options: MapSet.new([])},
    %{name: "Type", page: 0x00, token: 0x37, options: MapSet.new([])},
    %{name: "UID", page: 0x00, token: 0x38, options: MapSet.new([])},
    %{name: "UnInstall", page: 0x00, token: 0x39, options: MapSet.new([])},
    %{name: "Unknown_0x3a", page: 0x00, token: 0x3A, options: MapSet.new([])},
    %{name: "Unknown_0x3b", page: 0x00, token: 0x3B, options: MapSet.new([])},
    %{name: "Value", page: 0x00, token: 0x3C, options: MapSet.new([])},
    %{name: "Version", page: 0x00, token: 0x3D, options: MapSet.new([])}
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
