defmodule Libwbxml.Upstream.API.Base64Test do
  # Port of upstream test/api/test_wbxml_base64.c
  use ExUnit.Case, async: true

  alias Libwbxml.Base64

  test "test_encode" do
    # verify empty strings: upstream returns NULL for NULL / zero-length input;
    # the port returns "" and leaves the :b64_enc error to callers.
    assert Base64.encode("") == ""

    # encode a string
    result = Base64.encode("test")
    assert byte_size(result) == 8
    assert result == "dGVzdA=="
  end

  test "test_decode" do
    # verify empty strings (NULL / zero-length input decodes to <= 0 bytes)
    assert Base64.decode("") == {:error, :b64_dec}
    assert Base64.decode_raw("") == ""

    # decode a string
    assert Base64.decode("dGVzdA==") == {:ok, "test"}
    assert Base64.decode_raw("dGVzdA==") == "test"
  end

  test "test_encode_and_decode" do
    enc = Base64.encode("test")
    assert Base64.decode(enc) == {:ok, "test"}
  end
end
