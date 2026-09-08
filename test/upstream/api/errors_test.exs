defmodule Libwbxml.Upstream.API.ErrorsTest do
  # Port of upstream test/api/test_wbxml_errors.c
  use ExUnit.Case, async: true

  alias Libwbxml.Error

  @unknown "Unknown Error Code"

  test "security_test_errors_datetime_without_percent" do
    refute Error.message(:bad_datetime) =~ "%"
  end

  test "test_errors_ok" do
    assert is_binary(Error.message(:ok))
    assert Error.message(:ok) != @unknown
    assert Error.message(0) != @unknown
  end

  test "test_errors_last_item" do
    assert is_binary(Error.message(:xmlparser_output_utf16))
    assert Error.message(:xmlparser_output_utf16) != @unknown

    assert is_binary(Error.message(:charset_not_found))
    assert Error.message(:charset_not_found) != @unknown
  end

  test "test_errors_unknown_error_code" do
    assert Error.message(127) == @unknown
    assert Error.from_code(127) == nil
  end
end
