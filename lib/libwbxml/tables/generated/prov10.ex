# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Prov10 do
  @moduledoc false
  # WBXML token tables for language `:prov10` (WBXMLLanguage value 1601).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :prov10
  def lang_id, do: 1601

  @public_id %{
    wbxml_public_id: 0x0B,
    xml_public_id: "-//WAPFORUM//DTD PROV 1.0//EN",
    root_element: "wap-provisioningdoc",
    dtd: "http://www.wapforum.org/DTD/prov.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "wap-provisioningdoc", page: 0x00, token: 0x05, options: MapSet.new([])},
    %{name: "characteristic", page: 0x00, token: 0x06, options: MapSet.new([])},
    %{name: "parm", page: 0x00, token: 0x07, options: MapSet.new([])},
    %{name: "characteristic", page: 0x01, token: 0x06, options: MapSet.new([])},
    %{name: "parm", page: 0x01, token: 0x07, options: MapSet.new([])}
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
    %{name: "version", value_prefix: nil, page: 0x00, token: 0x45},
    %{name: "version", value_prefix: "1.0", page: 0x00, token: 0x46},
    %{name: "type", value_prefix: nil, page: 0x00, token: 0x50},
    %{name: "type", value_prefix: "PXLOGICAL", page: 0x00, token: 0x51},
    %{name: "type", value_prefix: "PXPHYSICAL", page: 0x00, token: 0x52},
    %{name: "type", value_prefix: "PORT", page: 0x00, token: 0x53},
    %{name: "type", value_prefix: "VALIDITY", page: 0x00, token: 0x54},
    %{name: "type", value_prefix: "NAPDEF", page: 0x00, token: 0x55},
    %{name: "type", value_prefix: "BOOTSTRAP", page: 0x00, token: 0x56},
    %{name: "type", value_prefix: "VENDORCONFIG", page: 0x00, token: 0x57},
    %{name: "type", value_prefix: "CLIENTIDENTITY", page: 0x00, token: 0x58},
    %{name: "type", value_prefix: "PXAUTHINFO", page: 0x00, token: 0x59},
    %{name: "type", value_prefix: "NAPAUTHINFO", page: 0x00, token: 0x5A},
    %{name: "type", value_prefix: "ACCESS", page: 0x00, token: 0x5B},
    %{name: "type", value_prefix: nil, page: 0x01, token: 0x50},
    %{name: "type", value_prefix: "PORT", page: 0x01, token: 0x53},
    %{name: "type", value_prefix: "CLIENTIDENTITY", page: 0x01, token: 0x58},
    %{name: "type", value_prefix: "APPLICATION", page: 0x01, token: 0x55},
    %{name: "type", value_prefix: "APPADDR", page: 0x01, token: 0x56},
    %{name: "type", value_prefix: "APPAUTH", page: 0x01, token: 0x57},
    %{name: "type", value_prefix: "RESOURCE", page: 0x01, token: 0x59},
    %{name: "name", value_prefix: nil, page: 0x00, token: 0x05},
    %{name: "value", value_prefix: nil, page: 0x00, token: 0x06},
    %{name: "name", value_prefix: "NAME", page: 0x00, token: 0x07},
    %{name: "name", value_prefix: "NAP-ADDRESS", page: 0x00, token: 0x08},
    %{name: "name", value_prefix: "NAP-ADDRTYPE", page: 0x00, token: 0x09},
    %{name: "name", value_prefix: "CALLTYPE", page: 0x00, token: 0x0A},
    %{name: "name", value_prefix: "VALIDUNTIL", page: 0x00, token: 0x0B},
    %{name: "name", value_prefix: "AUTHTYPE", page: 0x00, token: 0x0C},
    %{name: "name", value_prefix: "AUTHNAME", page: 0x00, token: 0x0D},
    %{name: "name", value_prefix: "AUTHSECRET", page: 0x00, token: 0x0E},
    %{name: "name", value_prefix: "LINGER", page: 0x00, token: 0x0F},
    %{name: "name", value_prefix: "BEARER", page: 0x00, token: 0x10},
    %{name: "name", value_prefix: "NAPID", page: 0x00, token: 0x11},
    %{name: "name", value_prefix: "COUNTRY", page: 0x00, token: 0x12},
    %{name: "name", value_prefix: "NETWORK", page: 0x00, token: 0x13},
    %{name: "name", value_prefix: "INTERNET", page: 0x00, token: 0x14},
    %{name: "name", value_prefix: "PROXY-ID", page: 0x00, token: 0x15},
    %{name: "name", value_prefix: "PROXY-PROVIDER-ID", page: 0x00, token: 0x16},
    %{name: "name", value_prefix: "DOMAIN", page: 0x00, token: 0x17},
    %{name: "name", value_prefix: "PROVURL", page: 0x00, token: 0x18},
    %{name: "name", value_prefix: "PXAUTH-TYPE", page: 0x00, token: 0x19},
    %{name: "name", value_prefix: "PXAUTH-ID", page: 0x00, token: 0x1A},
    %{name: "name", value_prefix: "PXAUTH-PW", page: 0x00, token: 0x1B},
    %{name: "name", value_prefix: "STARTPAGE", page: 0x00, token: 0x1C},
    %{name: "name", value_prefix: "BASAUTH-ID", page: 0x00, token: 0x1D},
    %{name: "name", value_prefix: "BASAUTH-PW", page: 0x00, token: 0x1E},
    %{name: "name", value_prefix: "PUSHENABLED", page: 0x00, token: 0x1F},
    %{name: "name", value_prefix: "PXADDR", page: 0x00, token: 0x20},
    %{name: "name", value_prefix: "PXADDRTYPE", page: 0x00, token: 0x21},
    %{name: "name", value_prefix: "TO-NAPID", page: 0x00, token: 0x22},
    %{name: "name", value_prefix: "PORTNBR", page: 0x00, token: 0x23},
    %{name: "name", value_prefix: "SERVICE", page: 0x00, token: 0x24},
    %{name: "name", value_prefix: "LINKSPEED", page: 0x00, token: 0x25},
    %{name: "name", value_prefix: "DNLINKSPEED", page: 0x00, token: 0x26},
    %{name: "name", value_prefix: "LOCAL-ADDR", page: 0x00, token: 0x27},
    %{name: "name", value_prefix: "LOCAL-ADDRTYPE", page: 0x00, token: 0x28},
    %{name: "name", value_prefix: "CONTEXT-ALLOW", page: 0x00, token: 0x29},
    %{name: "name", value_prefix: "TRUST", page: 0x00, token: 0x2A},
    %{name: "name", value_prefix: "MASTER", page: 0x00, token: 0x2B},
    %{name: "name", value_prefix: "SID", page: 0x00, token: 0x2C},
    %{name: "name", value_prefix: "SOC", page: 0x00, token: 0x2D},
    %{name: "name", value_prefix: "WSP-VERSION", page: 0x00, token: 0x2E},
    %{name: "name", value_prefix: "PHYSICAL-PROXY-ID", page: 0x00, token: 0x2F},
    %{name: "name", value_prefix: "CLIENT-ID", page: 0x00, token: 0x30},
    %{name: "name", value_prefix: "DELIVERY-ERR-SDU", page: 0x00, token: 0x31},
    %{name: "name", value_prefix: "DELIVERY-ORDER", page: 0x00, token: 0x32},
    %{name: "name", value_prefix: "TRAFFIC-CLASS", page: 0x00, token: 0x33},
    %{name: "name", value_prefix: "MAX-SDU-SIZE", page: 0x00, token: 0x34},
    %{name: "name", value_prefix: "MAX-BITRATE-UPLINK", page: 0x00, token: 0x35},
    %{name: "name", value_prefix: "MAX-BITRATE-DNLINK", page: 0x00, token: 0x36},
    %{name: "name", value_prefix: "RESIDUAL-BER", page: 0x00, token: 0x37},
    %{name: "name", value_prefix: "SDU-ERROR-RATIO", page: 0x00, token: 0x38},
    %{name: "name", value_prefix: "TRAFFIC-HANDL-PRIO", page: 0x00, token: 0x39},
    %{name: "name", value_prefix: "TRANSFER-DELAY", page: 0x00, token: 0x3A},
    %{name: "name", value_prefix: "GUARANTEED-BITRATE-UPLINK", page: 0x00, token: 0x3B},
    %{name: "name", value_prefix: "GUARANTEED-BITRATE-DNLINK", page: 0x00, token: 0x3C},
    %{name: "name", value_prefix: "PXADDR-FQDN", page: 0x00, token: 0x3D},
    %{name: "name", value_prefix: "PROXY-PW", page: 0x00, token: 0x3E},
    %{name: "name", value_prefix: "PPGAUTH-TYPE", page: 0x00, token: 0x3F},
    %{name: "name", value_prefix: "PULLENABLED", page: 0x00, token: 0x47},
    %{name: "name", value_prefix: "DNS-ADDR", page: 0x00, token: 0x48},
    %{name: "name", value_prefix: "MAX-NUM-RETRY", page: 0x00, token: 0x49},
    %{name: "name", value_prefix: "FIRST-RETRY-TIMEOUT", page: 0x00, token: 0x4A},
    %{name: "name", value_prefix: "REREG-THRESHOLD", page: 0x00, token: 0x4B},
    %{name: "name", value_prefix: "T-BIT", page: 0x00, token: 0x4C},
    %{name: "name", value_prefix: "AUTH-ENTITY", page: 0x00, token: 0x4E},
    %{name: "name", value_prefix: "SPI", page: 0x00, token: 0x4F},
    %{name: "name", value_prefix: nil, page: 0x01, token: 0x05},
    %{name: "value", value_prefix: nil, page: 0x01, token: 0x06},
    %{name: "name", value_prefix: "NAME", page: 0x01, token: 0x07},
    %{name: "name", value_prefix: "INTERNET", page: 0x01, token: 0x14},
    %{name: "name", value_prefix: "STARTPAGE", page: 0x01, token: 0x1C},
    %{name: "name", value_prefix: "TO-NAPID", page: 0x01, token: 0x22},
    %{name: "name", value_prefix: "PORTNBR", page: 0x01, token: 0x23},
    %{name: "name", value_prefix: "SERVICE", page: 0x01, token: 0x24},
    %{name: "name", value_prefix: "AACCEPT", page: 0x01, token: 0x2E},
    %{name: "name", value_prefix: "AAUTHDATA", page: 0x01, token: 0x2F},
    %{name: "name", value_prefix: "AAUTHLEVEL", page: 0x01, token: 0x30},
    %{name: "name", value_prefix: "AAUTHNAME", page: 0x01, token: 0x31},
    %{name: "name", value_prefix: "AAUTHSECRET", page: 0x01, token: 0x32},
    %{name: "name", value_prefix: "AAUTHTYPE", page: 0x01, token: 0x33},
    %{name: "name", value_prefix: "ADDR", page: 0x01, token: 0x34},
    %{name: "name", value_prefix: "ADDRTYPE", page: 0x01, token: 0x35},
    %{name: "name", value_prefix: "APPID", page: 0x01, token: 0x36},
    %{name: "name", value_prefix: "APROTOCOL", page: 0x01, token: 0x37},
    %{name: "name", value_prefix: "PROVIDER-ID", page: 0x01, token: 0x38},
    %{name: "name", value_prefix: "TO-PROXY", page: 0x01, token: 0x39},
    %{name: "name", value_prefix: "URI", page: 0x01, token: 0x3A},
    %{name: "name", value_prefix: "RULE", page: 0x01, token: 0x3B}
  ]
  @attr_by_token Enum.reduce(@attrs, %{}, fn e, acc -> Map.put_new(acc, {e.page, e.token}, e) end)
  @attr_by_name Enum.group_by(@attrs, & &1.name)
  def attrs, do: @attrs
  def attr_by_token, do: @attr_by_token
  def attr_by_name, do: @attr_by_name

  @attr_values [
    %{value: "IPV4", page: 0x00, token: 0x85},
    %{value: "IPV6", page: 0x00, token: 0x86},
    %{value: "E164", page: 0x00, token: 0x87},
    %{value: "ALPHA", page: 0x00, token: 0x88},
    %{value: "APN", page: 0x00, token: 0x89},
    %{value: "SCODE", page: 0x00, token: 0x8A},
    %{value: "TETRA-ITSI", page: 0x00, token: 0x8B},
    %{value: "MAN", page: 0x00, token: 0x8C},
    %{value: "IPV6", page: 0x01, token: 0x86},
    %{value: "E164", page: 0x01, token: 0x87},
    %{value: "ALPHA", page: 0x01, token: 0x88},
    %{value: "APPSRV", page: 0x01, token: 0x8D},
    %{value: "OBEX", page: 0x01, token: 0x8E},
    %{value: "ANALOG-MODEM", page: 0x00, token: 0x90},
    %{value: "V.120", page: 0x00, token: 0x91},
    %{value: "V.110", page: 0x00, token: 0x92},
    %{value: "X.31", page: 0x00, token: 0x93},
    %{value: "BIT-TRANSPARENT", page: 0x00, token: 0x94},
    %{value: "DIRECT-ASYNCHRONOUS-DATA-SERVICE", page: 0x00, token: 0x95},
    %{value: "PAP", page: 0x00, token: 0x9A},
    %{value: "CHAP", page: 0x00, token: 0x9B},
    %{value: "HTTP-BASIC", page: 0x00, token: 0x9C},
    %{value: "HTTP-DIGEST", page: 0x00, token: 0x9D},
    %{value: "WTLS-SS", page: 0x00, token: 0x9E},
    %{value: "MD5", page: 0x00, token: 0x9F},
    %{value: "GSM-USSD", page: 0x00, token: 0xA2},
    %{value: "GSM-SMS", page: 0x00, token: 0xA3},
    %{value: "ANSI-136-GUTS", page: 0x00, token: 0xA4},
    %{value: "IS-95-CDMA-SMS", page: 0x00, token: 0xA5},
    %{value: "IS-95-CDMA-CSD", page: 0x00, token: 0xA6},
    %{value: "IS-95-CDMA-PACKET", page: 0x00, token: 0xA7},
    %{value: "ANSI-136-CSD", page: 0x00, token: 0xA8},
    %{value: "ANSI-136-GPRS", page: 0x00, token: 0xA9},
    %{value: "GSM-CSD", page: 0x00, token: 0xAA},
    %{value: "GSM-GPRS", page: 0x00, token: 0xAB},
    %{value: "AMPS-CDPD", page: 0x00, token: 0xAC},
    %{value: "PDC-CSD", page: 0x00, token: 0xAD},
    %{value: "PDC-PACKET", page: 0x00, token: 0xAE},
    %{value: "IDEN-SMS", page: 0x00, token: 0xAF},
    %{value: "IDEN-CSD", page: 0x00, token: 0xB0},
    %{value: "IDEN-PACKET", page: 0x00, token: 0xB1},
    %{value: "FLEX/REFLEX", page: 0x00, token: 0xB2},
    %{value: "PHS-SMS", page: 0x00, token: 0xB3},
    %{value: "PHS-CSD", page: 0x00, token: 0xB4},
    %{value: "TRETRA-SDS", page: 0x00, token: 0xB5},
    %{value: "TRETRA-PACKET", page: 0x00, token: 0xB6},
    %{value: "ANSI-136-GHOST", page: 0x00, token: 0xB7},
    %{value: "MOBITEX-MPAK", page: 0x00, token: 0xB8},
    %{value: "CDMA2000-1X-SIMPLE-IP", page: 0x00, token: 0xB9},
    %{value: "CDMA2000-1X-MOBILE-IP", page: 0x00, token: 0xBA},
    %{value: "AUTOBAUDING", page: 0x00, token: 0xC5},
    %{value: "CL-WSP", page: 0x00, token: 0xCA},
    %{value: "CO-WSP", page: 0x00, token: 0xCB},
    %{value: "CL-SEC-WSP", page: 0x00, token: 0xCC},
    %{value: "CO-SEC-WSP", page: 0x00, token: 0xCD},
    %{value: "CL-SEC-WTA", page: 0x00, token: 0xCE},
    %{value: "CO-SEC-WTA", page: 0x00, token: 0xCF},
    %{value: "OTA-HTTP-TO", page: 0x00, token: 0xD0},
    %{value: "OTA-HTTP-TLS-TO", page: 0x00, token: 0xD1},
    %{value: "OTA-HTTP-PO", page: 0x00, token: 0xD2},
    %{value: "OTA-HTTP-TLS-PO", page: 0x00, token: 0xD3},
    %{value: ",", page: 0x01, token: 0x90},
    %{value: "HTTP-", page: 0x01, token: 0x91},
    %{value: "BASIC", page: 0x01, token: 0x92},
    %{value: "DIGEST", page: 0x01, token: 0x93},
    %{value: "AAA", page: 0x00, token: 0xE0},
    %{value: "HA", page: 0x00, token: 0xE1}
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
