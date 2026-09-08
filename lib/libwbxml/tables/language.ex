defmodule Libwbxml.Tables.Language do
  @moduledoc """
  A resolved WBXML language table: the Elixir counterpart of C's
  `WBXMLLangEntry`.

  Built by `Libwbxml.Tables.get/1` from the generated modules under
  `Libwbxml.Tables.Generated`. Every field references data that lives in the
  generated module's literal pool, so building and passing this struct around
  is cheap.

  Lists are in the original C table order, which matters for prefix-matching
  lookups. The `*_by_token` maps keep the **first** entry in table order for a
  given key, mirroring the linear scans in `wbxml_parser.c`.
  """

  @typedoc "One `WBXMLTagEntry`. `options` is a subset of `:binary | :opaque | :cdata`."
  @type tag :: %{name: String.t(), page: byte(), token: byte(), options: MapSet.t(atom())}

  @typedoc "One `WBXMLNameSpaceEntry`: the XML namespace URI bound to a code page."
  @type namespace :: %{uri: String.t(), page: byte()}

  @typedoc "One `WBXMLAttrEntry`. `value_prefix` is `nil` for the plain-name token."
  @type attr :: %{name: String.t(), value_prefix: String.t() | nil, page: byte(), token: byte()}

  @typedoc "One `WBXMLAttrValueEntry`."
  @type attr_value :: %{value: String.t(), page: byte(), token: byte()}

  @typedoc "One `WBXMLExtValueEntry` (Wireless Village extension tokens)."
  @type ext_value :: %{value: String.t(), token: byte()}

  @typedoc """
  The language's `WBXMLPublicIDEntry`. `wbxml_public_id` is `nil` where C uses
  `WBXML_PUBLIC_ID_UNKNOWN` (0x01), i.e. the language has no registered WBXML
  public ID (ActiveSync, AirSync, OTA, Channel 1.2, MetInf, DDF, WV-CSP 1.2).
  `xml_public_id` is `nil` only for OTA Settings, which has no XML public ID.
  """
  @type public_id :: %{
          wbxml_public_id: pos_integer() | nil,
          xml_public_id: String.t() | nil,
          root_element: String.t(),
          dtd: String.t()
        }

  @type t :: %__MODULE__{
          lang: atom(),
          lang_id: pos_integer(),
          public_id: public_id(),
          tags: [tag()],
          namespaces: [namespace()],
          attrs: [attr()],
          attr_values: [attr_value()],
          ext_values: [ext_value()],
          tag_by_token: %{{byte(), byte()} => tag()},
          tag_by_name: %{String.t() => [tag()]},
          attr_by_token: %{{byte(), byte()} => attr()},
          attr_by_name: %{String.t() => [attr()]},
          attr_value_by_token: %{{byte(), byte()} => attr_value()},
          ext_value_by_token: %{byte() => ext_value()},
          namespace_by_page: %{byte() => namespace()},
          page_by_namespace: %{String.t() => namespace()}
        }

  @enforce_keys [
    :lang,
    :lang_id,
    :public_id,
    :tags,
    :namespaces,
    :attrs,
    :attr_values,
    :ext_values,
    :tag_by_token,
    :tag_by_name,
    :attr_by_token,
    :attr_by_name,
    :attr_value_by_token,
    :ext_value_by_token,
    :namespace_by_page,
    :page_by_namespace
  ]
  defstruct @enforce_keys

  @doc false
  @spec from_module(module()) :: t()
  def from_module(mod) do
    %__MODULE__{
      lang: mod.lang(),
      lang_id: mod.lang_id(),
      public_id: mod.public_id(),
      tags: mod.tags(),
      namespaces: mod.namespaces(),
      attrs: mod.attrs(),
      attr_values: mod.attr_values(),
      ext_values: mod.ext_values(),
      tag_by_token: mod.tag_by_token(),
      tag_by_name: mod.tag_by_name(),
      attr_by_token: mod.attr_by_token(),
      attr_by_name: mod.attr_by_name(),
      attr_value_by_token: mod.attr_value_by_token(),
      ext_value_by_token: mod.ext_value_by_token(),
      namespace_by_page: mod.namespace_by_page(),
      page_by_namespace: mod.page_by_namespace()
    }
  end
end
