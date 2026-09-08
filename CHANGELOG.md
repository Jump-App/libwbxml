# Changelog

## 0.2.0

Rewrite in pure Elixir. The C library and the NIF are gone: no C compiler,
no expat, no `elixir_make`, no precompiled artifacts. The codec is a port of
libwbxml 0.11.10 (commit `e58b1f19f11dbadff53e5b486b8c4b16639a656a`) with
the same token tables and byte-identical output, verified against the
upstream test suite and against goldens generated from the C tools.

### Breaking changes

* `Libwbxml.decode/1` returns `{:ok, String.t()}` (a binary) instead of a
  charlist.
* Errors are `{:error, reason}` where `reason` is an atom
  (`:unknown_public_id`, `:strtbl_length`, ...) instead of a charlist with
  the C library's message. `Libwbxml.Error.message/1` returns that message
  and `Libwbxml.Error.from_message/1` maps a message back to its atom.
* Invalid arguments and unknown or malformed options raise `ArgumentError`.
* The package licence is now LGPL-2.1-or-later (previously "MIT for the
  wrapper, LGPL-2.1 for libwbxml"): the Elixir code is a derivative work of
  the C library.

Defaults are unchanged (`encode/1`: anonymous, string table on, WBXML 1.3;
`decode/1`: language `:activesync`, indent format with delta 0), so the
bytes and XML text produced for the default calls are the same as in 0.1.x.

### Added

* `Libwbxml.encode/2` options: `:version`, `:string_table`, `:anonymous`,
  `:preserve_whitespace`, `:language`.
* `Libwbxml.decode/2` options: `:language` (including `nil` to detect the
  language from the document's public ID), `:format`
  (`:indent | :compact | :canonical`), `:indent`, `:charset`,
  `:preserve_whitespace`.
* `Libwbxml.encode!/2` and `Libwbxml.decode!/2`, raising `Libwbxml.Error`.
* `Libwbxml.languages/0`: all 29 languages of the C library (WML, WTA,
  Channel, SI, SL, CO, PROV, EMN, DRMREL, OTA Settings, SyncML/DevInf/MetInf
  1.0-1.2, DM DDF 1.2, WV-CSP 1.1/1.2, AirSync, ActiveSync, ConML).
* Charset conversion for UTF-8, US-ASCII, ISO-8859-1, UTF-16 and UCS-2;
  other charsets return `{:error, :no_charset_conv}`.
* `Libwbxml.Error` with the full upstream error table.

## 0.1.0

Initial release: an Erlang NIF wrapping the vendored libwbxml 0.11.10 C
library, with `encode/1` and `decode/1` hard-wired to ActiveSync.
