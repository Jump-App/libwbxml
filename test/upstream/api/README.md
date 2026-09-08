# Ports of upstream `test/api`

Elixir ports of the `check`-based unit tests in libwbxml 0.11.10
(`test/api/*.c`, commit `e58b1f1`). One file per upstream suite, one ExUnit
test per upstream `START_TEST`, with the same name. Vectors and expectations
are upstream's; where the C API has no Elixir counterpart the test is marked
*adapted* below and the adaptation is described.

Conventions of the Elixir API that differ from C:

* Functions return `{:ok, value}` / `{:error, reason}` instead of a
  `WBXMLError` code; `reason` is the snake_case atom of the upstream code
  (`Libwbxml.Error`).
* **Bad parameters raise `ArgumentError`** (`Libwbxml.encode(nil)`,
  `Libwbxml.decode(nil)`, unknown or invalid options) instead of returning
  `WBXML_ERROR_BAD_PARAMETER`. The atom `:bad_parameter` still exists in
  `Libwbxml.Error.reasons/0` for parity, and it is what the converter returns
  for an *empty* WBXML document (as `wbxml_conv_wbxml2xml_run` does).
* `NULL` inputs have no equivalent; the corresponding assertions are covered
  by the `ArgumentError` / `FunctionClauseError` behaviour noted per test.

| Upstream file | Test | Status | Elixir test / notes |
|---|---|---|---|
| `test_wbxml_base64.c` | `test_encode` | ported (adapted) | `base64_test.exs`. `wbxml_base64_encode(NULL/"", 0)` returns `NULL`; `Libwbxml.Base64.encode("")` returns `""` (the `:b64_enc` error is raised by callers). |
| `test_wbxml_base64.c` | `test_decode` | ported (adapted) | `base64_test.exs`. `decode(NULL, …)` cases map to `decode("")` → `{:error, :b64_dec}` and `decode_raw("")` → `""`. |
| `test_wbxml_base64.c` | `test_encode_and_decode` | ported | `base64_test.exs` |
| `test_wbxml_buffers.c` | `test_init_and_destroy` | skipped | C buffer allocation; Elixir binaries have no create/destroy. |
| `test_wbxml_buffers.c` | `test_init_and_destroy_string` | skipped | same |
| `test_wbxml_buffers.c` | `test_init_and_destroy_win32` | skipped | Win32 calling-convention check of `wbxml_buffer_destroy_item`. |
| `test_wbxml_buffers.c` | `test_init_and_destroy_static` | skipped | static (read-only) buffers do not exist in the port. |
| `test_wbxml_buffers.c` | `test_set_char` | skipped | in-place mutation. |
| `test_wbxml_buffers.c` | `test_append` | adapted | `buffers_test.exs`: only the `wbxml_buffer_append_mb_uint_32` part (0 → `<<0>>`, 65537 → `<<0x84, 0x80, 0x01>>`) is meaningful; ported as `Libwbxml.Encoder.Strings.mb_uint32/1`. |
| `test_wbxml_buffers.c` | `test_insert` | skipped | in-place mutation. |
| `test_wbxml_buffers.c` | `test_delete` | skipped | in-place mutation. |
| `test_wbxml_buffers.c` | `test_compare` | skipped | `==` on binaries. |
| `test_wbxml_buffers.c` | `test_search` | adapted | `buffers_test.exs`: the non-NULL cases of `wbxml_buffer_search_char/search/search_cstr` against `Libwbxml.Encoder.Strings.search/3` (empty needle found at 0, start offset, search after end). |
| `test_wbxml_buffers.c` | `test_split_words` | ported | `buffers_test.exs` (`Libwbxml.Encoder.Strings.split_words/1`); the `NULL` case is a `FunctionClauseError`. |
| `test_wbxml_buffers.c` | `test_duplicate` | skipped | immutable binaries. |
| `test_wbxml_buffers.c` | `test_conversion_hex` | ported | `buffers_test.exs` (`binary_to_hex/2`, `hex_to_binary/1`) |
| `test_wbxml_buffers.c` | `test_conversion_base64` | ported | `buffers_test.exs` (`Libwbxml.Base64.encode/1`, `decode/1`) |
| `test_wbxml_buffers.c` | `test_shrink_blanks` | ported | `buffers_test.exs` (`shrink_blanks/1`) |
| `test_wbxml_buffers.c` | `test_strip_blanks` | ported | `buffers_test.exs` (`strip_blanks/1`) |
| `test_wbxml_buffers.c` | `test_remove_trailing_zeros` | ported | `buffers_test.exs` (`remove_trailing_zeros/1`) |
| `test_wbxml_buffers.c` | `test_buffer_get_char_wrong_params` | skipped | bounds checking of `wbxml_buffer_get_char`; binary pattern matching. |
| `test_wbxml_charset.c` | `test_charset_existence` | ported | `charset_test.exs` |
| `test_wbxml_conv.c` | `security_test_conv_init_null_reference` | ported (adapted) | `conv_test.exs`: `NULL` converter reference → `Libwbxml.encode(nil)` / `Libwbxml.decode(nil)` raise `ArgumentError` (see above). |
| `test_wbxml_encoder_internals.c` | `security_test_xml_build_result_null_params` | ported (adapted) | `encoder_internals_test.exs`: `Libwbxml.XML.Writer.write/2` on a tree with no (or an unknown) language → `{:error, :lang_table_undefined}` (upstream fails in `xml_fill_header`). The `NULL` output pointer case (`WBXML_ERROR_BAD_PARAMETER`) has no equivalent; passing a non-tree is a `FunctionClauseError`. |
| `test_wbxml_errors.c` | `security_test_errors_datetime_without_percent` | ported | `errors_test.exs` |
| `test_wbxml_errors.c` | `test_errors_ok` | ported | `errors_test.exs` |
| `test_wbxml_errors.c` | `test_errors_last_item` | ported | `errors_test.exs` |
| `test_wbxml_errors.c` | `test_errors_unknown_error_code` | ported | `errors_test.exs` (`Libwbxml.Error.message(127)`) |
| `test_wbxml_lists.c` | `test_init_and_destroy` | skipped | `WBXMLList` is a C container; Elixir lists replace it. |
| `test_wbxml_lists.c` | `test_append_not_null` | skipped | same |
| `test_wbxml_lists.c` | `test_insert_not_null` | skipped | same |
| `test_wbxml_lists.c` | `test_insert_wrong_pos` | skipped | same |
| `test_wbxml_lists.c` | `test_append` | skipped | same |
| `test_wbxml_lists.c` | `test_insert` | skipped | same |
| `test_wbxml_lists.c` | `test_extract_first` | skipped | same |
| `test_wbxml_lists.c` | `test_destructor` | skipped | same |
| `test_wbxml_parser_internals.c` | `test_parser_decode_datetime` | ported (adapted) | `parser_internals_test.exs` via `Libwbxml.Opaque.decode_datetime/1` (the plan's `Libwbxml.Parser.decode_datetime/1` lives in `Libwbxml.Opaque` because the encoder shares it). The `NULL` buffer case (`WBXML_ERROR_INTERNAL`) is a `FunctionClauseError`. |

Additional behaviour of the same C functions that upstream does not unit-test
(base64 tolerance, WV integer/datetime, blank handling quirks) is covered in
`test/libwbxml/*_test.exs`, with vectors generated by running the C code.
