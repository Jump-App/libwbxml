# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.WvCsp12 do
  @moduledoc false
  # WBXML token tables for language `:wv_csp12` (WBXMLLanguage value 2302).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :wv_csp12
  def lang_id, do: 2302

  @public_id %{
    wbxml_public_id: nil,
    xml_public_id: "-//OMA//DTD WV-CSP 1.2//EN",
    root_element: "WV-CSP-Message",
    dtd: "http://www.openmobilealliance.org/DTD/WV-CSP.DTD"
  }
  def public_id, do: @public_id

  # Shared with Libwbxml.Tables.Generated.WvCsp11 in C.
  defdelegate tags(), to: Libwbxml.Tables.Generated.WvCsp11
  defdelegate tag_by_token(), to: Libwbxml.Tables.Generated.WvCsp11
  defdelegate tag_by_name(), to: Libwbxml.Tables.Generated.WvCsp11

  @namespaces []
  @namespace_by_page Enum.reduce(@namespaces, %{}, fn e, acc -> Map.put_new(acc, e.page, e) end)
  @page_by_namespace Enum.reduce(@namespaces, %{}, fn e, acc -> Map.put_new(acc, e.uri, e) end)
  def namespaces, do: @namespaces
  def namespace_by_page, do: @namespace_by_page
  def page_by_namespace, do: @page_by_namespace

  # Shared with Libwbxml.Tables.Generated.WvCsp11 in C.
  defdelegate attrs(), to: Libwbxml.Tables.Generated.WvCsp11
  defdelegate attr_by_token(), to: Libwbxml.Tables.Generated.WvCsp11
  defdelegate attr_by_name(), to: Libwbxml.Tables.Generated.WvCsp11

  @attr_values []
  @attr_value_by_token Enum.reduce(@attr_values, %{}, fn e, acc ->
                         Map.put_new(acc, {e.page, e.token}, e)
                       end)
  def attr_values, do: @attr_values
  def attr_value_by_token, do: @attr_value_by_token

  # Shared with Libwbxml.Tables.Generated.WvCsp11 in C.
  defdelegate ext_values(), to: Libwbxml.Tables.Generated.WvCsp11
  defdelegate ext_value_by_token(), to: Libwbxml.Tables.Generated.WvCsp11
end
