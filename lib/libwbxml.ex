defmodule Libwbxml do
  @moduledoc """
  WBXML encoder/decoder.

  Converts XML documents to WBXML (`encode/2`) and WBXML documents to XML
  (`decode/2`) for the 29 WBXML languages supported by libwbxml 0.11.10
  (`languages/0`), ActiveSync being the primary target.

  Pure Elixir, no native code: `encode/2` is `Libwbxml.XML.Reader` (XML →
  tree) followed by `Libwbxml.Encoder` (tree → WBXML); `decode/2` is
  `Libwbxml.Parser` (WBXML → tree) followed by `Libwbxml.XML.Writer`
  (tree → XML). All four take the validated option map built here.

  ## Return values

  Both functions return `{:ok, result}` or `{:error, reason}` where `reason`
  is one of the atoms in `t:Libwbxml.Error.reason/0`;
  `Libwbxml.Error.message/1` gives upstream's description. The bang variants
  raise `Libwbxml.Error`. Invalid arguments and options raise
  `ArgumentError`.
  """

  alias Libwbxml.Error

  # WBXMLLanguage enum order (wbxml_conv.h). METINF10 exists in the enum but
  # has no table entry upstream, so it is not a supported language.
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

  @versions [:"1.0", :"1.1", :"1.2", :"1.3"]
  @formats [:indent, :compact, :canonical]

  @encode_defaults %{
    version: :"1.3",
    string_table: true,
    anonymous: true,
    preserve_whitespace: false,
    language: nil
  }

  @decode_defaults %{
    language: :activesync,
    format: :indent,
    indent: 0,
    charset: nil,
    preserve_whitespace: false
  }

  @typedoc "A WBXML language, see `languages/0`."
  @type language ::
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

  @type version :: :"1.0" | :"1.1" | :"1.2" | :"1.3"
  @type format :: :indent | :compact | :canonical

  @type encode_option ::
          {:version, version()}
          | {:string_table, boolean()}
          | {:anonymous, boolean()}
          | {:preserve_whitespace, boolean()}
          | {:language, language() | nil}

  @type decode_option ::
          {:language, language() | nil}
          | {:format, format()}
          | {:indent, non_neg_integer()}
          | {:charset, String.t() | atom() | non_neg_integer() | nil}
          | {:preserve_whitespace, boolean()}

  @doc """
  The supported WBXML languages, in upstream `WBXMLLanguage` order.
  """
  @spec languages() :: [language()]
  def languages, do: @languages

  @doc """
  Encodes an XML document (a string or any iodata) as WBXML.

  The language is detected from the DOCTYPE public/system identifier, or
  from the root element and its namespace, unless `:language` forces one.

  ## Options

  | Option                 | Values                                  | Default  | Meaning |
  |------------------------|-----------------------------------------|----------|---------|
  | `:version`             | `:"1.0"`, `:"1.1"`, `:"1.2"`, `:"1.3"`  | `:"1.3"` | WBXML version byte of the output. |
  | `:string_table`        | boolean                                 | `true`   | Build a string table; required to encode names that have no token (literals). |
  | `:anonymous`           | boolean                                 | `true`   | Omit the public ID and write `0x01` ("unknown") instead. |
  | `:preserve_whitespace` | boolean                                 | `false`  | Keep whitespace-only text nodes instead of dropping them. |
  | `:language`            | one of `languages/0`, or `nil`          | `nil`    | Force the language instead of detecting it. |

  The defaults reproduce what this library has always produced
  (`xml2wbxml -a`).

  ## Examples

      iex> {:ok, wbxml} = Libwbxml.encode(~s(<?xml version="1.0"?><!DOCTYPE ActiveSync PUBLIC "-//MICROSOFT//DTD ActiveSync//EN" "http://www.microsoft.com/"><Ping xmlns="Ping"><Status>1</Status></Ping>))
      iex> binary_part(wbxml, 0, 3)
      <<0x03, 0x01, 0x6A>>

      iex> Libwbxml.encode("not xml")
      {:error, :xml_parsing_failed}
  """
  @spec encode(iodata(), [encode_option()]) :: {:ok, binary()} | {:error, Error.reason()}
  def encode(xml, opts \\ []) do
    xml = iodata_to_binary!(xml, "xml")
    opts = validate_encode_opts!(opts)

    with {:ok, tree} <- Libwbxml.XML.Reader.read(xml, opts) do
      Libwbxml.Encoder.encode(tree, opts)
    end
  end

  @doc """
  Same as `encode/2` but returns the WBXML binary or raises `Libwbxml.Error`.
  """
  @spec encode!(iodata(), [encode_option()]) :: binary()
  def encode!(xml, opts \\ []) do
    case encode(xml, opts) do
      {:ok, wbxml} -> wbxml
      {:error, reason} -> raise Error, reason: reason
    end
  end

  @doc """
  Decodes a WBXML binary into an XML document (a UTF-8 string).

  ## Options

  | Option                 | Values                                   | Default       | Meaning |
  |------------------------|------------------------------------------|---------------|---------|
  | `:language`            | one of `languages/0`, or `nil`           | `:activesync` | Language to decode with. `nil` detects it from the document's public ID (ActiveSync documents carry none, hence the default). |
  | `:format`              | `:indent`, `:compact`, `:canonical`      | `:indent`     | XML generation style: one element per line, everything on one line, or canonical XML. |
  | `:indent`              | non-negative integer                     | `0`           | Spaces per nesting level in `:indent` format. |
  | `:charset`             | charset name (`"UTF-8"`, `:"ISO-8859-1"`), IANA MIBenum, or `nil` | `nil` | Charset to assume when the document does not declare one (`nil` means UTF-8). |
  | `:preserve_whitespace` | boolean                                  | `false`       | Keep whitespace-only text nodes instead of dropping them. |

  The defaults reproduce what this library has always produced
  (`wbxml2xml -l ACTIVESYNC`): an XML declaration, an ActiveSync DOCTYPE and
  one element per line with no indentation.

  ## Examples

      iex> {:ok, xml} = Libwbxml.decode(<<0x03, 0x01, 0x6A, 0x00, 0x00, 0x0D, 0x45, 0x00, 0x00, 0x4E, 0x03, ?1, 0x00, 0x01, 0x01>>)
      iex> xml =~ "1</Status>"
      true

      iex> Libwbxml.decode(<<1, 2, 3, 4>>)
      {:error, :strtbl_length}
  """
  @spec decode(binary(), [decode_option()]) :: {:ok, String.t()} | {:error, Error.reason()}
  def decode(wbxml, opts \\ []) do
    unless is_binary(wbxml) do
      raise ArgumentError, "expected wbxml to be a binary, got: #{inspect(wbxml)}"
    end

    opts = validate_decode_opts!(opts)

    with {:ok, tree} <- Libwbxml.Parser.parse(wbxml, opts) do
      Libwbxml.XML.Writer.write(tree, opts)
    end
  end

  @doc """
  Same as `decode/2` but returns the XML string or raises `Libwbxml.Error`.
  """
  @spec decode!(binary(), [decode_option()]) :: String.t()
  def decode!(wbxml, opts \\ []) do
    case decode(wbxml, opts) do
      {:ok, xml} -> xml
      {:error, reason} -> raise Error, reason: reason
    end
  end

  # -- Argument and option validation -----------------------------------------

  defp iodata_to_binary!(data, name) do
    IO.iodata_to_binary(data)
  rescue
    ArgumentError ->
      reraise ArgumentError,
              "expected #{name} to be a string or iodata, got: #{inspect(data)}",
              __STACKTRACE__
  end

  defp validate_encode_opts!(opts) do
    opts = validate_keys!(opts, Map.keys(@encode_defaults))

    %{
      version: validate_one_of!(opts, :version, @versions, @encode_defaults.version),
      string_table: validate_boolean!(opts, :string_table, @encode_defaults.string_table),
      anonymous: validate_boolean!(opts, :anonymous, @encode_defaults.anonymous),
      preserve_whitespace:
        validate_boolean!(opts, :preserve_whitespace, @encode_defaults.preserve_whitespace),
      language: validate_language!(opts, @encode_defaults.language)
    }
  end

  defp validate_decode_opts!(opts) do
    opts = validate_keys!(opts, Map.keys(@decode_defaults))

    %{
      language: validate_language!(opts, @decode_defaults.language),
      format: validate_one_of!(opts, :format, @formats, @decode_defaults.format),
      indent: validate_indent!(opts),
      charset: validate_charset!(opts),
      preserve_whitespace:
        validate_boolean!(opts, :preserve_whitespace, @decode_defaults.preserve_whitespace)
    }
  end

  defp validate_keys!(opts, allowed) do
    unless Keyword.keyword?(opts) do
      raise ArgumentError, "expected options to be a keyword list, got: #{inspect(opts)}"
    end

    case Keyword.keys(opts) -- allowed do
      [] ->
        opts

      unknown ->
        raise ArgumentError,
              "unknown option(s) #{inspect(unknown)}; supported options are #{inspect(allowed)}"
    end
  end

  defp validate_one_of!(opts, key, allowed, default) do
    value = Keyword.get(opts, key, default)

    if value in allowed do
      value
    else
      raise ArgumentError,
            "invalid value for option #{inspect(key)}: #{inspect(value)}; expected one of #{inspect(allowed)}"
    end
  end

  defp validate_boolean!(opts, key, default) do
    case Keyword.get(opts, key, default) do
      value when is_boolean(value) ->
        value

      value ->
        raise ArgumentError,
              "invalid value for option #{inspect(key)}: #{inspect(value)}; expected a boolean"
    end
  end

  defp validate_language!(opts, default) do
    case Keyword.get(opts, :language, default) do
      nil ->
        nil

      language when language in @languages ->
        language

      value ->
        raise ArgumentError,
              "invalid value for option :language: #{inspect(value)}; expected nil or one of Libwbxml.languages/0"
    end
  end

  defp validate_indent!(opts) do
    case Keyword.get(opts, :indent, @decode_defaults.indent) do
      indent when is_integer(indent) and indent >= 0 ->
        indent

      value ->
        raise ArgumentError,
              "invalid value for option :indent: #{inspect(value)}; expected a non-negative integer"
    end
  end

  # Normalises the charset to its MIBenum, or nil.
  defp validate_charset!(opts) do
    value = Keyword.get(opts, :charset, @decode_defaults.charset)

    result =
      case value do
        nil ->
          {:ok, nil}

        mib when is_integer(mib) ->
          with {:ok, _name} <- Libwbxml.Charset.name(mib), do: {:ok, mib}

        name when is_binary(name) or is_atom(name) ->
          name |> to_string() |> String.replace("_", "-") |> Libwbxml.Charset.from_name()

        _other ->
          :error
      end

    case result do
      {:ok, mib} ->
        mib

      :error ->
        raise ArgumentError,
              "invalid value for option :charset: #{inspect(value)}; expected nil, a charset name such as \"UTF-8\" or an IANA MIBenum"
    end
  end
end
