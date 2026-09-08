defmodule Libwbxml.OpaqueTest do
  use ExUnit.Case, async: true

  alias Libwbxml.Opaque

  doctest Libwbxml.Opaque

  # Every expected value below was produced by running the upstream C
  # functions (decode_datetime, wbxml_encode_datetime, decode_wv_integer,
  # wbxml_encode_wv_integer, decode_wv_datetime, wbxml_encode_wv_datetime)
  # from libwbxml 0.11.10 through a small harness.

  describe "decode_datetime/1" do
    test "decodes 4 to 7 BCD bytes, zero-filling omitted fields" do
      assert Opaque.decode_datetime(<<0x20, 0x02, 0x04, 0x16, 0x06, 0x40, 0x12>>) ==
               {:ok, "2002-04-16T06:40:12Z"}

      assert Opaque.decode_datetime(<<0x20, 0x02, 0x04, 0x16>>) == {:ok, "2002-04-16T00:00:00Z"}
    end

    test "rejects fewer than 4 or more than 7 bytes" do
      assert Opaque.decode_datetime(<<>>) == {:error, :bad_datetime}
      assert Opaque.decode_datetime(<<0x20, 0x02, 0x04>>) == {:error, :bad_datetime}

      assert Opaque.decode_datetime(<<0x20, 0x02, 0x04, 0x16, 0x06, 0x40, 0x12, 0x34>>) ==
               {:error, :bad_datetime}
    end

    test "does not validate BCD nibbles (upstream copies hex digits verbatim)" do
      assert Opaque.decode_datetime(<<0xAB, 0xCD, 0xEF, 0x12>>) == {:ok, "ABCD-EF-12T00:00:00Z"}

      assert Opaque.decode_datetime(<<0x12, 0x34, 0x56, 0x78, 0x90, 0xAB, 0xCD>>) ==
               {:ok, "1234-56-78T90:AB:CDZ"}
    end
  end

  describe "encode_datetime/1" do
    test "packs digits as BCD and strips trailing zero bytes" do
      assert Opaque.encode_datetime("2002-04-16T06:40:12Z") ==
               {:ok, <<0x20, 0x02, 0x04, 0x16, 0x06, 0x40, 0x12>>}

      assert Opaque.encode_datetime("2002-04-16T06:40:00Z") ==
               {:ok, <<0x20, 0x02, 0x04, 0x16, 0x06, 0x40>>}

      assert Opaque.encode_datetime("2002-04-16T00:00:00Z") == {:ok, <<0x20, 0x02, 0x04, 0x16>>}
      assert Opaque.encode_datetime("2002-04-16") == {:ok, <<0x20, 0x02, 0x04, 0x16>>}

      assert Opaque.encode_datetime("20020416T0640") ==
               {:ok, <<0x20, 0x02, 0x04, 0x16, 0x06, 0x40>>}

      assert Opaque.encode_datetime("2000-01-01T00:00:00Z") == {:ok, <<0x20, 0x00, 0x01, 0x01>>}
    end

    test "drops an odd trailing digit" do
      assert Opaque.encode_datetime("2002-04-16T06:40:1Z") ==
               {:ok, <<0x20, 0x02, 0x04, 0x16, 0x06, 0x40>>}
    end

    test "inputs that become empty produce an empty opaque" do
      assert Opaque.encode_datetime("0000") == {:ok, <<>>}
      assert Opaque.encode_datetime("TZ-:") == {:ok, <<>>}
      assert Opaque.encode_datetime("1") == {:ok, <<>>}
      # NOTE(upstream-quirk): C dereferences NULL here; the port returns an empty opaque.
      assert Opaque.encode_datetime("") == {:ok, <<>>}
    end

    test "rejects any character other than digits, T, Z, - and :" do
      for bad <- [
            "2002/04/16",
            "abc",
            "2002-04-16T06:40:12.5Z",
            "2002-04-16 06:40:12",
            "2002-04-16T06:40:12z"
          ] do
        assert Opaque.encode_datetime(bad) == {:error, :bad_datetime}, bad
      end
    end
  end

  describe "decode_wv_integer/1" do
    test "decodes big-endian bytes to a decimal string" do
      assert Opaque.decode_wv_integer(<<>>) == {:ok, "0"}
      assert Opaque.decode_wv_integer(<<0x00>>) == {:ok, "0"}
      assert Opaque.decode_wv_integer(<<0x01>>) == {:ok, "1"}
      assert Opaque.decode_wv_integer(<<0xFF>>) == {:ok, "255"}
      assert Opaque.decode_wv_integer(<<0x01, 0x00>>) == {:ok, "256"}
      assert Opaque.decode_wv_integer(<<0xFF, 0xFF, 0xFF, 0xFF>>) == {:ok, "4294967295"}
    end

    test "wraps modulo 2^32 instead of reporting overflow (32-bit WB_ULONG upstream)" do
      assert Opaque.decode_wv_integer(<<0x01, 0, 0, 0, 0>>) == {:ok, "0"}
      assert Opaque.decode_wv_integer(<<0, 0, 0, 0, 0xFF>>) == {:ok, "255"}
      assert Opaque.decode_wv_integer(<<0x01, 0, 0, 0, 0, 0, 0, 0, 0>>) == {:ok, "0"}
      assert Opaque.decode_wv_integer(<<0, 0, 0, 0, 0, 0, 0, 1>>) == {:ok, "1"}

      assert Opaque.decode_wv_integer(<<0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF>>) ==
               {:ok, "4294967295"}

      assert Opaque.decode_wv_integer(<<0, 0, 0, 1, 0xFF, 0xFF, 0xFF, 0xFF>>) ==
               {:ok, "4294967295"}
    end
  end

  describe "encode_wv_integer/1" do
    test "writes the minimal big-endian bytes" do
      assert Opaque.encode_wv_integer("0") == {:ok, <<>>}
      assert Opaque.encode_wv_integer("1") == {:ok, <<0x01>>}
      assert Opaque.encode_wv_integer("255") == {:ok, <<0xFF>>}
      assert Opaque.encode_wv_integer("256") == {:ok, <<0x01, 0x00>>}
      assert Opaque.encode_wv_integer("65536") == {:ok, <<0x01, 0x00, 0x00>>}
      assert Opaque.encode_wv_integer("4294967295") == {:ok, <<0xFF, 0xFF, 0xFF, 0xFF>>}
    end

    test "parses hex when the second character is x/X (strtol base 16)" do
      assert Opaque.encode_wv_integer("0x1A") == {:ok, <<0x1A>>}
      assert Opaque.encode_wv_integer("0X1a") == {:ok, <<0x1A>>}
      assert Opaque.encode_wv_integer("0x") == {:ok, <<>>}
      assert Opaque.encode_wv_integer("0xZZ") == {:ok, <<>>}
      assert Opaque.encode_wv_integer("0xFFFFFFFFFF") == {:ok, <<0xFF, 0xFF, 0xFF, 0xFF>>}
      assert Opaque.encode_wv_integer("1x5") == {:ok, <<0x01>>}
      assert Opaque.encode_wv_integer("x5") == {:ok, <<>>}
    end

    test "parses like atol otherwise: blanks, sign, stop at first non-digit" do
      assert Opaque.encode_wv_integer(" 12") == {:ok, <<0x0C>>}
      assert Opaque.encode_wv_integer("12abc") == {:ok, <<0x0C>>}
      assert Opaque.encode_wv_integer("+7") == {:ok, <<0x07>>}
      assert Opaque.encode_wv_integer("abc") == {:ok, <<>>}
      assert Opaque.encode_wv_integer("") == {:ok, <<>>}
    end

    test "truncates to 32 bits after 64-bit saturation" do
      assert Opaque.encode_wv_integer("4294967296") == {:ok, <<>>}
      assert Opaque.encode_wv_integer("-1") == {:ok, <<0xFF, 0xFF, 0xFF, 0xFF>>}
      assert Opaque.encode_wv_integer("99999999999999999999") == {:ok, <<0xFF, 0xFF, 0xFF, 0xFF>>}
      assert Opaque.encode_wv_integer("-99999999999999999999") == {:ok, <<>>}
    end

    test "round-trips through decode_wv_integer/1" do
      for text <- ["0", "1", "255", "256", "65536", "4294967295"] do
        {:ok, bytes} = Opaque.encode_wv_integer(text)
        assert Opaque.decode_wv_integer(bytes) == {:ok, text}
      end
    end
  end

  describe "decode_wv_datetime/1" do
    test "unpacks 6 bytes, omitting zero seconds" do
      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x0C, 0x00>>) ==
               {:ok, "20020416T064012Z"}

      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x00, 0x00>>) ==
               {:ok, "20020416T0640Z"}

      assert Opaque.decode_wv_datetime(<<0, 0, 0, 0, 0, 0>>) == {:ok, "00000T0000Z"}

      assert Opaque.decode_wv_datetime(<<0x00, 0x04, 0x20, 0x6A, 0x0C, 0x00>>) ==
               {:ok, "10016T064012Z"}

      assert Opaque.decode_wv_datetime(<<0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0x00>>) ==
               {:ok, "40951531T316363Z"}
    end

    test "time-zone byte: 0 -> Z, A-Z except J kept, anything else dropped" do
      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x0C, ?A>>) ==
               {:ok, "20020416T064012A"}

      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x0C, ?Z>>) ==
               {:ok, "20020416T064012Z"}

      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x0C, ?J>>) ==
               {:ok, "20020416T064012"}

      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x0C, ?1>>) ==
               {:ok, "20020416T064012"}

      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x0C, ?a>>) ==
               {:ok, "20020416T064012"}

      assert Opaque.decode_wv_datetime(<<0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF>>) ==
               {:ok, "40951531T316363"}
    end

    test "rejects anything but 6 bytes" do
      assert Opaque.decode_wv_datetime(<<>>) == {:error, :wv_datetime_format}

      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x0C>>) ==
               {:error, :wv_datetime_format}

      assert Opaque.decode_wv_datetime(<<0x1F, 0x49, 0x20, 0x6A, 0x0C, 0, 0>>) ==
               {:error, :wv_datetime_format}
    end
  end

  describe "encode_wv_datetime/1" do
    test "packs the short form into 6 opaque bytes" do
      assert Opaque.encode_wv_datetime("20020416T064012") ==
               {:ok, {:opaque, <<0x1F, 0x49, 0x20, 0x6A, 0x0C, 0x00>>}}

      assert Opaque.encode_wv_datetime("20020416T064012A") ==
               {:ok, {:opaque, <<0x1F, 0x49, 0x20, 0x6A, 0x0C, ?A>>}}

      assert Opaque.encode_wv_datetime("00000000T000000") ==
               {:ok, {:opaque, <<0, 0, 0, 0, 0, 0>>}}
    end

    test "tolerates missing seconds (13/14 characters)" do
      assert Opaque.encode_wv_datetime("20020416T0640") ==
               {:ok, {:opaque, <<0x1F, 0x49, 0x20, 0x6A, 0x00, 0x00>>}}

      assert Opaque.encode_wv_datetime("20020416T0640A") ==
               {:ok, {:opaque, <<0x1F, 0x49, 0x20, 0x6A, 0x00, ?A>>}}
    end

    test "masks fields wider than their bit width" do
      assert Opaque.encode_wv_datetime("40950416T064012") ==
               {:ok, {:opaque, <<0x3F, 0xFD, 0x20, 0x6A, 0x0C, 0x00>>}}

      assert Opaque.encode_wv_datetime("99991231T235959") ==
               {:ok, {:opaque, <<0x1C, 0x3F, 0x3F, 0x7E, 0xFB, 0x00>>}}
    end

    test "emits the ISO 8601 long form (or a trailing Z) inline" do
      assert Opaque.encode_wv_datetime("20020416T064012Z") == {:ok, {:inline, "20020416T064012Z"}}

      assert Opaque.encode_wv_datetime("2002-04-16T06:40:12") ==
               {:ok, {:inline, "2002-04-16T06:40:12"}}

      assert Opaque.encode_wv_datetime("20020416T064012+") == {:ok, {:inline, "20020416T064012+"}}
      assert Opaque.encode_wv_datetime("20020416T064012:") == {:ok, {:inline, "20020416T064012:"}}
    end

    test "rejects malformed short forms" do
      for bad <- [
            "",
            "20020416T064012J",
            "20020416T064012a",
            "20020416X064012",
            "2002041T0640123",
            "20020416T06401",
            "20020416T0640123",
            "abcdefghTijklmn",
            "20020416T0640 1",
            "20020416T064012Z1",
            "20020416T064012ZA",
            "12345678T9",
            "2002041606401",
            "20020416T064"
          ] do
        assert Opaque.encode_wv_datetime(bad) == {:error, :wv_datetime_format}, bad
      end
    end

    test "opaque round-trip normalises to the Z-suffixed form" do
      {:ok, {:opaque, bytes}} = Opaque.encode_wv_datetime("20020416T064012")
      assert Opaque.decode_wv_datetime(bytes) == {:ok, "20020416T064012Z"}

      {:ok, {:opaque, bytes}} = Opaque.encode_wv_datetime("20020416T064012A")
      assert Opaque.decode_wv_datetime(bytes) == {:ok, "20020416T064012A"}
    end
  end
end
