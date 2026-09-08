# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Devinf10 do
  @moduledoc false
  # WBXML token tables for language `:devinf10` (WBXMLLanguage value 2002).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :devinf10
  def lang_id, do: 2002

  @public_id %{
    wbxml_public_id: 0xFD2,
    xml_public_id: "-//SYNCML//DTD DevInf 1.0//EN",
    root_element: "DevInf",
    dtd: "http://www.syncml.org/docs/syncml_devinf_v10_20001207.dtd"
  }
  def public_id, do: @public_id

  # Shared with Libwbxml.Tables.Generated.Devinf11 in C.
  defdelegate tags(), to: Libwbxml.Tables.Generated.Devinf11
  defdelegate tag_by_token(), to: Libwbxml.Tables.Generated.Devinf11
  defdelegate tag_by_name(), to: Libwbxml.Tables.Generated.Devinf11

  # Shared with Libwbxml.Tables.Generated.Devinf11 in C.
  defdelegate namespaces(), to: Libwbxml.Tables.Generated.Devinf11
  defdelegate namespace_by_page(), to: Libwbxml.Tables.Generated.Devinf11
  defdelegate page_by_namespace(), to: Libwbxml.Tables.Generated.Devinf11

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
