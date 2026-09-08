defmodule Libwbxml.Tables do
  @moduledoc """
  Lookup functions over the WBXML token tables, with the exact semantics of
  `wbxml_tables.c` (libwbxml 0.11.10).

  The data itself was generated from upstream's `wbxml_tables.c` into
  `Libwbxml.Tables.Generated.*` (one module per language; tables shared
  between languages in C are shared here by delegation). This module is the
  hand-written API over that data.

  All lookups take a `t:Libwbxml.Tables.Language.t/0` obtained from `get/1`,
  `search/3` or `get_by_wbxml_public_id/1`. They return `nil` where C returns
  `NULL`.

  Strings are compared byte-wise as in C; "case-insensitive" means ASCII
  case folding (`strcasecmp` in the C locale).
  """

  alias Libwbxml.Tables.Generated.Index
  alias Libwbxml.Tables.Language

  @typedoc "A supported language, mirroring the `WBXMLLanguage` enum."
  @type lang ::
          :wml10
          | :wml11
          | :wml12
          | :wml13
          | :wta10
          | :wtawml12
          | :channel11
          | :channel12
          | :si10
          | :sl10
          | :co10
          | :prov10
          | :emn10
          | :drmrel10
          | :ota_settings
          | :syncml10
          | :devinf10
          | :syncml11
          | :devinf11
          | :metinf11
          | :syncml12
          | :devinf12
          | :metinf12
          | :dmddf12
          | :wv_csp11
          | :wv_csp12
          | :airsync
          | :activesync
          | :conml

  @typedoc """
  The root element given to `search/3`. Either the name as expat delivers it
  with namespace processing on (`"uri|local"`, or just `"local"` when the
  element has no namespace), or a `{uri, local}` tuple which is joined the
  same way (`nil`/`""` uri means no namespace).
  """
  @type root :: String.t() | {String.t() | nil, String.t()}

  @unknown_wbxml_public_id 0x01

  # Language names accepted by the upstream `wbxml2xml -l` option (see
  # tools/wbxml2xml_tool.c). Not part of the library proper, but handy for
  # tooling and tests.
  @cli_names %{
    "WML10" => :wml10,
    "WML11" => :wml11,
    "WML12" => :wml12,
    "WML13" => :wml13,
    "WTA10" => :wta10,
    "WTAWML12" => :wtawml12,
    "CHANNEL11" => :channel11,
    "CHANNEL12" => :channel12,
    "SI10" => :si10,
    "SL10" => :sl10,
    "CO10" => :co10,
    "PROV10" => :prov10,
    "EMN10" => :emn10,
    "DRMREL10" => :drmrel10,
    "OTA" => :ota_settings,
    "SYNCML10" => :syncml10,
    "DEVINF10" => :devinf10,
    "SYNCML11" => :syncml11,
    "DEVINF11" => :devinf11,
    "METINF11" => :metinf11,
    "SYNCML12" => :syncml12,
    "DEVINF12" => :devinf12,
    "METINF12" => :metinf12,
    "DMDDF12" => :dmddf12,
    "CSP11" => :wv_csp11,
    "CSP12" => :wv_csp12,
    "AIRSYNC" => :airsync,
    "ACTIVESYNC" => :activesync,
    "CONML" => :conml
  }
  @langs_by_cli_name Map.new(@cli_names, fn {name, lang} -> {lang, name} end)

  ## Language registry

  @doc """
  All supported languages, in `WBXMLLanguage` enum order.
  """
  @spec languages() :: [lang()]
  def languages, do: Index.languages()

  @doc """
  All supported languages in the order of C's main table (`sv_table_entry[]`).

  This is the order in which `search/3`, `get_by_wbxml_public_id/1` and
  `get_by_xml_public_id/1` scan for the first match; it differs from
  `languages/0` (SyncML 1.2 comes before 1.1 and 1.0, for instance).
  """
  @spec main_table_order() :: [lang()]
  def main_table_order, do: Enum.map(Index.main_table(), &elem(&1, 0))

  @doc """
  The table for `lang` (`wbxml_tables_get_table`), or `nil` for an unknown
  language.
  """
  @spec get(atom()) :: Language.t() | nil
  def get(lang) when is_atom(lang) do
    case Index.module_by_lang() do
      %{^lang => mod} -> Language.from_module(mod)
      _ -> nil
    end
  end

  @doc """
  Like `get/1` but raises `ArgumentError` for an unknown language.
  """
  @spec get!(atom()) :: Language.t()
  def get!(lang) do
    get(lang) || raise ArgumentError, "unknown WBXML language: #{inspect(lang)}"
  end

  @doc """
  The WBXML public ID of `lang` (`wbxml_tables_get_wbxml_publicid`).

  Returns `0x01` (`WBXML_PUBLIC_ID_UNKNOWN`) when the language has no
  registered WBXML public ID or is unknown, exactly as C does.
  """
  @spec wbxml_public_id(atom()) :: pos_integer()
  def wbxml_public_id(lang) when is_atom(lang) do
    case Index.module_by_lang() do
      %{^lang => mod} -> mod.public_id().wbxml_public_id || @unknown_wbxml_public_id
      _ -> @unknown_wbxml_public_id
    end
  end

  @doc """
  The first language (in main-table order) whose WBXML public ID is
  `public_id`, as the WBXML parser resolves a document's public ID.

  `0x01` means "unknown/no public ID" in WBXML and is never looked up (the C
  parser skips the search in that case), so it returns `nil`.
  """
  @spec get_by_wbxml_public_id(non_neg_integer()) :: Language.t() | nil
  def get_by_wbxml_public_id(@unknown_wbxml_public_id), do: nil

  def get_by_wbxml_public_id(public_id) when is_integer(public_id) do
    find_language(fn mod -> mod.public_id().wbxml_public_id == public_id end)
  end

  @doc """
  The first language (in main-table order) whose XML public ID equals
  `public_id`, ASCII case-insensitively. This is the lookup the WBXML parser
  does when the public ID is a string-table reference, and stage one of
  `search/3`.
  """
  @spec get_by_xml_public_id(String.t()) :: Language.t() | nil
  def get_by_xml_public_id(public_id) when is_binary(public_id) do
    folded = ascii_downcase(public_id)

    find_language(fn mod ->
      case mod.public_id().xml_public_id do
        nil -> false
        xml_public_id -> ascii_downcase(xml_public_id) == folded
      end
    end)
  end

  @doc """
  Finds the language table for an XML document (`wbxml_tables_search_table`).

  Three stages, each scanning the main table in order and stopping at the
  first hit; a stage is skipped when its argument is `nil`:

  1. `public_id` compared ASCII case-insensitively with each language's XML
     public ID (languages without one, i.e. OTA, never match).
  2. `system_id` compared exactly with each language's DTD (system ID). Note
     that Channel 1.1's DTD is the empty string, so `""` matches it; pass
     `nil` when the DOCTYPE has no system ID.
  3. `root`, the root element name as expat delivers it with namespace
     processing (`"uri|local"`; see `t:root/0`). If it contains a `|`, the
     language whose **first** namespace entry is an ASCII case-insensitive
     *prefix* of the whole `"uri|local"` string wins (only the first
     namespace entry is checked, because secondary code pages such as
     `syncml:metinf` are not unique). Otherwise the bare name is compared
     exactly with each language's root element. (C skips the root-element
     scan entirely once a `|` is present, which is equivalent since no root
     element contains `|`.)

  `wbxml_tree_clb_xml.c` calls this once from the DOCTYPE handler with
  `(public_id, system_id, nil)` and, if that fails, from the first
  start-element handler with `(nil, nil, root)`.
  """
  @spec search(String.t() | nil, String.t() | nil, root() | nil) :: Language.t() | nil
  def search(public_id, system_id, root)
      when (is_binary(public_id) or is_nil(public_id)) and
             (is_binary(system_id) or is_nil(system_id)) do
    (public_id && get_by_xml_public_id(public_id)) ||
      (system_id && search_system_id(system_id)) ||
      (root && search_root(normalize_root(root)))
  end

  defp search_system_id(system_id) do
    find_language(fn mod -> mod.public_id().dtd == system_id end)
  end

  defp search_root(root) do
    if String.contains?(root, "|") do
      folded = ascii_downcase(root)

      find_language(fn mod ->
        case mod.namespaces() do
          [%{uri: uri} | _] -> prefix?(ascii_downcase(uri), folded)
          [] -> false
        end
      end)
    else
      find_language(fn mod -> mod.public_id().root_element == root end)
    end
  end

  defp normalize_root(root) when is_binary(root), do: root
  defp normalize_root({nil, local}) when is_binary(local), do: local
  defp normalize_root({"", local}) when is_binary(local), do: local

  defp normalize_root({uri, local}) when is_binary(uri) and is_binary(local),
    do: uri <> "|" <> local

  defp find_language(pred) do
    Enum.find_value(Index.main_table(), fn {_lang, mod} ->
      if pred.(mod), do: Language.from_module(mod)
    end)
  end

  ## Tags

  @doc """
  Finds the tag entry named `name` (`wbxml_tables_get_tag_from_xml`).

  When `current_page` is a code page (not `nil`/negative), an entry in that
  page is preferred; otherwise the first entry with that name in table order
  is returned. Tag names may exist in several code pages (91 of them in
  ActiveSync), so the current page decides which token is emitted.
  """
  @spec tag_from_xml(Language.t(), integer() | nil, String.t()) :: Language.tag() | nil
  def tag_from_xml(%Language{tag_by_name: by_name}, current_page, name) when is_binary(name) do
    case by_name do
      %{^name => entries} ->
        if is_integer(current_page) and current_page >= 0 do
          Enum.find(entries, &(&1.page == current_page)) ||
            Enum.find(entries, &(&1.page != current_page))
        else
          hd(entries)
        end

      _ ->
        nil
    end
  end

  @doc """
  The tag entry for `token` in code page `page`: the first such entry in table
  order, as the parser's linear scan finds it (AirSync/ActiveSync has one
  duplicated pair, `{0x0E, 0x10}`).
  """
  @spec tag_from_token(Language.t(), byte(), byte()) :: Language.tag() | nil
  def tag_from_token(%Language{tag_by_token: by_token}, page, token) do
    Map.get(by_token, {page, token})
  end

  ## Attributes

  @doc """
  Finds the attribute-start entry for `name`/`value`
  (`wbxml_tables_get_attr_from_xml`).

  Returns `{entry, value_left}` or `nil` when no entry has that name.
  `value_left` is the part of `value` still to be encoded after the token:

  * `nil` when an entry's `value_prefix` equals `value` exactly (or when
    `value` is `nil` and the plain-name entry was found);
  * the remainder after the longest `value_prefix` that is a strict prefix of
    `value`, choosing the first entry in table order among equal lengths;
  * the whole `value` when only the plain-name entry (`value_prefix: nil`)
    matched.

  An exact match returns immediately, so an exact-match entry that appears
  later in the table beats an earlier prefix. When `value` is `nil`, only the
  plain-name entry can match.
  """
  @spec attr_from_xml(Language.t(), String.t(), String.t() | nil) ::
          {Language.attr(), String.t() | nil} | nil
  def attr_from_xml(%Language{attr_by_name: by_name}, name, value)
      when is_binary(name) and (is_binary(value) or is_nil(value)) do
    case by_name do
      %{^name => entries} -> attr_scan(entries, value, nil, 0)
      _ -> nil
    end
  end

  defp attr_scan([], _value, nil, _found_len), do: nil
  defp attr_scan([], value, found, found_len), do: {found, value_left(value, found_len)}

  defp attr_scan([%{value_prefix: nil} = entry | rest], value, found, found_len) do
    if value == nil,
      do: {entry, nil},
      else: attr_scan(rest, value, found || entry, found_len)
  end

  defp attr_scan([%{value_prefix: prefix} = entry | rest], value, found, found_len) do
    cond do
      value == nil ->
        attr_scan(rest, value, found, found_len)

      prefix == value ->
        {entry, nil}

      byte_size(prefix) < byte_size(value) and found_len < byte_size(prefix) and
          prefix?(prefix, value) ->
        attr_scan(rest, value, entry, byte_size(prefix))

      true ->
        attr_scan(rest, value, found, found_len)
    end
  end

  defp value_left(nil, _len), do: nil
  defp value_left(value, len), do: binary_part(value, len, byte_size(value) - len)

  @doc """
  The attribute-start entry for `token` in attribute code page `page` (first in
  table order). Its `value_prefix`, when present, is the start of the
  attribute value.
  """
  @spec attr_from_token(Language.t(), byte(), byte()) :: Language.attr() | nil
  def attr_from_token(%Language{attr_by_token: by_token}, page, token) do
    Map.get(by_token, {page, token})
  end

  @doc """
  The attribute-value entry for `token` in attribute code page `page` (first
  in table order).
  """
  @spec attr_value_from_token(Language.t(), byte(), byte()) :: Language.attr_value() | nil
  def attr_value_from_token(%Language{attr_value_by_token: by_token}, page, token) do
    Map.get(by_token, {page, token})
  end

  @doc """
  Whether `value` contains any of the language's attribute values as a
  substring (`wbxml_tables_contains_attr_value_from_xml`). Used by the encoder
  to decide whether an attribute value needs tokenising.
  """
  @spec contains_attr_value?(Language.t(), String.t()) :: boolean()
  def contains_attr_value?(%Language{attr_values: attr_values}, value) when is_binary(value) do
    Enum.any?(attr_values, fn %{value: v} -> String.contains?(value, v) end)
  end

  ## Extension values

  @doc """
  The extension entry whose value equals `value` exactly
  (`wbxml_tables_get_ext_from_xml`).
  """
  @spec ext_from_xml(Language.t(), String.t()) :: Language.ext_value() | nil
  def ext_from_xml(%Language{ext_values: ext_values}, value) when is_binary(value) do
    Enum.find(ext_values, &(&1.value == value))
  end

  @doc """
  The extension entry for `token` (first in table order). Extension tokens
  have no code page.
  """
  @spec ext_from_token(Language.t(), byte()) :: Language.ext_value() | nil
  def ext_from_token(%Language{ext_value_by_token: by_token}, token) do
    Map.get(by_token, token)
  end

  ## Namespaces

  @doc """
  The XML namespace URI bound to code page `page` (`wbxml_tables_get_xmlns`),
  or `nil` when the language has no namespace for it.
  """
  @spec xmlns_for_page(Language.t(), byte()) :: String.t() | nil
  def xmlns_for_page(%Language{namespace_by_page: by_page}, page) do
    case by_page do
      %{^page => %{uri: uri}} -> uri
      _ -> nil
    end
  end

  @doc """
  The code page bound to namespace `uri` (`wbxml_tables_get_code_page`),
  compared exactly.

  Returns `0` when the namespace is unknown (or `nil`), as C does; the XML
  reader relies on that fallback to code page 0. Use
  `Language.page_by_namespace` directly to distinguish "unknown" from page 0.
  """
  @spec page_for_xmlns(Language.t(), String.t() | nil) :: byte()
  def page_for_xmlns(%Language{page_by_namespace: by_ns}, uri) do
    case by_ns do
      %{^uri => %{page: page}} -> page
      _ -> 0
    end
  end

  ## CLI names

  @doc """
  The language for an upstream tool name (`wbxml2xml -l NAME`), e.g.
  `"ACTIVESYNC"`, `"CSP11"`, `"OTA"`; `nil` if unknown.
  """
  @spec from_cli_name(String.t()) :: lang() | nil
  def from_cli_name(name) when is_binary(name), do: Map.get(@cli_names, name)

  @doc """
  The upstream tool name for `lang` (inverse of `from_cli_name/1`).
  """
  @spec cli_name(lang()) :: String.t() | nil
  def cli_name(lang) when is_atom(lang), do: Map.get(@langs_by_cli_name, lang)

  ## Helpers

  defp ascii_downcase(s), do: String.downcase(s, :ascii)

  defp prefix?(prefix, string) do
    size = byte_size(prefix)
    byte_size(string) >= size and binary_part(string, 0, size) == prefix
  end
end
