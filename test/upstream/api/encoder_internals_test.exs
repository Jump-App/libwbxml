defmodule Libwbxml.Upstream.API.EncoderInternalsTest do
  # Port of upstream test/api/test_wbxml_encoder_internals.c
  use ExUnit.Case, async: true

  alias Libwbxml.Tree
  alias Libwbxml.Tree.Element
  alias Libwbxml.XML.Writer

  # Upstream builds an XML result from a freshly created encoder whose tree
  # has no language table: `xml_build_result(encoder, NULL, &len)` is a bad
  # parameter and `xml_build_result(encoder, &xml, &len)` fails in
  # `xml_fill_header` with WBXML_ERROR_LANG_TABLE_UNDEFINED.
  test "security_test_xml_build_result_null_params" do
    tree = %Tree{lang: nil, root: %Element{name: {:literal, "root"}}}

    # NULL output pointer => WBXML_ERROR_BAD_PARAMETER: there is no output
    # pointer in Elixir; passing something that is not a tree is a
    # FunctionClauseError instead (see README).
    assert_raise FunctionClauseError, fn -> apply(Writer, :write, [nil, %{}]) end

    # No language table => WBXML_ERROR_LANG_TABLE_UNDEFINED
    assert Writer.write(tree, %{}) == {:error, :lang_table_undefined}
    assert Writer.write(%Tree{tree | lang: :no_such_language}) == {:error, :lang_table_undefined}
  end
end
