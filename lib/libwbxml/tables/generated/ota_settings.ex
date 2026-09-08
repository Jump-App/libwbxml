# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.OtaSettings do
  @moduledoc false
  # WBXML token tables for language `:ota_settings` (WBXMLLanguage value 1901).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :ota_settings
  def lang_id, do: 1901

  @public_id %{
    wbxml_public_id: nil,
    xml_public_id: nil,
    root_element: "CHARACTERISTIC-LIST",
    dtd: "characteristic-list.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "CHARACTERISTIC-LIST", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "CHARACTERISTIC", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "PARM", page: 0x00, token: 0x07, options: MapSet.new([])}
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
    %{name: "TYPE", value_prefix: "ADDRESS", page: 0x00, token: 0x06},
    %{name: "TYPE", value_prefix: "URL", page: 0x00, token: 0x07},
    %{name: "TYPE", value_prefix: "NAME", page: 0x00, token: 0x08},
    %{name: "NAME", value_prefix: nil, page: 0x00, token: 0x10},
    %{name: "VALUE", value_prefix: nil, page: 0x00, token: 0x11},
    %{name: "NAME", value_prefix: "BEARER", page: 0x00, token: 0x12},
    %{name: "NAME", value_prefix: "PROXY", page: 0x00, token: 0x13},
    %{name: "NAME", value_prefix: "PORT", page: 0x00, token: 0x14},
    %{name: "NAME", value_prefix: "NAME", page: 0x00, token: 0x15},
    %{name: "NAME", value_prefix: "PROXY_TYPE", page: 0x00, token: 0x16},
    %{name: "NAME", value_prefix: "URL", page: 0x00, token: 0x17},
    %{name: "NAME", value_prefix: "PROXY_AUTHNAME", page: 0x00, token: 0x18},
    %{name: "NAME", value_prefix: "PROXY_AUTHSECRET", page: 0x00, token: 0x19},
    %{name: "NAME", value_prefix: "SMS_SMSC_ADDRESS", page: 0x00, token: 0x1A},
    %{name: "NAME", value_prefix: "USSD_SERVICE_CODE", page: 0x00, token: 0x1B},
    %{name: "NAME", value_prefix: "GPRS_ACCESSPOINTNAME", page: 0x00, token: 0x1C},
    %{name: "NAME", value_prefix: "PPP_LOGINTYPE", page: 0x00, token: 0x1D},
    %{name: "NAME", value_prefix: "PROXY_LOGINTYPE", page: 0x00, token: 0x1E},
    %{name: "NAME", value_prefix: "CSD_DIALSTRING", page: 0x00, token: 0x21},
    %{name: "NAME", value_prefix: "CSD_CALLTYPE", page: 0x00, token: 0x28},
    %{name: "NAME", value_prefix: "CSD_CALLSPEED", page: 0x00, token: 0x29},
    %{name: "NAME", value_prefix: "PPP_AUTHTYPE", page: 0x00, token: 0x22},
    %{name: "NAME", value_prefix: "PPP_AUTHNAME", page: 0x00, token: 0x23},
    %{name: "NAME", value_prefix: "PPP_AUTHSECRET", page: 0x00, token: 0x24},
    %{name: "VALUE", value_prefix: "GSM/CSD", page: 0x00, token: 0x45},
    %{name: "VALUE", value_prefix: "GSM/SMS", page: 0x00, token: 0x46},
    %{name: "VALUE", value_prefix: "GSM/USSD", page: 0x00, token: 0x47},
    %{name: "VALUE", value_prefix: "IS-136/CSD", page: 0x00, token: 0x48},
    %{name: "VALUE", value_prefix: "GPRS", page: 0x00, token: 0x49},
    %{name: "VALUE", value_prefix: "9200", page: 0x00, token: 0x60},
    %{name: "VALUE", value_prefix: "9201", page: 0x00, token: 0x61},
    %{name: "VALUE", value_prefix: "9202", page: 0x00, token: 0x62},
    %{name: "VALUE", value_prefix: "9203", page: 0x00, token: 0x63},
    %{name: "VALUE", value_prefix: "AUTOMATIC", page: 0x00, token: 0x64},
    %{name: "VALUE", value_prefix: "MANUAL", page: 0x00, token: 0x65},
    %{name: "VALUE", value_prefix: "AUTO", page: 0x00, token: 0x6A},
    %{name: "VALUE", value_prefix: "9600", page: 0x00, token: 0x6B},
    %{name: "VALUE", value_prefix: "14400", page: 0x00, token: 0x6C},
    %{name: "VALUE", value_prefix: "19200", page: 0x00, token: 0x6D},
    %{name: "VALUE", value_prefix: "28800", page: 0x00, token: 0x6E},
    %{name: "VALUE", value_prefix: "38400", page: 0x00, token: 0x6F},
    %{name: "VALUE", value_prefix: "PAP", page: 0x00, token: 0x70},
    %{name: "VALUE", value_prefix: "CHAP", page: 0x00, token: 0x71},
    %{name: "VALUE", value_prefix: "ANALOGUE", page: 0x00, token: 0x72},
    %{name: "VALUE", value_prefix: "ISDN", page: 0x00, token: 0x73},
    %{name: "VALUE", value_prefix: "43200", page: 0x00, token: 0x74},
    %{name: "VALUE", value_prefix: "57600", page: 0x00, token: 0x75},
    %{name: "VALUE", value_prefix: "MSISDN_NO", page: 0x00, token: 0x76},
    %{name: "VALUE", value_prefix: "IPV4", page: 0x00, token: 0x77},
    %{name: "VALUE", value_prefix: "MS_CHAP", page: 0x00, token: 0x78},
    %{name: "TYPE", value_prefix: "MMSURL", page: 0x00, token: 0x7C},
    %{name: "TYPE", value_prefix: "ID", page: 0x00, token: 0x7D},
    %{name: "NAME", value_prefix: "ISP_NAME", page: 0x00, token: 0x7E},
    %{name: "TYPE", value_prefix: "BOOKMARK", page: 0x00, token: 0x7F}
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
