defmodule Libwbxml.Base64Test do
  use ExUnit.Case, async: true

  alias Libwbxml.Base64

  doctest Libwbxml.Base64

  # Expected values were produced by upstream's wbxml_buffer_decode_base64 /
  # wbxml_base64_decode(buf, -1, ...) / wbxml_base64_encode.

  describe "encode/1" do
    test "standard alphabet with padding" do
      assert Base64.encode(<<0x74>>) == "dA=="
      assert Base64.encode(<<0x74, 0x65>>) == "dGU="
      assert Base64.encode(<<0x74, 0x65, 0x73>>) == "dGVz"
      assert Base64.encode(<<0xFF, 0xFF, 0xFF>>) == "////"
      assert Base64.encode(<<0xFB, 0xFF>>) == "+/8="
      assert Base64.encode(<<0>>) == "AA=="
    end
  end

  describe "decode/1 (wbxml_buffer_decode_base64)" do
    test "strips blanks anywhere before decoding" do
      assert Base64.decode("dGVz dA==") == {:ok, "test"}
      assert Base64.decode("dGVz\ndA==") == {:ok, "test"}
      assert Base64.decode("  dGVz\r\n\tdA==\n") == {:ok, "test"}
    end

    test "accepts missing or short padding" do
      assert Base64.decode("dGVzdA") == {:ok, "test"}
      assert Base64.decode("dGVzdA=") == {:ok, "test"}
      assert Base64.decode("dGVzd") == {:ok, "tes"}
      assert Base64.decode("AA") == {:ok, <<0>>}
      assert Base64.decode("AAA") == {:ok, <<0, 0>>}
      assert Base64.decode("AAAAA") == {:ok, <<0, 0, 0>>}
      assert Base64.decode("AAAAAA") == {:ok, <<0, 0, 0, 0>>}
      assert Base64.decode("AAAAAAA") == {:ok, <<0, 0, 0, 0, 0>>}
    end

    test "ignores leftover bits and everything after the first invalid byte" do
      assert Base64.decode("dGVzdB==") == {:ok, "test"}
      assert Base64.decode("dGVz*dA==") == {:ok, "tes"}
      assert Base64.decode("dGVzdA==garbage") == {:ok, "test"}
      assert Base64.decode("dGVzdA==dGVzdA==") == {:ok, "test"}
      assert Base64.decode("dGVzdA=dGVzdA==") == {:ok, "test"}
    end

    test "fails only when nothing decodes" do
      assert Base64.decode("") == {:error, :b64_dec}
      assert Base64.decode("d") == {:error, :b64_dec}
      assert Base64.decode("====") == {:error, :b64_dec}
      assert Base64.decode("*") == {:error, :b64_dec}
      assert Base64.decode(" \n") == {:error, :b64_dec}
    end

    test "does not accept the URL-safe alphabet" do
      assert Base64.decode("-_") == {:error, :b64_dec}
    end
  end

  describe "decode_raw/1 (wbxml_base64_decode)" do
    test "stops at blanks and never fails" do
      assert Base64.decode_raw("dGVzdA==") == "test"
      assert Base64.decode_raw("dGVz dA==") == "tes"
      assert Base64.decode_raw("dGVz*dA==") == "tes"
      assert Base64.decode_raw("dGVzd") == "tes"
      assert Base64.decode_raw("d") == ""
      assert Base64.decode_raw("") == ""
    end
  end
end
