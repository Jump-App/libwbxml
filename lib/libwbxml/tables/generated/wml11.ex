# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Wml11 do
  @moduledoc false
  # WBXML token tables for language `:wml11` (WBXMLLanguage value 1102).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :wml11
  def lang_id, do: 1102

  @public_id %{
    wbxml_public_id: 0x04,
    xml_public_id: "-//WAPFORUM//DTD WML 1.1//EN",
    root_element: "wml",
    dtd: "http://www.wapforum.org/DTD/wml_1_1.dtd"
  }
  def public_id, do: @public_id

  # Shared with Libwbxml.Tables.Generated.Wml13 in C.
  defdelegate tags(), to: Libwbxml.Tables.Generated.Wml13
  defdelegate tag_by_token(), to: Libwbxml.Tables.Generated.Wml13
  defdelegate tag_by_name(), to: Libwbxml.Tables.Generated.Wml13

  @namespaces []
  @namespace_by_page Enum.reduce(@namespaces, %{}, fn e, acc -> Map.put_new(acc, e.page, e) end)
  @page_by_namespace Enum.reduce(@namespaces, %{}, fn e, acc -> Map.put_new(acc, e.uri, e) end)
  def namespaces, do: @namespaces
  def namespace_by_page, do: @namespace_by_page
  def page_by_namespace, do: @page_by_namespace

  # Shared with Libwbxml.Tables.Generated.Wml13 in C.
  defdelegate attrs(), to: Libwbxml.Tables.Generated.Wml13
  defdelegate attr_by_token(), to: Libwbxml.Tables.Generated.Wml13
  defdelegate attr_by_name(), to: Libwbxml.Tables.Generated.Wml13

  # Shared with Libwbxml.Tables.Generated.Wml13 in C.
  defdelegate attr_values(), to: Libwbxml.Tables.Generated.Wml13
  defdelegate attr_value_by_token(), to: Libwbxml.Tables.Generated.Wml13

  @ext_values []
  @ext_value_by_token Enum.reduce(@ext_values, %{}, fn e, acc -> Map.put_new(acc, e.token, e) end)
  def ext_values, do: @ext_values
  def ext_value_by_token, do: @ext_value_by_token
end
