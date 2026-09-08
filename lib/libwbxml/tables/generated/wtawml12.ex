# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Wtawml12 do
  @moduledoc false
  # WBXML token tables for language `:wtawml12` (WBXMLLanguage value 1202).
  # Lists are in C table order; *_by_token maps keep the first entry per key,
  # matching the linear scans in wbxml_parser.c.

  def lang, do: :wtawml12
  def lang_id, do: 1202

  @public_id %{
    wbxml_public_id: 0x0C,
    xml_public_id: "-//WAPFORUM//DTD WTA-WML 1.2//EN",
    root_element: "wta-wml",
    dtd: "http://www.wapforum.org/DTD/wta-wml12.dtd"
  }
  def public_id, do: @public_id

  @tags [
    %{name: "a", page: 0x00, token: 0x1C, options: MapSet.new([])},
    %{name: "anchor", page: 0x00, token: 0x22, options: MapSet.new([])},
    %{name: "access", page: 0x00, token: 0x23, options: MapSet.new([])},
    %{name: "b", page: 0x00, token: 0x24, options: MapSet.new([])},
    %{name: "big", page: 0x00, token: 0x25, options: MapSet.new([])},
    %{name: "br", page: 0x00, token: 0x26, options: MapSet.new([])},
    %{name: "card", page: 0x00, token: 0x27, options: MapSet.new([])},
    %{name: "do", page: 0x00, token: 0x28, options: MapSet.new([])},
    %{name: "em", page: 0x00, token: 0x29, options: MapSet.new([])},
    %{name: "fieldset", page: 0x00, token: 0x2A, options: MapSet.new([])},
    %{name: "go", page: 0x00, token: 0x2B, options: MapSet.new([])},
    %{name: "head", page: 0x00, token: 0x2C, options: MapSet.new([])},
    %{name: "i", page: 0x00, token: 0x2D, options: MapSet.new([])},
    %{name: "img", page: 0x00, token: 0x2E, options: MapSet.new([])},
    %{name: "input", page: 0x00, token: 0x2F, options: MapSet.new([])},
    %{name: "meta", page: 0x00, token: 0x30, options: MapSet.new([])},
    %{name: "noop", page: 0x00, token: 0x31, options: MapSet.new([])},
    %{name: "p", page: 0x00, token: 0x20, options: MapSet.new([])},
    %{name: "postfield", page: 0x00, token: 0x21, options: MapSet.new([])},
    %{name: "pre", page: 0x00, token: 0x1B, options: MapSet.new([])},
    %{name: "prev", page: 0x00, token: 0x32, options: MapSet.new([])},
    %{name: "onevent", page: 0x00, token: 0x33, options: MapSet.new([])},
    %{name: "optgroup", page: 0x00, token: 0x34, options: MapSet.new([])},
    %{name: "option", page: 0x00, token: 0x35, options: MapSet.new([])},
    %{name: "refresh", page: 0x00, token: 0x36, options: MapSet.new([])},
    %{name: "select", page: 0x00, token: 0x37, options: MapSet.new([])},
    %{name: "setvar", page: 0x00, token: 0x3E, options: MapSet.new([])},
    %{name: "small", page: 0x00, token: 0x38, options: MapSet.new([])},
    %{name: "strong", page: 0x00, token: 0x39, options: MapSet.new([])},
    %{name: "table", page: 0x00, token: 0x1F, options: MapSet.new([])},
    %{name: "td", page: 0x00, token: 0x1D, options: MapSet.new([])},
    %{name: "template", page: 0x00, token: 0x3B, options: MapSet.new([])},
    %{name: "timer", page: 0x00, token: 0x3C, options: MapSet.new([])},
    %{name: "tr", page: 0x00, token: 0x1E, options: MapSet.new([])},
    %{name: "u", page: 0x00, token: 0x3D, options: MapSet.new([])},
    %{name: "wml", page: 0x00, token: 0x3F, options: MapSet.new([])},
    %{name: "wta-wml", page: 0x01, token: 0x3F, options: MapSet.new([])}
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
    %{name: "accept-charset", value_prefix: nil, page: 0x00, token: 0x05},
    %{name: "accesskey", value_prefix: nil, page: 0x00, token: 0x5E},
    %{name: "align", value_prefix: nil, page: 0x00, token: 0x52},
    %{name: "align", value_prefix: "bottom", page: 0x00, token: 0x06},
    %{name: "align", value_prefix: "center", page: 0x00, token: 0x07},
    %{name: "align", value_prefix: "left", page: 0x00, token: 0x08},
    %{name: "align", value_prefix: "middle", page: 0x00, token: 0x09},
    %{name: "align", value_prefix: "right", page: 0x00, token: 0x0A},
    %{name: "align", value_prefix: "top", page: 0x00, token: 0x0B},
    %{name: "alt", value_prefix: nil, page: 0x00, token: 0x0C},
    %{name: "class", value_prefix: nil, page: 0x00, token: 0x54},
    %{name: "columns", value_prefix: nil, page: 0x00, token: 0x53},
    %{name: "content", value_prefix: nil, page: 0x00, token: 0x0D},
    %{
      name: "content",
      value_prefix: "application/vnd.wap.wmlc;charset=",
      page: 0x00,
      token: 0x5C
    },
    %{name: "domain", value_prefix: nil, page: 0x00, token: 0x0F},
    %{name: "emptyok", value_prefix: "false", page: 0x00, token: 0x10},
    %{name: "emptyok", value_prefix: "true", page: 0x00, token: 0x11},
    %{name: "enctype", value_prefix: nil, page: 0x00, token: 0x5F},
    %{
      name: "enctype",
      value_prefix: "application/x-www-form-urlencoded",
      page: 0x00,
      token: 0x60
    },
    %{name: "enctype", value_prefix: "multipart/form-data", page: 0x00, token: 0x61},
    %{name: "format", value_prefix: nil, page: 0x00, token: 0x12},
    %{name: "forua", value_prefix: "false", page: 0x00, token: 0x56},
    %{name: "forua", value_prefix: "true", page: 0x00, token: 0x57},
    %{name: "height", value_prefix: nil, page: 0x00, token: 0x13},
    %{name: "href", value_prefix: nil, page: 0x00, token: 0x4A},
    %{name: "href", value_prefix: "http://", page: 0x00, token: 0x4B},
    %{name: "href", value_prefix: "https://", page: 0x00, token: 0x4C},
    %{name: "hspace", value_prefix: nil, page: 0x00, token: 0x14},
    %{name: "http-equiv", value_prefix: nil, page: 0x00, token: 0x5A},
    %{name: "http-equiv", value_prefix: "Content-Type", page: 0x00, token: 0x5B},
    %{name: "http-equiv", value_prefix: "Expires", page: 0x00, token: 0x5D},
    %{name: "id", value_prefix: nil, page: 0x00, token: 0x55},
    %{name: "ivalue", value_prefix: nil, page: 0x00, token: 0x15},
    %{name: "iname", value_prefix: nil, page: 0x00, token: 0x16},
    %{name: "label", value_prefix: nil, page: 0x00, token: 0x18},
    %{name: "localsrc", value_prefix: nil, page: 0x00, token: 0x19},
    %{name: "maxlength", value_prefix: nil, page: 0x00, token: 0x1A},
    %{name: "method", value_prefix: "get", page: 0x00, token: 0x1B},
    %{name: "method", value_prefix: "post", page: 0x00, token: 0x1C},
    %{name: "mode", value_prefix: "nowrap", page: 0x00, token: 0x1D},
    %{name: "mode", value_prefix: "wrap", page: 0x00, token: 0x1E},
    %{name: "multiple", value_prefix: "false", page: 0x00, token: 0x1F},
    %{name: "multiple", value_prefix: "true", page: 0x00, token: 0x20},
    %{name: "name", value_prefix: nil, page: 0x00, token: 0x21},
    %{name: "newcontext", value_prefix: "false", page: 0x00, token: 0x22},
    %{name: "newcontext", value_prefix: "true", page: 0x00, token: 0x23},
    %{name: "onenterbackward", value_prefix: nil, page: 0x00, token: 0x25},
    %{name: "onenterforward", value_prefix: nil, page: 0x00, token: 0x26},
    %{name: "onpick", value_prefix: nil, page: 0x00, token: 0x24},
    %{name: "ontimer", value_prefix: nil, page: 0x00, token: 0x27},
    %{name: "optional", value_prefix: "false", page: 0x00, token: 0x28},
    %{name: "optional", value_prefix: "true", page: 0x00, token: 0x29},
    %{name: "path", value_prefix: nil, page: 0x00, token: 0x2A},
    %{name: "scheme", value_prefix: nil, page: 0x00, token: 0x2E},
    %{name: "sendreferer", value_prefix: "false", page: 0x00, token: 0x2F},
    %{name: "sendreferer", value_prefix: "true", page: 0x00, token: 0x30},
    %{name: "size", value_prefix: nil, page: 0x00, token: 0x31},
    %{name: "src", value_prefix: nil, page: 0x00, token: 0x32},
    %{name: "src", value_prefix: "http://", page: 0x00, token: 0x58},
    %{name: "src", value_prefix: "https://", page: 0x00, token: 0x59},
    %{name: "ordered", value_prefix: "true", page: 0x00, token: 0x33},
    %{name: "ordered", value_prefix: "false", page: 0x00, token: 0x34},
    %{name: "tabindex", value_prefix: nil, page: 0x00, token: 0x35},
    %{name: "title", value_prefix: nil, page: 0x00, token: 0x36},
    %{name: "type", value_prefix: nil, page: 0x00, token: 0x37},
    %{name: "type", value_prefix: "accept", page: 0x00, token: 0x38},
    %{name: "type", value_prefix: "delete", page: 0x00, token: 0x39},
    %{name: "type", value_prefix: "help", page: 0x00, token: 0x3A},
    %{name: "type", value_prefix: "password", page: 0x00, token: 0x3B},
    %{name: "type", value_prefix: "onpick", page: 0x00, token: 0x3C},
    %{name: "type", value_prefix: "onenterbackward", page: 0x00, token: 0x3D},
    %{name: "type", value_prefix: "onenterforward", page: 0x00, token: 0x3E},
    %{name: "type", value_prefix: "ontimer", page: 0x00, token: 0x3F},
    %{name: "type", value_prefix: "options", page: 0x00, token: 0x45},
    %{name: "type", value_prefix: "prev", page: 0x00, token: 0x46},
    %{name: "type", value_prefix: "reset", page: 0x00, token: 0x47},
    %{name: "type", value_prefix: "text", page: 0x00, token: 0x48},
    %{name: "type", value_prefix: "vnd.", page: 0x00, token: 0x49},
    %{name: "value", value_prefix: nil, page: 0x00, token: 0x4D},
    %{name: "vspace", value_prefix: nil, page: 0x00, token: 0x4E},
    %{name: "width", value_prefix: nil, page: 0x00, token: 0x4F},
    %{name: "xml:lang", value_prefix: nil, page: 0x00, token: 0x50},
    %{name: "href", value_prefix: "wtai://wp/mc;", page: 0x01, token: 0x06},
    %{name: "href", value_prefix: "wtai://wp/sd;", page: 0x01, token: 0x07},
    %{name: "href", value_prefix: "wtai://wp/ap;", page: 0x01, token: 0x08},
    %{name: "href", value_prefix: "wtai://ms/ec;", page: 0x01, token: 0x09},
    %{name: "href", value_prefix: "wtai://", page: 0x01, token: 0x05},
    %{name: "type", value_prefix: "wtaev-cc/ic", page: 0x01, token: 0x12},
    %{name: "type", value_prefix: "wtaev-cc/cl", page: 0x01, token: 0x13},
    %{name: "type", value_prefix: "wtaev-cc/co", page: 0x01, token: 0x14},
    %{name: "type", value_prefix: "wtaev-cc/oc", page: 0x01, token: 0x15},
    %{name: "type", value_prefix: "wtaev-cc/cc", page: 0x01, token: 0x16},
    %{name: "type", value_prefix: "wtaev-cc/dtmf", page: 0x01, token: 0x17},
    %{name: "type", value_prefix: "wtaev-nt/it", page: 0x01, token: 0x21},
    %{name: "type", value_prefix: "wtaev-nt/st", page: 0x01, token: 0x22},
    %{name: "type", value_prefix: "wtaev-nt/", page: 0x01, token: 0x20},
    %{name: "type", value_prefix: "wtaev-pb/", page: 0x01, token: 0x30},
    %{name: "type", value_prefix: "wtaev-lg/", page: 0x01, token: 0x38},
    %{name: "type", value_prefix: "wtaev-ms/ns", page: 0x01, token: 0x51},
    %{name: "type", value_prefix: "wtaev-ms/", page: 0x01, token: 0x50},
    %{name: "type", value_prefix: "wtaev-gsm/ru", page: 0x01, token: 0x59},
    %{name: "type", value_prefix: "wtaev-gsm/ch", page: 0x01, token: 0x5A},
    %{name: "type", value_prefix: "wtaev-gsm/ca", page: 0x01, token: 0x5B},
    %{name: "type", value_prefix: "wtaev-gsm/", page: 0x01, token: 0x58},
    %{name: "type", value_prefix: "wtaev-pdc", page: 0x01, token: 0x60},
    %{name: "type", value_prefix: "wtaev-ansi136/ia", page: 0x01, token: 0x69},
    %{name: "type", value_prefix: "wtaev-ansi136/if", page: 0x01, token: 0x6A},
    %{name: "type", value_prefix: "wtaev-ansi136", page: 0x01, token: 0x68},
    %{name: "type", value_prefix: "wtaev-cdma/", page: 0x01, token: 0x70},
    %{name: "type", value_prefix: "wtaev-cc", page: 0x01, token: 0x11},
    %{name: "type", value_prefix: "wtaev-", page: 0x01, token: 0x10}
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
    %{value: ".org/", page: 0x00, token: 0x88},
    %{value: "accept", page: 0x00, token: 0x89},
    %{value: "bottom", page: 0x00, token: 0x8A},
    %{value: "clear", page: 0x00, token: 0x8B},
    %{value: "delete", page: 0x00, token: 0x8C},
    %{value: "help", page: 0x00, token: 0x8D},
    %{value: "http://www.", page: 0x00, token: 0x8F},
    %{value: "http://", page: 0x00, token: 0x8E},
    %{value: "https://www.", page: 0x00, token: 0x91},
    %{value: "https://", page: 0x00, token: 0x90},
    %{value: "middle", page: 0x00, token: 0x93},
    %{value: "nowrap", page: 0x00, token: 0x94},
    %{value: "onenterbackward", page: 0x00, token: 0x96},
    %{value: "onenterforward", page: 0x00, token: 0x97},
    %{value: "onpick", page: 0x00, token: 0x95},
    %{value: "ontimer", page: 0x00, token: 0x98},
    %{value: "options", page: 0x00, token: 0x99},
    %{value: "password", page: 0x00, token: 0x9A},
    %{value: "reset", page: 0x00, token: 0x9B},
    %{value: "text", page: 0x00, token: 0x9D},
    %{value: "top", page: 0x00, token: 0x9E},
    %{value: "unknown", page: 0x00, token: 0x9F},
    %{value: "wrap", page: 0x00, token: 0xA0},
    %{value: "www.", page: 0x00, token: 0xA1}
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
