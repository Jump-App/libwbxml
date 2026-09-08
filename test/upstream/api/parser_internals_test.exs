defmodule Libwbxml.Upstream.API.ParserInternalsTest do
  # Port of upstream test/api/test_wbxml_parser_internals.c
  use ExUnit.Case, async: true

  alias Libwbxml.Opaque

  # This test case verifies the standard compliance.
  # The used timestamp is exactly the example from the OMA specification.
  # 2002-04-16T06:40:00Z
  # 0010 0000 0000 0010 => 2 0 0 2
  # 0000 0100           => 0 4
  # 0001 0110           => 1 6
  # 0000 0110           => 0 6
  # 0100 0000           => 4 0
  # 0000 0000           => 0 0 (not encoded - omitted)
  test "test_parser_decode_datetime" do
    opaque = <<0x20, 0x02, 0x04, 0x16, 0x06, 0x40, 0x12>>

    # test timestamp including seconds
    assert Opaque.decode_datetime(binary_part(opaque, 0, 7)) == {:ok, "2002-04-16T06:40:12Z"}

    # test timestamp including minutes - OMA example
    assert Opaque.decode_datetime(binary_part(opaque, 0, 6)) == {:ok, "2002-04-16T06:40:00Z"}

    # test timestamp including hours
    assert Opaque.decode_datetime(binary_part(opaque, 0, 5)) == {:ok, "2002-04-16T06:00:00Z"}

    # test timestamp including date
    assert Opaque.decode_datetime(binary_part(opaque, 0, 4)) == {:ok, "2002-04-16T00:00:00Z"}

    # test incomplete timestamp => ERROR
    assert Opaque.decode_datetime(binary_part(opaque, 0, 3)) == {:error, :bad_datetime}

    # test NULL timestamp => ERROR (WBXML_ERROR_INTERNAL upstream)
    assert_raise FunctionClauseError, fn -> apply(Opaque, :decode_datetime, [nil]) end
  end
end
