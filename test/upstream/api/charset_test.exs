defmodule Libwbxml.Upstream.API.CharsetTest do
  # Port of upstream test/api/test_wbxml_charset.c
  use ExUnit.Case, async: true

  alias Libwbxml.Charset

  test "test_charset_existence" do
    for name <- ["UTF-8", "UTF-16", "ISO-8859-1", "US-ASCII"] do
      assert {:ok, mib} = Charset.from_name(name)
      assert {:ok, charset} = Charset.name(mib)
      assert charset == name
    end
  end
end
