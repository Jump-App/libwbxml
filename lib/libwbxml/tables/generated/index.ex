# Generated from libwbxml 0.11.10 (commit e58b1f19f11dbadff53e5b486b8c4b16639a656a)
# wbxml_tables.c. Do not edit. The generator was removed after the port; if the
# tables ever need regenerating, re-dump that file's tables in this format.
defmodule Libwbxml.Tables.Generated.Index do
  @moduledoc false
  # Language registry: which module holds each language, in the two orders
  # that matter (main-table order for searches, enum order for listing).

  # `sv_table_entry[]` order from wbxml_tables.c. Searches that return the
  # first match (public ID, system ID, root element) must use this order.
  @main_table [
    {:wml10, Libwbxml.Tables.Generated.Wml10},
    {:wml11, Libwbxml.Tables.Generated.Wml11},
    {:wml12, Libwbxml.Tables.Generated.Wml12},
    {:wml13, Libwbxml.Tables.Generated.Wml13},
    {:wta10, Libwbxml.Tables.Generated.Wta10},
    {:wtawml12, Libwbxml.Tables.Generated.Wtawml12},
    {:channel11, Libwbxml.Tables.Generated.Channel11},
    {:channel12, Libwbxml.Tables.Generated.Channel12},
    {:si10, Libwbxml.Tables.Generated.Si10},
    {:sl10, Libwbxml.Tables.Generated.Sl10},
    {:co10, Libwbxml.Tables.Generated.Co10},
    {:prov10, Libwbxml.Tables.Generated.Prov10},
    {:emn10, Libwbxml.Tables.Generated.Emn10},
    {:drmrel10, Libwbxml.Tables.Generated.Drmrel10},
    {:ota_settings, Libwbxml.Tables.Generated.OtaSettings},
    {:syncml12, Libwbxml.Tables.Generated.Syncml12},
    {:devinf12, Libwbxml.Tables.Generated.Devinf12},
    {:metinf12, Libwbxml.Tables.Generated.Metinf12},
    {:dmddf12, Libwbxml.Tables.Generated.Dmddf12},
    {:syncml11, Libwbxml.Tables.Generated.Syncml11},
    {:devinf11, Libwbxml.Tables.Generated.Devinf11},
    {:metinf11, Libwbxml.Tables.Generated.Metinf11},
    {:syncml10, Libwbxml.Tables.Generated.Syncml10},
    {:devinf10, Libwbxml.Tables.Generated.Devinf10},
    {:wv_csp11, Libwbxml.Tables.Generated.WvCsp11},
    {:wv_csp12, Libwbxml.Tables.Generated.WvCsp12},
    {:airsync, Libwbxml.Tables.Generated.Airsync},
    {:activesync, Libwbxml.Tables.Generated.Activesync},
    {:conml, Libwbxml.Tables.Generated.Conml}
  ]
  def main_table, do: @main_table

  # Languages sorted by their WBXMLLanguage enum value.
  @languages [
    :wml10,
    :wml11,
    :wml12,
    :wml13,
    :wta10,
    :wtawml12,
    :channel11,
    :channel12,
    :si10,
    :sl10,
    :co10,
    :prov10,
    :emn10,
    :drmrel10,
    :ota_settings,
    :syncml10,
    :devinf10,
    :syncml11,
    :devinf11,
    :metinf11,
    :syncml12,
    :devinf12,
    :metinf12,
    :dmddf12,
    :wv_csp11,
    :wv_csp12,
    :airsync,
    :activesync,
    :conml
  ]
  def languages, do: @languages

  @module_by_lang Map.new(@main_table)
  def module_by_lang, do: @module_by_lang
end
