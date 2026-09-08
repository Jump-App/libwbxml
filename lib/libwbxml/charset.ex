defmodule Libwbxml.Charset do
  @moduledoc """
  Character-set names, IANA MIBenum values and conversions to/from UTF-8.

  Port of upstream `wbxml_charset.c` / `WBXMLCharsetMIBEnum` (libwbxml
  0.11.10). WBXML documents identify their charset by MIBenum; this module
  keeps the same 15-entry name table as upstream.

  ## Conversions

  Upstream is compiled **without** iconv in this project, so
  `wbxml_charset_conv` only has a fast path: when both sides are US-ASCII or
  UTF-8 the bytes are passed through untouched (no validation — US-ASCII
  input with bytes >= 0x80 is not rejected), and every other charset fails
  with `WBXML_ERROR_NO_CHARSET_CONV`.

  This port keeps that pass-through and, as planned in the rewrite, adds the
  conversions that OTP's `:unicode` module provides for free:

  | MIBenum | Name              | `to_utf8/2` / `from_utf8/2`                          |
  |--------:|-------------------|-------------------------------------------------------|
  | 3       | US-ASCII          | pass-through (bytes are not validated)                |
  | 106     | UTF-8             | pass-through (bytes are not validated)                |
  | 4       | ISO-8859-1        | `:unicode` latin1 <-> utf8                            |
  | 1015    | UTF-16            | big-endian; a leading BOM selects the byte order on input and is dropped; output is big-endian without BOM |
  | 1000    | ISO-10646-UCS-2   | as UTF-16 big-endian (UCS-2 is a subset)              |
  | others  |                   | `{:error, :no_charset_conv}`                          |

  A conversion that cannot represent the input (e.g. UTF-8 → ISO-8859-1 with
  a character above U+00FF, or malformed UTF-16) returns
  `{:error, :charset_conv}`.
  """

  @entries [
    {"US-ASCII", 3},
    {"ISO-8859-1", 4},
    {"ISO-8859-2", 5},
    {"ISO-8859-3", 6},
    {"ISO-8859-4", 7},
    {"ISO-8859-5", 8},
    {"ISO-8859-6", 9},
    {"ISO-8859-7", 10},
    {"ISO-8859-8", 11},
    {"ISO-8859-9", 12},
    {"Shift_JIS", 17},
    {"UTF-8", 106},
    {"ISO-10646-UCS-2", 1000},
    {"UTF-16", 1015},
    {"Big5", 2026}
  ]

  @us_ascii 3
  @iso_8859_1 4
  @utf_8 106
  @ucs_2 1000
  @utf_16 1015

  @typedoc "An IANA MIBenum charset identifier (`WBXMLCharsetMIBEnum`)."
  @type mib :: non_neg_integer()

  @doc "MIBenum of the unknown/unspecified charset (`WBXML_CHARSET_UNKNOWN`)."
  @spec unknown() :: mib()
  def unknown, do: 0

  @doc "MIBenum of US-ASCII."
  @spec us_ascii() :: mib()
  def us_ascii, do: @us_ascii

  @doc "MIBenum of ISO-8859-1."
  @spec iso_8859_1() :: mib()
  def iso_8859_1, do: @iso_8859_1

  @doc "MIBenum of UTF-8 (the WBXML default, 0x6A)."
  @spec utf_8() :: mib()
  def utf_8, do: @utf_8

  @doc "MIBenum of ISO-10646-UCS-2."
  @spec ucs_2() :: mib()
  def ucs_2, do: @ucs_2

  @doc "MIBenum of UTF-16."
  @spec utf_16() :: mib()
  def utf_16, do: @utf_16

  @doc """
  The `{name, mib}` table, in upstream order.
  """
  @spec entries() :: [{String.t(), mib()}]
  def entries, do: @entries

  @doc """
  Looks a charset up by name, case-insensitively (`wbxml_charset_get_mib`).

      iex> Libwbxml.Charset.from_name("utf-8")
      {:ok, 106}
      iex> Libwbxml.Charset.from_name("KOI8-R")
      :error
  """
  @spec from_name(String.t()) :: {:ok, mib()} | :error
  def from_name(name) when is_binary(name) do
    down = String.downcase(name)

    case Enum.find(@entries, fn {n, _mib} -> String.downcase(n) == down end) do
      {_name, mib} -> {:ok, mib}
      nil -> :error
    end
  end

  @doc """
  Returns the canonical name of a MIBenum (`wbxml_charset_get_name`).

      iex> Libwbxml.Charset.name(1015)
      {:ok, "UTF-16"}
      iex> Libwbxml.Charset.name(42)
      :error
  """
  @spec name(mib()) :: {:ok, String.t()} | :error
  def name(mib) when is_integer(mib) do
    case List.keyfind(@entries, mib, 1) do
      {name, _mib} -> {:ok, name}
      nil -> :error
    end
  end

  @doc """
  Converts `binary` from the charset `mib` to UTF-8.

  See the module documentation for the supported charsets. US-ASCII and UTF-8
  input is returned unchanged, without validation, exactly like upstream's
  no-iconv build.
  """
  @spec to_utf8(binary(), mib()) :: {:ok, binary()} | {:error, Libwbxml.Error.reason()}
  def to_utf8(binary, mib) when is_binary(binary) and is_integer(mib) do
    case mib do
      m when m in [@us_ascii, @utf_8] -> {:ok, binary}
      @iso_8859_1 -> convert(binary, :latin1, :utf8)
      @utf_16 -> utf16_to_utf8(binary)
      @ucs_2 -> convert(binary, {:utf16, :big}, :utf8)
      _other -> {:error, :no_charset_conv}
    end
  end

  @doc """
  Converts UTF-8 `binary` to the charset `mib`.

  The inverse of `to_utf8/2`. UTF-16 and UCS-2 output is big-endian without a
  byte-order mark.
  """
  @spec from_utf8(binary(), mib()) :: {:ok, binary()} | {:error, Libwbxml.Error.reason()}
  def from_utf8(binary, mib) when is_binary(binary) and is_integer(mib) do
    case mib do
      m when m in [@us_ascii, @utf_8] -> {:ok, binary}
      @iso_8859_1 -> convert(binary, :utf8, :latin1)
      m when m in [@utf_16, @ucs_2] -> convert(binary, :utf8, {:utf16, :big})
      _other -> {:error, :no_charset_conv}
    end
  end

  @doc """
  Number of bytes in the NUL terminator of strings in charset `mib`: 2 for
  UTF-16 and UCS-2, 1 for everything else (as in `wbxml_charset_conv_term`).
  """
  @spec terminator_size(mib()) :: 1 | 2
  def terminator_size(mib) when mib in [@utf_16, @ucs_2], do: 2
  def terminator_size(_mib), do: 1

  @doc """
  Splits a NUL-terminated string in charset `mib` off the front of `binary`.

  Port of the length-finding half of `wbxml_charset_conv_term`: for UTF-16 and
  UCS-2 the terminator is a `<<0, 0>>` pair aligned on a 2-byte boundary; for
  every other charset it is a single `0` byte. Returns
  `{:ok, string_bytes, rest}` where `string_bytes` excludes the terminator and
  `rest` is everything after it, or `{:error, :charset_str_len}` when no
  terminator is found within `binary` (upstream reads past the buffer with
  `strlen` and then reports `WBXML_ERROR_CHARSET_STR_LEN`).

  The returned bytes are still in charset `mib`; pass them to `to_utf8/2`.

      iex> Libwbxml.Charset.split_terminated(<<"ab", 0, "rest">>, 106)
      {:ok, "ab", "rest"}
      iex> Libwbxml.Charset.split_terminated(<<0, ?a, 0, 0, 1>>, 1015)
      {:ok, <<0, ?a>>, <<1>>}
      iex> Libwbxml.Charset.split_terminated(<<?a, 0, 0>>, 1015)
      {:error, :charset_str_len}
  """
  @spec split_terminated(binary(), mib()) ::
          {:ok, binary(), binary()} | {:error, :charset_str_len}
  def split_terminated(binary, mib) when is_binary(binary) and is_integer(mib) do
    case terminator_size(mib) do
      2 -> split_null_block(binary, 0)
      1 -> split_null_byte(binary)
    end
  end

  defp split_null_byte(binary) do
    case :binary.match(binary, <<0>>) do
      {pos, 1} ->
        <<string::binary-size(^pos), 0, rest::binary>> = binary
        {:ok, string, rest}

      :nomatch ->
        {:error, :charset_str_len}
    end
  end

  # search_null_block(): scan 2-byte blocks from the start.
  defp split_null_block(binary, pos) do
    case binary do
      <<string::binary-size(^pos), 0, 0, rest::binary>> -> {:ok, string, rest}
      <<_::binary-size(^pos), _, _, _::binary>> -> split_null_block(binary, pos + 2)
      _short -> {:error, :charset_str_len}
    end
  end

  defp utf16_to_utf8(<<0xFE, 0xFF, rest::binary>>), do: convert(rest, {:utf16, :big}, :utf8)
  defp utf16_to_utf8(<<0xFF, 0xFE, rest::binary>>), do: convert(rest, {:utf16, :little}, :utf8)
  defp utf16_to_utf8(binary), do: convert(binary, {:utf16, :big}, :utf8)

  defp convert(binary, from, to) do
    case :unicode.characters_to_binary(binary, from, to) do
      result when is_binary(result) -> {:ok, result}
      _error_or_incomplete -> {:error, :charset_conv}
    end
  end
end
