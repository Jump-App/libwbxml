defmodule Libwbxml.Encoder.StringsTest do
  use ExUnit.Case, async: true

  alias Libwbxml.Encoder.Strings

  doctest Libwbxml.Encoder.Strings

  # Expected values were produced by the upstream wbxml_buffer_* functions.

  test "blank?/1 is exactly C-locale isspace on bytes" do
    for byte <- [?\s, ?\t, ?\n, ?\v, ?\f, ?\r], do: assert(Strings.blank?(byte))
    for byte <- [?a, 0, 0x85, 0xA0, 0xC2], do: refute(Strings.blank?(byte))
  end

  test "only_whitespace?/1" do
    assert Strings.only_whitespace?("")
    assert Strings.only_whitespace?(" \t\n\v\f\r")
    refute Strings.only_whitespace?("a")
    refute Strings.only_whitespace?(" a ")
    refute Strings.only_whitespace?(<<0xC2, 0xA0>>)
  end

  describe "shrink_blanks/1" do
    test "reproduces upstream's off-by-one on two-blank runs" do
      assert Strings.shrink_blanks("a  b") == "a  b"
      assert Strings.shrink_blanks("a\n\tb") == "a \tb"
      assert Strings.shrink_blanks("a \tb") == "a \tb"
      assert Strings.shrink_blanks("a\t b") == "a  b"
      assert Strings.shrink_blanks(" \ta") == " \ta"
      assert Strings.shrink_blanks("\t\ta") == " \ta"
      assert Strings.shrink_blanks("a\t\t") == "a \t"
    end

    test "collapses runs of three or more to one space" do
      assert Strings.shrink_blanks("a\n\t\tb") == "a b"
      assert Strings.shrink_blanks("\t\t\ta") == " a"
      assert Strings.shrink_blanks("a\t\t\t") == "a "
      assert Strings.shrink_blanks("a   b    c") == "a b c"
    end

    test "normalises lone blanks to a space and keeps the rest" do
      assert Strings.shrink_blanks("\ta") == " a"
      assert Strings.shrink_blanks("a\n") == "a "
      assert Strings.shrink_blanks("\v") == " "
      assert Strings.shrink_blanks("a b") == "a b"
      assert Strings.shrink_blanks("") == ""
      assert Strings.shrink_blanks("  ") == "  "
      assert Strings.shrink_blanks("\n\na") == " \na"
    end
  end

  test "strip_blanks/1" do
    assert Strings.strip_blanks("   ") == ""
    assert Strings.strip_blanks("") == ""
    assert Strings.strip_blanks("a") == "a"
    assert Strings.strip_blanks(" a") == "a"
    assert Strings.strip_blanks("a ") == "a"
    assert Strings.strip_blanks("\v") == ""
  end

  test "remove_blanks/1" do
    assert Strings.remove_blanks(" a\tb\nc\r\v\f") == "abc"
    assert Strings.remove_blanks("") == ""
  end

  test "split_words/1" do
    assert Strings.split_words("ab cd") == ["ab", "cd"]
    assert Strings.split_words("a") == ["a"]
  end

  test "hex_to_binary/1 maps non-hex bytes to 0 and drops an odd nibble" do
    assert Strings.hex_to_binary("746") == <<0x74>>
    assert Strings.hex_to_binary("7G") == <<0x70>>
    assert Strings.hex_to_binary("zz") == <<0>>
    assert Strings.hex_to_binary("G1") == <<0x01>>
    assert Strings.hex_to_binary("0a0A") == <<0x0A, 0x0A>>
    assert Strings.hex_to_binary("") == <<>>
  end

  test "binary_to_hex/2" do
    assert Strings.binary_to_hex("") == ""
    assert Strings.binary_to_hex(<<0, 0xFF>>) == "00FF"
    assert Strings.binary_to_hex(<<0, 0xFF>>, :lower) == "00ff"
  end

  test "remove_trailing_zeros/1" do
    assert Strings.remove_trailing_zeros(<<0, 0>>) == <<>>
    assert Strings.remove_trailing_zeros(<<>>) == <<>>
    assert Strings.remove_trailing_zeros(<<0x74, 0>>) == <<0x74>>
    assert Strings.remove_trailing_zeros(<<0, 0x74, 0>>) == <<0, 0x74>>
  end

  test "mb_uint32/1" do
    assert Strings.mb_uint32(1) == <<0x01>>
    assert Strings.mb_uint32(127) == <<0x7F>>
    assert Strings.mb_uint32(128) == <<0x81, 0x00>>
    assert Strings.mb_uint32(16383) == <<0xFF, 0x7F>>
    assert Strings.mb_uint32(16384) == <<0x81, 0x80, 0x00>>
    assert Strings.mb_uint32(4_294_967_295) == <<0x8F, 0xFF, 0xFF, 0xFF, 0x7F>>
  end
end
