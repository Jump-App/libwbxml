defmodule Libwbxml.Base64 do
  @moduledoc """
  Base64 with upstream libwbxml's exact tolerance rules.

  Port of `wbxml_base64.c` (an APR derivative) and of the
  `wbxml_buffer_{encode,decode}_base64` wrappers in `wbxml_buffers.c`
  (libwbxml 0.11.10).

  ## Encoding

  `encode/1` is standard base64 (RFC 4648 alphabet, `=` padding, no line
  breaks), identical to `Base.encode64/1`. Upstream's `wbxml_base64_encode`
  returns `NULL` for empty input, which `wbxml_buffer_encode_base64` (the
  entry point the XML writer uses for binary/opaque content) reports as
  `WBXML_ERROR_B64_ENC`; `encode/1` returns `""` for empty input and leaves
  that error to the caller.

  ## Decoding

  Upstream's decoder is deliberately lax. `wbxml_base64_decode` takes the
  longest prefix of the input made only of alphabet characters
  (`A-Z a-z 0-9 + /`) and decodes that, ignoring everything from the first
  other byte onwards: `=` padding, whitespace, garbage, or a second base64
  block. Within the prefix:

  * complete 4-character groups decode to 3 bytes;
  * a trailing group of 2 or 3 characters decodes to 1 or 2 bytes (missing
    padding is fine) and the leftover low bits are ignored, not validated;
  * a trailing single character is ignored;
  * the URL-safe alphabet (`-` `_`) is *not* accepted.

  Two entry points exist upstream and both are exposed:

  * `decode/1` mirrors `wbxml_buffer_decode_base64`, used by the XML reader
    for binary tags (ActiveSync / AirSync base64 content, OTA icons): it first
    strips every blank byte (space, `\\t`, `\\n`, `\\v`, `\\f`, `\\r`) so
    base64 spread over indented lines decodes as a whole, then decodes as
    above and fails with `{:error, :b64_dec}` only if that yields **zero**
    bytes (empty input, or nothing decodable before the first invalid byte).
  * `decode_raw/1` mirrors `wbxml_base64_decode(buf, -1, …)`, used by the
    encoder for DRMREL `ds:KeyValue` and OTA Nokia icons: no blank stripping
    (so whitespace terminates the prefix) and it never fails — an
    undecodable input yields `""`.

  Examples:

      iex> Libwbxml.Base64.decode("dGVz\\n  dA==")
      {:ok, "test"}
      iex> Libwbxml.Base64.decode("dGVzd")
      {:ok, "tes"}
      iex> Libwbxml.Base64.decode("d")
      {:error, :b64_dec}
      iex> Libwbxml.Base64.decode_raw("dGVz dA==")
      "tes"
  """

  alias Libwbxml.Encoder.Strings

  @doc """
  Encodes `binary` as base64 (`wbxml_base64_encode`). Returns `""` for empty
  input; see the module documentation.

      iex> Libwbxml.Base64.encode("test")
      "dGVzdA=="
  """
  @spec encode(binary()) :: binary()
  def encode(binary) when is_binary(binary), do: Base.encode64(binary)

  @doc """
  Decodes base64 the way `wbxml_buffer_decode_base64` does: blank bytes are
  removed first, then the longest alphabet prefix is decoded. Fails with
  `{:error, :b64_dec}` when nothing decodes.
  """
  @spec decode(binary()) :: {:ok, binary()} | {:error, :b64_dec}
  def decode(binary) when is_binary(binary) do
    case binary |> Strings.remove_blanks() |> decode_raw() do
      <<>> -> {:error, :b64_dec}
      bytes -> {:ok, bytes}
    end
  end

  @doc """
  Decodes the longest alphabet-only prefix of `binary` exactly as
  `wbxml_base64_decode` does, without stripping blanks and without failing.
  """
  @spec decode_raw(binary()) :: binary()
  def decode_raw(binary) when is_binary(binary) do
    bits = sextets(binary, <<>>)
    bytes = div(bit_size(bits), 8)
    <<decoded::binary-size(^bytes), _ignored_low_bits::bits>> = bits
    decoded
  end

  # Accumulate 6-bit values until the first byte outside the alphabet.
  defp sextets(<<byte, rest::binary>>, acc) do
    case sextet(byte) do
      nil -> acc
      value -> sextets(rest, <<acc::bits, value::6>>)
    end
  end

  defp sextets(<<>>, acc), do: acc

  defp sextet(byte) when byte in ?A..?Z, do: byte - ?A
  defp sextet(byte) when byte in ?a..?z, do: byte - ?a + 26
  defp sextet(byte) when byte in ?0..?9, do: byte - ?0 + 52
  defp sextet(?+), do: 62
  defp sextet(?/), do: 63
  defp sextet(_byte), do: nil
end
