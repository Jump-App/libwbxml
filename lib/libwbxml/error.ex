defmodule Libwbxml.Error do
  @moduledoc """
  Error reasons and messages, ported from upstream `wbxml_errors.h` /
  `wbxml_errors.c` (libwbxml 0.11.10).

  Every public `Libwbxml` function reports failures as `{:error, reason}` where
  `reason` is one of the atoms in `t:reason/0`. Each atom is the snake_case
  form of the upstream `WBXML_ERROR_*` enum name, and `message/1` returns the
  upstream English description verbatim.

  The module is also an exception, so the bang variants of the API can
  `raise Libwbxml.Error, reason: :unknown_public_id`.

  Two upstream codes that are not errors (`WBXML_OK` → `:ok` and
  `WBXML_NOT_ENCODED` → `:not_encoded`) are accepted by `message/1`,
  `code/1` and `from_code/1` for completeness, but they are not part of
  `t:reason/0` and are not returned by `reasons/0`.
  """

  # {code, atom, upstream message} in `WBXMLError` enum order. Messages are
  # copied verbatim from `wbxml_errors.c`.
  @table [
    {0, :ok, "No Error"},
    {1, :not_encoded, "Not Encoded"},
    # Generic errors
    {10, :attr_table_undefined, "Attribute Table Undefined"},
    {11, :bad_datetime, "Bad Datetime Format"},
    {12, :bad_parameter, "Bad Parameter"},
    {13, :internal, "Internal Error"},
    {14, :lang_table_undefined, "Languages Table Undefined"},
    {15, :not_enough_memory, "Not Enough Memory"},
    {16, :not_implemented, "Not Implemented"},
    {17, :tag_table_undefined, "Tag Table Undefined"},
    {18, :b64_enc, "Failed to encode Base64"},
    {19, :b64_dec, "Failed to decode Base64"},
    {20, :wv_datetime_format, "Bad Wireless-Village Date and Time Format"},
    {30, :no_charset_conv, "No built-in charset converter (Compiled without libiconv)"},
    {31, :charset_str_len, "Bad string length, can't convert"},
    {32, :charset_unknown, "The character set is unknown."},
    {33, :charset_conv_init, "The converter for the character set cannot be initialized."},
    {34, :charset_conv, "The character conversion failed."},
    {35, :charset_not_found, "The character set cannot be found."},
    # WBXML parser errors
    {40, :attr_value_table_undefined, "Attribute Value Table Undefined"},
    {41, :bad_literal_index, "Bad Literal Index"},
    {42, :bad_null_terminated_string_in_string_table,
     "Not NULL Terminated String in String Table"},
    {43, :bad_opaque_length, "Bad Opaque Length"},
    {44, :empty_wbxml, "Empty WBXML"},
    {45, :end_of_buffer, "Unexpected End Of WBXML Buffer"},
    {46, :entity_code_overflow, "Entity Code Overflow"},
    {47, :ext_value_table_undefined, "Extension Value Table Undefined"},
    {48, :invalid_strtbl_index, "Invalid String Table Index"},
    {49, :literal_not_null_terminated_in_string_table,
     "Literal Not NULL Terminated in String Table"},
    {50, :not_null_terminated_inline_string, "Not NULL Terminated Inline String"},
    {51, :null_parser, "Null Parser"},
    {52, :null_string_table, "No String Table In Document"},
    {53, :string_expected, "String Expected"},
    {54, :strtbl_length, "Bad String Table Length"},
    {60, :unknown_attr, "Unknown Attribute"},
    {61, :unknown_attr_value, "Unknown Attribute Value"},
    {62, :unknown_extension_token, "Unknown Extension Token"},
    {63, :unknown_extension_value, "Unknown Extension Value token"},
    {64, :unknown_public_id, "Unknown Public ID"},
    {65, :unknown_tag, "Unknown Tag"},
    {70, :unvalid_mbuint32, "Unvalid MultiByte UINT32"},
    {80, :wv_integer_overflow, "Wireless-Village Integer Overflow"},
    # WBXML encoder errors
    {90, :encoder_append_data, "Can't append data to output buffer"},
    {100, :strtbl_disabled, "String Table generation disabled: can't encode Literal"},
    {101, :unknown_xml_language, "The XML language is unknown."},
    {102, :xml_node_not_allowed, "XML Node Type not allowed"},
    {103, :xml_null_attr_name, "NULL XML Attribute Name"},
    {104, :xml_parsing_failed, "Parsing of XML Document Failed"},
    {110, :xml_devinf_conv_failed, "The conversion of a XML DevInf document failed"},
    {120, :no_xmlparser,
     "Can't parse XML (Compiled without Expat): XML to WBXML conversion not possible"},
    {121, :xmlparser_output_utf16,
     "XML Parser (Expat) is outputting UTF-16, so you have two choices :\n" <>
       "  - Get the iconv library (http://www.gnu.org/software/libiconv/)\n" <>
       "  - Use a version of Expat that output UTF-8"},
    {122, :invalid_unicode, "Invalid Unicode character detected."}
  ]

  @unknown_message "Unknown Error Code"

  @non_errors [:ok, :not_encoded]

  @reasons for {_code, atom, _msg} <- @table, atom not in @non_errors, do: atom

  @typedoc """
  An error reason. One atom per `WBXML_ERROR_*` value in upstream
  `wbxml_errors.h`, in enum order.
  """
  @type reason ::
          :attr_table_undefined
          | :bad_datetime
          | :bad_parameter
          | :internal
          | :lang_table_undefined
          | :not_enough_memory
          | :not_implemented
          | :tag_table_undefined
          | :b64_enc
          | :b64_dec
          | :wv_datetime_format
          | :no_charset_conv
          | :charset_str_len
          | :charset_unknown
          | :charset_conv_init
          | :charset_conv
          | :charset_not_found
          | :attr_value_table_undefined
          | :bad_literal_index
          | :bad_null_terminated_string_in_string_table
          | :bad_opaque_length
          | :empty_wbxml
          | :end_of_buffer
          | :entity_code_overflow
          | :ext_value_table_undefined
          | :invalid_strtbl_index
          | :literal_not_null_terminated_in_string_table
          | :not_null_terminated_inline_string
          | :null_parser
          | :null_string_table
          | :string_expected
          | :strtbl_length
          | :unknown_attr
          | :unknown_attr_value
          | :unknown_extension_token
          | :unknown_extension_value
          | :unknown_public_id
          | :unknown_tag
          | :unvalid_mbuint32
          | :wv_integer_overflow
          | :encoder_append_data
          | :strtbl_disabled
          | :unknown_xml_language
          | :xml_node_not_allowed
          | :xml_null_attr_name
          | :xml_parsing_failed
          | :xml_devinf_conv_failed
          | :no_xmlparser
          | :xmlparser_output_utf16
          | :invalid_unicode

  @typedoc "A reason or one of the two non-error upstream codes."
  @type code_atom :: reason() | :ok | :not_encoded

  @type t :: %__MODULE__{reason: reason() | nil, message: String.t()}

  defexception [:reason, :message]

  @impl Exception
  def exception(opts) when is_list(opts) do
    reason = Keyword.get(opts, :reason)
    message = Keyword.get(opts, :message) || message(reason)
    %__MODULE__{reason: reason, message: message}
  end

  def exception(reason) when is_atom(reason) do
    %__MODULE__{reason: reason, message: message(reason)}
  end

  @doc """
  Returns the upstream English description of a reason (or of a raw
  `WBXMLError` integer code), or `"Unknown Error Code"` when it is not known,
  exactly as `wbxml_errors_string/1` does.

  When given a `%Libwbxml.Error{}` struct this is the `Exception.message/1`
  callback.

      iex> Libwbxml.Error.message(:unknown_public_id)
      "Unknown Public ID"
      iex> Libwbxml.Error.message(127)
      "Unknown Error Code"
  """
  @impl Exception
  @spec message(t() | code_atom() | integer() | term()) :: String.t()
  def message(%__MODULE__{message: message}) when is_binary(message), do: message
  def message(%__MODULE__{reason: reason}), do: message(reason)

  for {code, atom, msg} <- @table do
    def message(unquote(atom)), do: unquote(msg)
    def message(unquote(code)), do: unquote(msg)
  end

  def message(_other), do: @unknown_message

  @doc """
  Every error reason, in upstream enum order (`:ok` and `:not_encoded`
  excluded).
  """
  @spec reasons() :: [reason()]
  def reasons, do: @reasons

  @doc """
  The integer `WBXMLError` value of a reason.

      iex> Libwbxml.Error.code(:unknown_public_id)
      64
  """
  @spec code(code_atom()) :: non_neg_integer()
  for {code, atom, _msg} <- @table do
    def code(unquote(atom)), do: unquote(code)
  end

  @doc """
  Maps an integer `WBXMLError` value to its reason atom, or `nil` for an
  unknown code.

      iex> Libwbxml.Error.from_code(64)
      :unknown_public_id
      iex> Libwbxml.Error.from_code(127)
      nil
  """
  @spec from_code(integer()) :: code_atom() | nil
  for {code, atom, _msg} <- @table do
    def from_code(unquote(code)), do: unquote(atom)
  end

  def from_code(_code), do: nil

  @doc """
  Maps an upstream error message (as returned by `wbxml_errors_string/1`,
  as a string or charlist) back to its reason atom, or `nil` if the message
  is not one of upstream's.

      iex> Libwbxml.Error.from_message("Unknown Public ID")
      :unknown_public_id
  """
  @spec from_message(String.t() | charlist()) :: code_atom() | nil
  def from_message(message) when is_list(message), do: from_message(List.to_string(message))

  for {_code, atom, msg} <- @table do
    def from_message(unquote(msg)), do: unquote(atom)
  end

  def from_message(_message), do: nil
end
