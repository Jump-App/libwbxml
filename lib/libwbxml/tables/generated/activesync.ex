# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Activesync do
  @moduledoc false
  # WBXML token tables for language `:activesync` (WBXMLLanguage value 2402).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :activesync
  def lang_id, do: 2402

  @public_id %{
    wbxml_public_id: nil,
    xml_public_id: "-//MICROSOFT//DTD ActiveSync//EN",
    root_element: "ActiveSync",
    dtd: "http://www.microsoft.com/"
  }
  def public_id, do: @public_id

  # Shared with Libwbxml.Tables.Generated.Airsync in C.
  defdelegate tags(), to: Libwbxml.Tables.Generated.Airsync
  defdelegate tag_by_token(), to: Libwbxml.Tables.Generated.Airsync
  defdelegate tag_by_name(), to: Libwbxml.Tables.Generated.Airsync

  @namespaces [
    %{uri: "AirSync:", page: 0x00},
    %{uri: "Contacts:", page: 0x01},
    %{uri: "Email:", page: 0x02},
    %{uri: "AirNotify:", page: 0x03},
    %{uri: "Calendar:", page: 0x04},
    %{uri: "Move:", page: 0x05},
    %{uri: "GetItemEstimate:", page: 0x06},
    %{uri: "FolderHierarchy:", page: 0x07},
    %{uri: "MeetingResponse:", page: 0x08},
    %{uri: "Tasks:", page: 0x09},
    %{uri: "ResolveRecipients:", page: 0x0A},
    %{uri: "ValidateCert:", page: 0x0B},
    %{uri: "Contacts2:", page: 0x0C},
    %{uri: "Ping:", page: 0x0D},
    %{uri: "Provision:", page: 0x0E},
    %{uri: "Search:", page: 0x0F},
    %{uri: "Gal:", page: 0x10},
    %{uri: "AirSyncBase:", page: 0x11},
    %{uri: "Settings:", page: 0x12},
    %{uri: "DocumentLibrary:", page: 0x13},
    %{uri: "ItemOperations:", page: 0x14},
    %{uri: "ComposeMail:", page: 0x15},
    %{uri: "Email2:", page: 0x16},
    %{uri: "Notes:", page: 0x17},
    %{uri: "RightsManagement:", page: 0x18},
    %{uri: "Find:", page: 0x19}
  ]
  @namespace_by_page Enum.reduce(@namespaces, %{}, fn e, acc -> Map.put_new(acc, e.page, e) end)
  @page_by_namespace Enum.reduce(@namespaces, %{}, fn e, acc -> Map.put_new(acc, e.uri, e) end)
  def namespaces, do: @namespaces
  def namespace_by_page, do: @namespace_by_page
  def page_by_namespace, do: @page_by_namespace

  # Shared with Libwbxml.Tables.Generated.Airsync in C.
  defdelegate attrs(), to: Libwbxml.Tables.Generated.Airsync
  defdelegate attr_by_token(), to: Libwbxml.Tables.Generated.Airsync
  defdelegate attr_by_name(), to: Libwbxml.Tables.Generated.Airsync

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
