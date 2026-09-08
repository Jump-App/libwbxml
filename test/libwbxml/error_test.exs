defmodule Libwbxml.ErrorTest do
  use ExUnit.Case, async: true

  alias Libwbxml.Error

  doctest Libwbxml.Error

  # Upstream wbxml_errors.h, in enum order.
  @appendix_b ~w(
    attr_table_undefined bad_datetime bad_parameter internal
    lang_table_undefined not_enough_memory not_implemented
    tag_table_undefined b64_enc b64_dec wv_datetime_format
    no_charset_conv charset_str_len charset_unknown charset_conv_init
    charset_conv charset_not_found attr_value_table_undefined
    bad_literal_index bad_null_terminated_string_in_string_table
    bad_opaque_length empty_wbxml end_of_buffer entity_code_overflow
    ext_value_table_undefined invalid_strtbl_index
    literal_not_null_terminated_in_string_table
    not_null_terminated_inline_string null_parser null_string_table
    string_expected strtbl_length unknown_attr unknown_attr_value
    unknown_extension_token unknown_extension_value unknown_public_id
    unknown_tag unvalid_mbuint32 wv_integer_overflow encoder_append_data
    strtbl_disabled unknown_xml_language xml_node_not_allowed
    xml_null_attr_name xml_parsing_failed xml_devinf_conv_failed
    no_xmlparser xmlparser_output_utf16 invalid_unicode
  )a

  test "reasons/0 lists every WBXML_ERROR_* value in enum order" do
    assert Error.reasons() == @appendix_b
    assert length(Error.reasons()) == 50
    refute :ok in Error.reasons()
    refute :not_encoded in Error.reasons()
  end

  test "every reason has an upstream message and a unique code" do
    for reason <- Error.reasons() do
      message = Error.message(reason)
      assert is_binary(message) and message != "Unknown Error Code", inspect(reason)
      code = Error.code(reason)
      assert Error.from_code(code) == reason
      assert Error.message(code) == message
      assert Error.from_message(message) == reason
    end

    assert Error.reasons() |> Enum.map(&Error.code/1) |> Enum.uniq() |> length() == 50
  end

  test "codes match wbxml_errors.h" do
    assert Error.code(:ok) == 0
    assert Error.code(:not_encoded) == 1
    assert Error.code(:attr_table_undefined) == 10
    assert Error.code(:wv_datetime_format) == 20
    assert Error.code(:no_charset_conv) == 30
    assert Error.code(:charset_not_found) == 35
    assert Error.code(:attr_value_table_undefined) == 40
    assert Error.code(:strtbl_length) == 54
    assert Error.code(:unknown_attr) == 60
    assert Error.code(:unknown_tag) == 65
    assert Error.code(:unvalid_mbuint32) == 70
    assert Error.code(:wv_integer_overflow) == 80
    assert Error.code(:encoder_append_data) == 90
    assert Error.code(:strtbl_disabled) == 100
    assert Error.code(:xml_parsing_failed) == 104
    assert Error.code(:xml_devinf_conv_failed) == 110
    assert Error.code(:no_xmlparser) == 120
    assert Error.code(:xmlparser_output_utf16) == 121
    assert Error.code(:invalid_unicode) == 122
  end

  test "messages are upstream's verbatim" do
    assert Error.message(:ok) == "No Error"
    assert Error.message(:not_encoded) == "Not Encoded"

    assert Error.message(:strtbl_disabled) ==
             "String Table generation disabled: can't encode Literal"

    assert Error.message(:unknown_xml_language) == "The XML language is unknown."

    assert Error.message(:no_charset_conv) ==
             "No built-in charset converter (Compiled without libiconv)"

    assert Error.message(:xmlparser_output_utf16) ==
             "XML Parser (Expat) is outputting UTF-16, so you have two choices :\n" <>
               "  - Get the iconv library (http://www.gnu.org/software/libiconv/)\n" <>
               "  - Use a version of Expat that output UTF-8"

    assert Error.message(:nope) == "Unknown Error Code"
    assert Error.message(nil) == "Unknown Error Code"
    assert Error.message(2) == "Unknown Error Code"
  end

  test "from_message/1 accepts charlists" do
    assert Error.from_message(~c"Bad String Table Length") == :strtbl_length
    assert Error.from_message("nope") == nil
    assert Error.from_message(~c"") == nil
  end

  test "is an exception carrying the reason" do
    error =
      assert_raise Error, "Unknown Public ID", fn -> raise Error, reason: :unknown_public_id end

    assert error.reason == :unknown_public_id
    assert Exception.message(error) == "Unknown Public ID"

    error =
      assert_raise Error, "custom", fn -> raise Error, reason: :internal, message: "custom" end

    assert error.reason == :internal

    assert %Error{reason: :b64_dec, message: "Failed to decode Base64"} =
             Error.exception(:b64_dec)
  end
end
