defmodule LibwbxmlTest do
  use ExUnit.Case, async: true

  @xml_fixture Path.expand("fixtures/ping_status_1.xml", __DIR__)

  setup_all do
    {:ok, xml: File.read!(@xml_fixture)}
  end

  describe "encode/1" do
    test "returns a non-empty WBXML binary", %{xml: xml} do
      assert {:ok, wbxml} = Libwbxml.encode(xml)
      assert is_binary(wbxml)
      assert byte_size(wbxml) > 0
    end
  end

  describe "encode/1 and decode/1 round-trip" do
    test "decoded XML contains the expected elements", %{xml: xml} do
      {:ok, wbxml} = Libwbxml.encode(xml)
      assert {:ok, decoded_xml} = Libwbxml.decode(wbxml)

      assert is_binary(decoded_xml)
      assert decoded_xml =~ "<Ping"
      assert decoded_xml =~ "<Status>1</Status>"
    end
  end

  # Additional error-handling coverage
  describe "decode/1 error handling" do
    test "returns an error reason atom for invalid data" do
      assert {:error, reason} = Libwbxml.decode(<<1, 2, 3, 4>>)
      assert reason in Libwbxml.Error.reasons()
    end
  end
end
