defmodule Libwbxml.Upstream.API.ConvTest do
  # Port of upstream test/api/test_wbxml_conv.c
  use ExUnit.Case, async: true

  # Upstream: creating a converter through a NULL reference returns
  # WBXML_ERROR_BAD_PARAMETER. In Elixir, bad parameters raise ArgumentError
  # (see README.md); :bad_parameter is kept as a reason atom for parity.
  test "security_test_conv_init_null_reference" do
    assert_raise ArgumentError, ~r/expected wbxml to be a binary/, fn ->
      apply(Libwbxml, :decode, [nil])
    end

    assert_raise ArgumentError, ~r/expected xml to be a string or iodata/, fn ->
      apply(Libwbxml, :encode, [nil])
    end

    assert :bad_parameter in Libwbxml.Error.reasons()
    assert Libwbxml.Error.message(:bad_parameter) == "Bad Parameter"
  end
end
