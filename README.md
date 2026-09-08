# libwbxml

A pure-Elixir WBXML encoder/decoder.

`Libwbxml` is a port of [libwbxml](https://github.com/libwbxml/libwbxml)
0.11.10 (the C reference implementation of the WAP Binary XML format) to
Elixir. It uses the same token tables as upstream, produces byte-identical
output, and is verified against the upstream test suite plus byte-exact
goldens generated from the C tools. There is no native code and no C
toolchain: XML parsing is done with OTP's `:xmerl_sax_parser`, and the
package has no runtime dependencies.

It supports all 29 WBXML languages of the C library, with Microsoft
Exchange ActiveSync as the primary target.

## Installation

```elixir
def deps do
  [
    {:libwbxml, "~> 0.2.0"}
  ]
end
```

Requires Elixir 1.19 or later.

## Usage

```elixir
xml = ~s(<?xml version="1.0"?>
<!DOCTYPE ActiveSync PUBLIC "-//MICROSOFT//DTD ActiveSync//EN" "http://www.microsoft.com/">
<Ping xmlns="Ping"><Status>1</Status></Ping>)

{:ok, wbxml} = Libwbxml.encode(xml)
#=> {:ok, <<0x03, 0x01, 0x6A, 0x00, 0x00, 0x0D, 0x45, 0x00, 0x00, 0x4E, 0x03, ?1, 0x00, 0x01, 0x01>>}

{:ok, xml} = Libwbxml.decode(wbxml)
#=> {:ok, "<?xml version=\"1.0\"?>\n<!DOCTYPE ActiveSync PUBLIC \"-//MICROSOFT//DTD ActiveSync//EN\" \"http://www.microsoft.com/\">\n<Ping xmlns=\"Ping:\">\n<Status xmlns=\"AirSync:\">1</Status>\n</Ping>\n"}
```

(`Status` lives on the AirSync code page, hence the page switch in the
binary and the `xmlns` on the way back; this is exactly what `wbxml2xml`
prints.)

The bang variants return the result directly or raise `Libwbxml.Error`:

```elixir
wbxml = Libwbxml.encode!(xml)
xml = Libwbxml.decode!(wbxml, language: :syncml12, format: :indent, indent: 2)
```

### `Libwbxml.encode(xml, opts \\ [])`

Encodes an XML document (a string or any iodata) as WBXML and returns
`{:ok, binary}` or `{:error, reason}`. The language is detected from the
DOCTYPE public/system identifier, or from the root element and its
namespace, unless `:language` forces one.

| Option                 | Values                                  | Default  | Meaning |
|------------------------|-----------------------------------------|----------|---------|
| `:version`             | `:"1.0"`, `:"1.1"`, `:"1.2"`, `:"1.3"`  | `:"1.3"` | WBXML version byte of the output. |
| `:string_table`        | boolean                                 | `true`   | Build a string table; required to encode names that have no token (literals). |
| `:anonymous`           | boolean                                 | `true`   | Omit the public ID and write `0x01` ("unknown") instead. |
| `:preserve_whitespace` | boolean                                 | `false`  | Keep whitespace-only text nodes instead of dropping them. |
| `:language`            | one of `Libwbxml.languages/0`, or `nil` | `nil`    | Force the language instead of detecting it. |

The defaults reproduce `xml2wbxml -a` from the C distribution, which is what
this library has always produced. Use `anonymous: false` to write the
document's real public ID (`xml2wbxml` defaults).

### `Libwbxml.decode(wbxml, opts \\ [])`

Decodes a WBXML binary into an XML document (a UTF-8 string) and returns
`{:ok, string}` or `{:error, reason}`.

| Option                 | Values                                   | Default       | Meaning |
|------------------------|------------------------------------------|---------------|---------|
| `:language`            | one of `Libwbxml.languages/0`, or `nil`  | `:activesync` | Language to decode with. `nil` detects it from the document's public ID (ActiveSync documents carry none, hence the default). |
| `:format`              | `:indent`, `:compact`, `:canonical`      | `:indent`     | XML generation style: one element per line, everything on one line, or canonical XML. |
| `:indent`              | non-negative integer                     | `0`           | Spaces per nesting level in `:indent` format. |
| `:charset`             | charset name (`"UTF-8"`, `:"ISO-8859-1"`), IANA MIBenum, or `nil` | `nil` | Charset to assume when the document does not declare one (`nil` means UTF-8). |
| `:preserve_whitespace` | boolean                                  | `false`       | Keep whitespace-only text nodes instead of dropping them. |

The defaults reproduce `wbxml2xml -l ACTIVESYNC`: an XML declaration, an
ActiveSync DOCTYPE and one element per line with no indentation. Pass
`language: nil` to decode any document that carries a WBXML public ID
(SyncML, WML, SI, ...).

### Error handling

Errors are `{:error, reason}` where `reason` is an atom named after the
upstream `WBXMLError` code (`:unknown_public_id`, `:strtbl_disabled`,
`:xml_parsing_failed`, `:end_of_buffer`, ...). The full list is
`Libwbxml.Error.reasons/0`, and `Libwbxml.Error.message/1` returns
upstream's English description:

```elixir
Libwbxml.decode(<<1, 2, 3, 4>>)
#=> {:error, :strtbl_length}

Libwbxml.Error.message(:strtbl_length)
#=> "Bad String Table Length"

Libwbxml.encode("<foo/>", language: :wml13, string_table: false)
#=> {:error, :strtbl_disabled}
```

Invalid arguments (a non-binary document, an unknown option, an option with
the wrong type) raise `ArgumentError`; the bang variants raise
`Libwbxml.Error` for conversion failures.

### Languages

`Libwbxml.languages/0` lists the supported languages. On encode the
language is selected by the DOCTYPE public ID (case-insensitive), then the
system ID, then the root element; on decode by the WBXML public ID in the
document unless `:language` is given.

| Language atom   | XML DOCTYPE public ID                       | Root element          |
|-----------------|---------------------------------------------|-----------------------|
| `:wml10`        | `-//WAPFORUM//DTD WML 1.0//EN`              | `wml`                 |
| `:wml11`        | `-//WAPFORUM//DTD WML 1.1//EN`              | `wml`                 |
| `:wml12`        | `-//WAPFORUM//DTD WML 1.2//EN`              | `wml`                 |
| `:wml13`        | `-//WAPFORUM//DTD WML 1.3//EN`              | `wml`                 |
| `:wta10`        | `-//WAPFORUM//DTD WTA 1.0//EN`              | `wtai`                |
| `:wtawml12`     | `-//WAPFORUM//DTD WTA-WML 1.2//EN`          | `wta-wml`             |
| `:channel11`    | `-//WAPFORUM//DTD CHANNEL 1.1//EN`          | `channel`             |
| `:channel12`    | `-//WAPFORUM//DTD CHANNEL 1.2//EN`          | `channel`             |
| `:si10`         | `-//WAPFORUM//DTD SI 1.0//EN`               | `si`                  |
| `:sl10`         | `-//WAPFORUM//DTD SL 1.0//EN`               | `sl`                  |
| `:co10`         | `-//WAPFORUM//DTD CO 1.0//EN`               | `co`                  |
| `:prov10`       | `-//WAPFORUM//DTD PROV 1.0//EN`             | `wap-provisioningdoc` |
| `:emn10`        | `-//WAPFORUM//DTD EMN 1.0//EN`              | `emn`                 |
| `:drmrel10`     | `-//OMA//DTD DRMREL 1.0//EN`                | `o-ex:rights`         |
| `:ota_settings` | none; `SYSTEM "characteristic-list.dtd"`    | `CHARACTERISTIC-LIST` |
| `:syncml10`     | `-//SYNCML//DTD SyncML 1.0//EN`             | `SyncML`              |
| `:devinf10`     | `-//SYNCML//DTD DevInf 1.0//EN`             | `DevInf`              |
| `:syncml11`     | `-//SYNCML//DTD SyncML 1.1//EN`             | `SyncML`              |
| `:devinf11`     | `-//SYNCML//DTD DevInf 1.1//EN`             | `DevInf`              |
| `:metinf11`     | `-//SYNCML//DTD MetInf 1.1//EN`             | `MetInf`              |
| `:syncml12`     | `-//SYNCML//DTD SyncML 1.2//EN`             | `SyncML`              |
| `:devinf12`     | `-//SYNCML//DTD DevInf 1.2//EN`             | `DevInf`              |
| `:metinf12`     | `-//SYNCML//DTD MetInf 1.2//EN`             | `MetInf`              |
| `:dmddf12`      | `-//OMA//DTD-DM-DDF 1.2//EN`                | `MgmtTree`            |
| `:wv_csp11`     | `-//OMA//DTD WV-CSP 1.1//EN`                | `WV-CSP-Message`      |
| `:wv_csp12`     | `-//OMA//DTD WV-CSP 1.2//EN`                | `WV-CSP-Message`      |
| `:airsync`      | `-//AIRSYNC//DTD AirSync//EN`               | `AirSync`             |
| `:activesync`   | `-//MICROSOFT//DTD ActiveSync//EN`          | `ActiveSync`          |
| `:conml`        | `-//CONML//DTD ConML//EN`                   | `ConML`               |

WML 1.0 to 1.2 share the WML 1.3 tables, as in the default C build.

### Character sets

Documents in UTF-8, US-ASCII, ISO-8859-1, UTF-16 and UCS-2 are converted
to and from UTF-8 (`:unicode`). Any other declared charset returns
`{:error, :no_charset_conv}`, matching a libwbxml built without iconv.

## Compatibility with 0.1.x

0.1.x wrapped the C library in native code. 0.2.0 is a drop-in replacement for
the default paths with three API changes:

* `decode/1` returns a binary (`String.t()`) instead of a charlist.
* Errors are `{:error, atom}` instead of `{:error, charlist}`;
  `Libwbxml.Error.message/1` gives the old text and
  `Libwbxml.Error.from_message/1` maps it back.
* Bad arguments and options raise `ArgumentError`.

Defaults are unchanged: `encode/1` still writes an anonymous WBXML 1.3
document with a string table and `decode/1` still forces the ActiveSync
language with the indent format at delta 0, so the bytes and the XML text
are identical to 0.1.x.

## Testing

`mix test` runs the whole suite (about 2,700 tests, ten seconds):

* **Goldens.** Every document in the upstream `test/tools` corpus (221
  files, 12 languages) plus the project fixtures was converted once with the
  C tools `xml2wbxml` and `wbxml2xml` from libwbxml at tag
  `libwbxml-0.11.10` (commit `e58b1f19f11dbadff53e5b486b8c4b16639a656a`) in
  every option combination that the API exposes. Those outputs live under
  `test/fixtures/upstream/` and `test/fixtures/`, described by
  `test/fixtures/upstream/manifest.exs`, and the Elixir codec must reproduce
  each of them byte for byte.
* **Upstream round-trip suite.** A port of upstream's `launchTests.sh` and
  `normalize_xml.pl`: encode, decode, normalise and compare, with the same
  exclusions as upstream.
* **Upstream API tests.** Ports of the `check`-based `test/api` suites; see
  `test/upstream/api/README.md` for what was ported, adapted or skipped.
* **Fuzz.** Upstream's crash reproducers, truncations and seeded byte flips
  of every golden: `decode/2` must always return `{:ok, _}` or
  `{:error, _}`.
* Unit tests for every module, with expected values taken from the C code.

## Performance

On an Apple M4 Max, the largest fixture (`wv-047.xml`, 12 KB of XML,
1.8 KB of WBXML) encodes in about 1.4 ms and decodes in about 0.5 ms; a
typical ActiveSync `Ping` takes 18 µs to encode and 3 µs to decode.

## Releasing

There are no precompiled artifacts. A release is a plain Hex publish from a
tag:

```sh
git tag v0.2.0
git push origin v0.2.0
mix hex.publish
```

## License

This package is licensed under the GNU Lesser General Public License,
version 2.1 or (at your option) any later version. See `LICENSE` for the
full text and `NOTICE` for the copyright notices.

It is a derivative work of libwbxml, the WBXML Library, Copyright (C)
2002-2008 Aymerick Jehanne, Copyright (C) 2008-2011 Michael Bell, and
Copyright (c) 2022 Open Mobile Platform LLC, from tag `libwbxml-0.11.10`
(commit `e58b1f19f11dbadff53e5b486b8c4b16639a656a`). The token tables were
generated from upstream's `wbxml_tables.c`, the codec modules are ports of
the corresponding C sources, and the test fixtures are upstream's test
documents.

Elixir port Copyright (C) 2026 Jump AI.
