defmodule Libwbxml.GoldenDiff do
  @moduledoc """
  Byte-exact comparison helpers for the golden tests
  (`test/upstream/golden_test.exs`).

  `explain/3` renders the first differing byte offset plus a hex and a
  printable excerpt of both sides around it, which is far more useful than
  ExUnit's default diff when the operands are multi-kilobyte binaries.
  """

  @context 16

  @doc "Offset of the first byte where `a` and `b` differ, or `:equal`."
  @spec first_mismatch(binary(), binary()) :: non_neg_integer() | :equal
  def first_mismatch(a, b) when is_binary(a) and is_binary(b), do: first_mismatch(a, b, 0)

  defp first_mismatch(<<x, ra::binary>>, <<x, rb::binary>>, i), do: first_mismatch(ra, rb, i + 1)
  defp first_mismatch(<<>>, <<>>, _i), do: :equal
  defp first_mismatch(_, _, i), do: i

  @doc """
  Human-readable explanation of how `actual` differs from `expected`.

  Returns `nil` when they are byte-identical. `label` names the golden file.
  """
  @spec explain(String.t(), binary(), binary()) :: String.t() | nil
  def explain(label, expected, actual) when is_binary(expected) and is_binary(actual) do
    case first_mismatch(expected, actual) do
      :equal ->
        nil

      offset ->
        """
        golden mismatch: #{label}
          expected #{byte_size(expected)} bytes, got #{byte_size(actual)} bytes
          first difference at byte offset #{offset} (0x#{Integer.to_string(offset, 16)})
          expected: #{excerpt(expected, offset)}
          actual:   #{excerpt(actual, offset)}
        """
    end
  end

  def explain(label, expected, actual) do
    "golden mismatch: #{label}\n  expected a binary, got: #{inspect(actual, limit: 40)}" <>
      if(is_binary(expected), do: "", else: "\n  (expected is not a binary either)")
  end

  @doc "Hex + printable excerpt of `bin` around `offset` (`#{@context}` bytes each side)."
  @spec excerpt(binary(), non_neg_integer()) :: String.t()
  def excerpt(bin, offset) do
    start = max(offset - @context, 0)
    len = min(byte_size(bin) - start, 2 * @context + 1)

    if len <= 0 do
      "<end of data at #{byte_size(bin)}>"
    else
      slice = binary_part(bin, start, len)
      marker = offset - start

      hex =
        slice
        |> :binary.bin_to_list()
        |> Enum.with_index()
        |> Enum.map_join(" ", fn {byte, i} ->
          h = byte |> Integer.to_string(16) |> String.pad_leading(2, "0")
          if i == marker, do: "[#{h}]", else: h
        end)

      "@#{start}: #{hex}  |#{printable(slice)}|"
    end
  end

  defp printable(bin) do
    for <<byte <- bin>>, into: "" do
      if byte in 0x20..0x7E, do: <<byte>>, else: "."
    end
  end
end
