defmodule Libwbxml.Encoder.Strings do
  @moduledoc """
  Byte-string helpers ported from upstream `wbxml_buffers.c` (libwbxml
  0.11.10), limited to the functions whose *semantics* the encoder and the
  opaque codecs depend on. C buffer plumbing (create/append/insert/delete)
  has no counterpart; Elixir binaries replace it.

  ## What counts as blank

  Upstream uses C's `isspace()` in the "C" locale on unsigned bytes, so a
  blank is exactly one of the six bytes space, `\\t`, `\\n`, `\\v` (0x0B),
  `\\f` (0x0C) and `\\r`. Bytes >= 0x80 (e.g. UTF-8 encoded U+00A0) are never
  blank.

  ## Reproduced upstream quirks

  * `shrink_blanks/1` is an in-place loop with an off-by-one: a blank followed
    by **exactly one** more blank keeps both bytes (the second one verbatim,
    not normalised to a space); a blank followed by two or more blanks
    collapses to a single space. See the function doc.
  * `hex_to_binary/1` maps any non-hex byte to the nibble `0` and drops a
    trailing odd nibble.
  """

  import Bitwise

  @blanks [?\s, ?\t, ?\n, ?\v, ?\f, ?\r]

  defguardp is_blank(byte) when byte in @blanks

  @doc """
  True for the six C-locale `isspace()` bytes.
  """
  @spec blank?(byte()) :: boolean()
  def blank?(byte) when is_blank(byte), do: true
  def blank?(byte) when is_integer(byte), do: false

  @doc """
  True when every byte is blank (`wbxml_buffer_contains_only_whitespaces`).
  The empty binary is only-whitespace.

      iex> Libwbxml.Encoder.Strings.only_whitespace?(" \\t\\n")
      true
      iex> Libwbxml.Encoder.Strings.only_whitespace?("")
      true
      iex> Libwbxml.Encoder.Strings.only_whitespace?(" a ")
      false
  """
  @spec only_whitespace?(binary()) :: boolean()
  def only_whitespace?(<<byte, rest::binary>>) when is_blank(byte), do: only_whitespace?(rest)
  def only_whitespace?(<<>>), do: true
  def only_whitespace?(<<_, _::binary>>), do: false

  @doc """
  Removes leading and trailing blanks (`wbxml_buffer_strip_blanks`).

      iex> Libwbxml.Encoder.Strings.strip_blanks(" \\n\\t\\f\\rtest image\\t\\v \\n")
      "test image"
  """
  @spec strip_blanks(binary()) :: binary()
  def strip_blanks(binary) when is_binary(binary) do
    binary |> strip_leading() |> strip_trailing()
  end

  defp strip_leading(<<byte, rest::binary>>) when is_blank(byte), do: strip_leading(rest)
  defp strip_leading(binary), do: binary

  defp strip_trailing(<<>>), do: <<>>

  defp strip_trailing(binary) do
    prefix_size = byte_size(binary) - 1

    case binary do
      <<prefix::binary-size(^prefix_size), byte>> when is_blank(byte) -> strip_trailing(prefix)
      _ -> binary
    end
  end

  @doc """
  Removes every blank byte (`wbxml_buffer_no_spaces`). Used by
  `Libwbxml.Base64.decode/1`.

      iex> Libwbxml.Encoder.Strings.remove_blanks("dG Vz\\ndA==")
      "dGVzdA=="
  """
  @spec remove_blanks(binary()) :: binary()
  def remove_blanks(binary) when is_binary(binary) do
    for <<byte <- binary>>, not blank?(byte), into: <<>>, do: <<byte>>
  end

  @doc """
  Collapses runs of blanks (`wbxml_buffer_shrink_blanks`), faithfully
  including upstream's off-by-one.

  Upstream walks the buffer once. At each blank byte it replaces that byte
  with a space, counts the blanks that follow, and deletes them only if there
  are **more than one**; it then skips past the byte after the run. The
  observable rules are therefore:

  * a lone blank becomes a space;
  * a run of exactly two blanks becomes a space followed by the second byte
    **unchanged** (`"a\\n\\tb"` -> `"a \\tb"`, `"a  b"` -> `"a  b"`);
  * a run of three or more blanks becomes a single space;
  * leading and trailing runs are treated the same way (they are not
    removed; use `strip_blanks/1` for that).

      iex> Libwbxml.Encoder.Strings.shrink_blanks(" \\n\\t\\rtest\\n\\f\\t image\\t\\v \\n")
      " test image "
      iex> Libwbxml.Encoder.Strings.shrink_blanks("a   b    c")
      "a b c"
      iex> Libwbxml.Encoder.Strings.shrink_blanks("a  b")
      "a  b"
  """
  @spec shrink_blanks(binary()) :: binary()
  def shrink_blanks(binary) when is_binary(binary), do: do_shrink(binary, [])

  defp do_shrink(<<byte, rest::binary>>, acc) when is_blank(byte) do
    {run, rest} = take_blanks(rest, <<>>)

    acc =
      case byte_size(run) do
        # `j - i > 1` is false: the single following blank survives as-is.
        1 -> [run, ?\s | acc]
        # 0 following blanks: nothing to delete; >= 2: all of them deleted.
        _ -> [?\s | acc]
      end

    do_shrink(rest, acc)
  end

  defp do_shrink(<<byte, rest::binary>>, acc), do: do_shrink(rest, [byte | acc])
  defp do_shrink(<<>>, acc), do: acc |> Enum.reverse() |> IO.iodata_to_binary()

  defp take_blanks(<<byte, rest::binary>>, run) when is_blank(byte),
    do: take_blanks(rest, <<run::binary, byte>>)

  defp take_blanks(rest, run), do: {run, rest}

  @doc """
  Splits on runs of blanks, dropping empty words (`wbxml_buffer_split_words`).

      iex> Libwbxml.Encoder.Strings.split_words(" 1\\n2\\r3\\v4\\f5\\t")
      ["1", "2", "3", "4", "5"]
      iex> Libwbxml.Encoder.Strings.split_words(" \\n\\r\\v\\f\\t")
      []
  """
  @spec split_words(binary()) :: [binary()]
  def split_words(binary) when is_binary(binary) do
    binary
    |> :binary.split(Enum.map(@blanks, &<<&1>>), [:global, :trim_all])
  end

  @doc """
  Decodes a hex string to bytes (`wbxml_buffer_hex_to_binary`).

  Every byte is first mapped to a nibble: `0-9`, `a-f` and `A-F` as expected,
  and **any other byte to 0** (upstream does not report an error). Nibbles
  are then paired; a trailing unpaired nibble is dropped.

      iex> Libwbxml.Encoder.Strings.hex_to_binary("7465737420696D616765")
      "test image"
      iex> Libwbxml.Encoder.Strings.hex_to_binary("7G1")
      <<0x70>>
  """
  @spec hex_to_binary(binary()) :: binary()
  def hex_to_binary(binary) when is_binary(binary) do
    for <<hi, lo <- binary>>, into: <<>>, do: <<nibble(hi) <<< 4 ||| nibble(lo)>>
  end

  defp nibble(byte) when byte in ?0..?9, do: byte - ?0
  defp nibble(byte) when byte in ?a..?f, do: byte - ?a + 10
  defp nibble(byte) when byte in ?A..?F, do: byte - ?A + 10
  defp nibble(_byte), do: 0

  @doc """
  Encodes bytes as hex (`wbxml_buffer_binary_to_hex`), upper-case by default
  as every upstream caller requests.

      iex> Libwbxml.Encoder.Strings.binary_to_hex("test image")
      "7465737420696D616765"
      iex> Libwbxml.Encoder.Strings.binary_to_hex(<<0xAB>>, :lower)
      "ab"
  """
  @spec binary_to_hex(binary(), :upper | :lower) :: binary()
  def binary_to_hex(binary, letter_case \\ :upper) when is_binary(binary) do
    Base.encode16(binary, case: letter_case)
  end

  @doc """
  Removes trailing `0` bytes (`wbxml_buffer_remove_trailing_zeros`).

      iex> Libwbxml.Encoder.Strings.remove_trailing_zeros(<<"test image", 0, 0, 0>>)
      "test image"
      iex> Libwbxml.Encoder.Strings.remove_trailing_zeros(<<0, ?t, 0>>)
      <<0, ?t>>
  """
  @spec remove_trailing_zeros(binary()) :: binary()
  def remove_trailing_zeros(<<>>), do: <<>>

  def remove_trailing_zeros(binary) when is_binary(binary) do
    prefix_size = byte_size(binary) - 1

    case binary do
      <<prefix::binary-size(^prefix_size), 0>> -> remove_trailing_zeros(prefix)
      _ -> binary
    end
  end

  @doc """
  Position of the first occurrence of `needle` in `haystack` at or after
  `from` (`wbxml_buffer_search` / `wbxml_buffer_search_cstr`), or `nil`.

  As upstream, an empty needle is always found at position `0`, whatever
  `from` is.

      iex> Libwbxml.Encoder.Strings.search("test123ABCD", "123")
      4
      iex> Libwbxml.Encoder.Strings.search("test123ABCD", "123", 5)
      nil
      iex> Libwbxml.Encoder.Strings.search("abc", "")
      0
  """
  @spec search(binary(), binary(), non_neg_integer()) :: non_neg_integer() | nil
  def search(haystack, needle, from \\ 0)

  def search(_haystack, <<>>, _from), do: 0

  def search(haystack, needle, from) when is_binary(haystack) and is_binary(needle) do
    if from < byte_size(haystack) do
      case :binary.match(haystack, needle, scope: {from, byte_size(haystack) - from}) do
        {pos, _len} -> pos
        :nomatch -> nil
      end
    else
      nil
    end
  end

  @doc """
  Encodes a non-negative integer as a WBXML multi-byte integer
  (`wbxml_buffer_append_mb_uint_32`): big-endian groups of 7 bits, every
  byte but the last with the high bit set.

      iex> Libwbxml.Encoder.Strings.mb_uint32(0)
      <<0>>
      iex> Libwbxml.Encoder.Strings.mb_uint32(65537)
      <<0x84, 0x80, 0x01>>
  """
  @spec mb_uint32(non_neg_integer()) :: binary()
  def mb_uint32(value) when is_integer(value) and value >= 0 do
    mb_uint32(value >>> 7, <<value &&& 0x7F>>)
  end

  defp mb_uint32(0, acc), do: acc

  defp mb_uint32(value, acc),
    do: mb_uint32(value >>> 7, <<0x80 ||| (value &&& 0x7F), acc::binary>>)
end
