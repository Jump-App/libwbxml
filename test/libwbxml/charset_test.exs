defmodule Libwbxml.CharsetTest do
  use ExUnit.Case, async: true

  alias Libwbxml.Charset

  doctest Libwbxml.Charset

  test "the table has upstream's 15 entries with their MIBenum values" do
    assert length(Charset.entries()) == 15
    assert Charset.from_name("US-ASCII") == {:ok, 3}
    assert Charset.from_name("ISO-8859-1") == {:ok, 4}
    assert Charset.from_name("Shift_JIS") == {:ok, 17}
    assert Charset.from_name("UTF-8") == {:ok, 106}
    assert Charset.from_name("ISO-10646-UCS-2") == {:ok, 1000}
    assert Charset.from_name("UTF-16") == {:ok, 1015}
    assert Charset.from_name("Big5") == {:ok, 2026}
    assert Charset.utf_8() == 106
    assert Charset.us_ascii() == 3
    assert Charset.unknown() == 0
  end

  test "names are matched case-insensitively and round-trip" do
    for {name, mib} <- Charset.entries() do
      assert Charset.from_name(String.downcase(name)) == {:ok, mib}
      assert Charset.from_name(String.upcase(name)) == {:ok, mib}
      assert Charset.name(mib) == {:ok, name}
    end

    assert Charset.from_name("") == :error
    assert Charset.name(0) == :error
  end

  describe "to_utf8/2 and from_utf8/2" do
    test "US-ASCII and UTF-8 pass through without validation" do
      high = <<"caf", 0xE9, 0xFF>>

      for mib <- [Charset.us_ascii(), Charset.utf_8()] do
        assert Charset.to_utf8(high, mib) == {:ok, high}
        assert Charset.from_utf8(high, mib) == {:ok, high}
      end
    end

    test "ISO-8859-1" do
      assert Charset.to_utf8(<<"caf", 0xE9>>, 4) == {:ok, "café"}
      assert Charset.from_utf8("café", 4) == {:ok, <<"caf", 0xE9>>}
      assert Charset.from_utf8("€", 4) == {:error, :charset_conv}
    end

    test "UTF-16 honours a BOM on input and writes big-endian without one" do
      assert Charset.to_utf8(<<0, ?a, 0, ?b>>, 1015) == {:ok, "ab"}
      assert Charset.to_utf8(<<0xFE, 0xFF, 0, ?a>>, 1015) == {:ok, "a"}
      assert Charset.to_utf8(<<0xFF, 0xFE, ?a, 0>>, 1015) == {:ok, "a"}
      assert Charset.from_utf8("ab", 1015) == {:ok, <<0, ?a, 0, ?b>>}
      assert Charset.to_utf8(<<0, ?a, 0>>, 1015) == {:error, :charset_conv}
    end

    test "UCS-2 is treated as UTF-16 big-endian" do
      assert Charset.to_utf8(<<0x00, 0xE9>>, 1000) == {:ok, "é"}
      assert Charset.from_utf8("é", 1000) == {:ok, <<0x00, 0xE9>>}
    end

    test "every other charset is not convertible, as in the no-iconv build" do
      for mib <- [5, 12, 17, 2026, 0, 42] do
        assert Charset.to_utf8("x", mib) == {:error, :no_charset_conv}
        assert Charset.from_utf8("x", mib) == {:error, :no_charset_conv}
      end
    end
  end

  describe "split_terminated/2" do
    test "single-byte terminator" do
      assert Charset.split_terminated(<<0, "rest">>, 106) == {:ok, "", "rest"}
      assert Charset.split_terminated(<<"abc", 0>>, 3) == {:ok, "abc", ""}
      assert Charset.split_terminated("abc", 106) == {:error, :charset_str_len}
      assert Charset.split_terminated("", 106) == {:error, :charset_str_len}
    end

    test "two-byte terminator on 2-byte boundaries" do
      assert Charset.split_terminated(<<0, ?a, 0, ?b, 0, 0, ?x>>, 1015) ==
               {:ok, <<0, ?a, 0, ?b>>, "x"}

      assert Charset.split_terminated(<<0, 0>>, 1000) == {:ok, "", ""}
      # a 0,0 pair straddling a boundary is not a terminator
      assert Charset.split_terminated(<<?a, 0, 0, ?b>>, 1015) == {:error, :charset_str_len}
      assert Charset.split_terminated(<<?a, 0, 0>>, 1015) == {:error, :charset_str_len}
      assert Charset.split_terminated(<<>>, 1015) == {:error, :charset_str_len}
    end

    test "terminator_size/1" do
      assert Charset.terminator_size(1015) == 2
      assert Charset.terminator_size(1000) == 2
      assert Charset.terminator_size(106) == 1
      assert Charset.terminator_size(4) == 1
    end
  end
end
