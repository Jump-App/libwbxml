defmodule Libwbxml.Upstream.API.BuffersTest do
  # Port of the semantic tests in upstream test/api/test_wbxml_buffers.c.
  # Buffer allocation / mutation tests are skipped (see README.md).
  use ExUnit.Case, async: true

  alias Libwbxml.Base64
  alias Libwbxml.Encoder.Strings

  # Only the wbxml_buffer_append_mb_uint_32 part of test_append is meaningful.
  test "test_append (mb_uint_32 part, adapted)" do
    # |00000000|00000000|00000000|00000000| => 0 => |00000000|
    assert Strings.mb_uint32(0) == <<0>>
    # 0x010001 == 65537 => |10000100|10000000|00000001|
    assert 0x010001 == 65537
    assert Strings.mb_uint32(65537) == <<0x84, 0x80, 0x01>>
  end

  test "test_search (adapted)" do
    # test with empty buffer
    assert Strings.search("", "123") == nil
    assert Strings.search("", "") == 0

    # test with filled buffer
    buf = "test123ABCD"
    assert Strings.search(buf, "3") == 6
    assert Strings.search(buf, "3", 7) == nil

    assert Strings.search(buf, "123", 4) == 4
    assert Strings.search(buf, "123", 5) == nil

    assert Strings.search(buf, "123") == 4
    assert Strings.search(buf, "") == 0

    # search after end
    assert Strings.search(buf, "3", byte_size(buf)) == nil
    assert Strings.search(buf, "123", byte_size(buf)) == nil
  end

  test "test_split_words" do
    # test with null/empty buffer
    assert_raise FunctionClauseError, fn -> apply(Strings, :split_words, [nil]) end
    assert Strings.split_words("") == []
    assert Strings.split_words(" \n\r\v\f\t") == []

    # split several words and verify it
    assert Strings.split_words(" 1\n2\r3\v4\f5\t") == ["1", "2", "3", "4", "5"]
  end

  test "test_conversion_hex" do
    bin = "test image"
    hex = "7465737420696D616765"

    # test convert to hex
    assert Strings.binary_to_hex(bin, :upper) == hex

    # test convert to binary
    assert Strings.hex_to_binary(hex) == bin
  end

  test "test_conversion_base64" do
    bin = "test image\n"
    b64 = "dGVzdCBpbWFnZQo="

    # test convert to base64
    assert Base64.encode(bin) == b64

    # test convert to binary
    assert Base64.decode(b64) == {:ok, bin}
  end

  test "test_shrink_blanks" do
    raw = " \n\t\rtest\n\f\t image\t\v \n"
    fix = " test image "

    assert Strings.shrink_blanks(raw) == fix
  end

  test "test_strip_blanks" do
    raw = " \n\t\f\rtest image\t\v \n"
    fix = "test image"

    assert Strings.strip_blanks(raw) == fix
  end

  test "test_remove_trailing_zeros" do
    raw = <<"test image", 0, 0, 0>>
    fix = "test image"

    assert Strings.remove_trailing_zeros(raw) == fix
  end
end
