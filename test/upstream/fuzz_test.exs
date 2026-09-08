defmodule Libwbxml.Upstream.FuzzCases do
  @moduledoc false
  # Builds the mutation plan for `Libwbxml.Upstream.FuzzTest` at compile time.
  #
  # Inputs:
  #   * the three upstream crash reproducers in test/fixtures/fuzz/
  #   * `<<>>` and `<<1, 2, 3, 4>>`
  #   * every golden `.wbxml`, `.anon.wbxml` and `.nostrtbl.wbxml` in the
  #     manifest, truncated at 1, 2, 3, 5, 8, len/2 and len-1 bytes, plus
  #     `@flips_per_file` single-byte XOR flips at offsets drawn from
  #     `:rand.seed(:exsss, @seed)`.
  #
  # The flips are drawn in one sequential pass over the goldens in manifest
  # order, so the plan is fully deterministic and independent of ExUnit's
  # seed / async scheduling. Only offsets and XOR masks are stored; the file
  # bytes are read at test time.

  alias Libwbxml.TestFixtures, as: Fixtures

  @seed {1, 2, 3}
  @flips_per_file 3
  @truncations [1, 2, 3, 5, 8]

  @doc "Fixed (name, binary) cases that are not derived from goldens."
  def fixed do
    fuzz =
      for path <- Fixtures.fuzz_inputs() do
        {"fuzz/" <> Path.basename(path), File.read!(path)}
      end

    fuzz ++ [{"empty", <<>>}, {"<<1, 2, 3, 4>>", <<1, 2, 3, 4>>}]
  end

  @doc """
  One entry per golden WBXML file:
  `%{name, path, size, truncations: [n], flips: [{offset, xor_mask}]}`.
  """
  def goldens do
    :rand.seed(:exsss, @seed)

    for {key, entry} <- Fixtures.entries(),
        variant <- [:wbxml, :nostrtbl, :anon],
        entry[variant] == :ok do
      path = Fixtures.golden_path(entry, variant)
      size = File.stat!(path).size

      truncations =
        (@truncations ++ [div(size, 2), size - 1])
        |> Enum.filter(&(&1 >= 0 and &1 < size))
        |> Enum.uniq()
        |> Enum.sort()

      flips =
        for _ <- 1..@flips_per_file, size > 0 do
          {:rand.uniform(size) - 1, :rand.uniform(255)}
        end

      %{
        name: "#{key} #{variant}",
        key: key,
        variant: variant,
        path: path,
        size: size,
        truncations: truncations,
        flips: flips
      }
    end
  end

  @doc "Materialises the `{label, binary}` mutations of a golden plan entry."
  def mutations(%{path: path, truncations: truncations, flips: flips}) do
    bin = File.read!(path)

    truncs = for n <- truncations, do: {"truncated to #{n} bytes", binary_part(bin, 0, n)}

    flipped =
      for {offset, mask} <- flips do
        <<prefix::binary-size(^offset), byte, rest::binary>> = bin

        {"byte #{offset} xor 0x#{Integer.to_string(mask, 16)}",
         <<prefix::binary, Bitwise.bxor(byte, mask), rest::binary>>}
      end

    truncs ++ flipped
  end

  @doc """
  Runs `fun.(binary)` in a separate task with a time bound.

  Returns the function's result, `{:raised, exception, stacktrace}`,
  `{:exit, reason}` or `:timeout`; never propagates the failure to the caller.
  """
  def guarded(fun, bin, timeout_ms) do
    task =
      Task.async(fn ->
        try do
          fun.(bin)
        rescue
          e -> {:raised, e, __STACKTRACE__}
        catch
          kind, value -> {:raised, {kind, value}, __STACKTRACE__}
        end
      end)

    case Task.yield(task, timeout_ms) || Task.shutdown(task, :brutal_kill) do
      {:ok, result} -> result
      {:exit, reason} -> {:exit, reason}
      nil -> :timeout
    end
  end
end

defmodule Libwbxml.Upstream.FuzzTest do
  @timeout_ms 5_000

  @moduledoc """
  Robustness contract for `Libwbxml.decode/1` (port of upstream `test/fuzz`):
  for any input, decoding returns `{:ok, _}` or `{:error, _}`, never raises,
  exits or hangs, within `#{@timeout_ms}` ms per input.

  `decode/1` uses the default options, i.e. the forced `:activesync` language.

  One test per golden WBXML file, looping over its truncations and byte flips
  (see `Libwbxml.Upstream.FuzzCases`), plus one test per fixed input. All
  tests run by default; the module is fast (a few seconds in total).

      mix test test/upstream/fuzz_test.exs
      mix test test/upstream/fuzz_test.exs --only fuzz_fixed
  """

  use ExUnit.Case, async: true

  alias Libwbxml.Upstream.FuzzCases

  @moduletag :fuzz
  @moduletag timeout: 60_000

  for {name, bin} <- FuzzCases.fixed() do
    @tag :fuzz_fixed
    test "decode/1 survives #{name}" do
      check_contract(unquote(name), unquote(bin))
    end
  end

  for plan <- FuzzCases.goldens() do
    @tag :fuzz_golden
    @tag String.to_atom(Libwbxml.TestFixtures.dir(plan.key) || "project")
    @tag fixture: plan.key, variant: plan.variant
    test "decode/1 survives mutations of #{plan.name}" do
      plan = unquote(Macro.escape(plan))

      for {label, bin} <- FuzzCases.mutations(plan) do
        check_contract("#{plan.name} #{label}", bin)
      end
    end
  end

  defp check_contract(label, bin) do
    case FuzzCases.guarded(&Libwbxml.decode/1, bin, @timeout_ms) do
      {:ok, _} ->
        :ok

      {:error, _} ->
        :ok

      {:raised, exception, stacktrace} ->
        flunk(
          "#{label}: decode/1 raised #{Exception.format(:error, exception, stacktrace)}\n" <>
            "input: #{inspect(bin, limit: 64)}"
        )

      {:exit, reason} ->
        flunk("#{label}: decode/1 exited: #{inspect(reason)}\ninput: #{inspect(bin, limit: 64)}")

      :timeout ->
        flunk("#{label}: decode/1 did not return within #{@timeout_ms} ms")

      other ->
        flunk(
          "#{label}: decode/1 returned #{inspect(other, limit: 20)}, expected {:ok, _} | {:error, _}"
        )
    end
  end
end
