# Plan: rewrite libwbxml in pure Elixir

Goal: replace the vendored C `libwbxml` 0.11.10 + NIF with a native Elixir
implementation, validated by a port of the upstream test suite plus
byte-exact golden fixtures generated from the C reference **before** the C
code is deleted. Ends with no `elixir_make`, no `cc_precompiler`, no C, no
expat, no precompiled-artifact release flow.

Everything below was verified against this repo and against a fresh clone of
upstream at tag `libwbxml-0.11.10` (commit `e58b1f1`, the same one vendored).

---

## 0. Findings that shape the plan

### 0.1 What the current NIF actually does (must be preserved as defaults)

`native/wbxml_nif.c` hard-codes two conversions:

| Function | C configuration | Effect |
|---|---|---|
| `Libwbxml.encode/1` | `xml2wbxml`, WBXML 1.3, string table **on**, `disable_public_id` (anonymous), ignorable whitespace dropped | Output header is `03 01 6A …` (version 1.3, public ID 0x01 "unknown", charset UTF-8). Language is chosen from the XML DOCTYPE / root element. |
| `Libwbxml.decode/1` | `wbxml2xml`, language **forced to ActiveSync**, gen type `INDENT`, indent delta 0, charset unknown (→ UTF-8) | Output is `<?xml version="1.0"?>\n<!DOCTYPE ActiveSync PUBLIC "-//MICROSOFT//DTD ActiveSync//EN" "http://www.microsoft.com/">\n` then one element per line with **no** indentation. Public ID inside the document is ignored. |

Verified: `xml2wbxml -a` + `wbxml2xml -l ACTIVESYNC` (the upstream CLI tools)
produce output byte-identical to the NIF. That is the golden-generation recipe.

Two API warts to decide on (see §1):
* `decode/1` returns a **charlist**, not a binary (`enif_make_string_len`).
* Errors are `{:error, charlist}` with upstream's English message.

### 0.2 The vendored C library (what has to be ported)

~20k lines in `vendor/libwbxml/src`, but the real work is much smaller:

| File | Lines | Port? | Notes |
|---|---|---|---|
| `wbxml_tables.c` | 3909 | **Generate**, don't hand-port | Static token tables for 29 languages. See task 2.1. |
| `wbxml_encoder.c` | 4693 | Yes | Both Tree→WBXML and Tree→XML live here. ~40% is string-table construction and C buffer plumbing. |
| `wbxml_parser.c` | 2922 | Yes | WBXML→events. Includes language-specific opaque decoding (SI/EMN datetime, WV integer/datetime, SyncML embedded DevInf, OTA icon, DRMREL). |
| `wbxml_tree.c` + `wbxml_tree_clb_wbxml.c` | 1591 | Partly | Tree node structs + the callbacks that build a tree from parser events. Elixir version is a few structs. |
| `wbxml_tree_clb_xml.c` | 643 | Yes | expat callbacks → tree. Language detection, binary (base64) tags, SyncML CDATA/vObject hacks, embedded DevInf/DDF documents. |
| `wbxml_conv.c` | 386 | Yes (trivial) | Option structs and defaults. Becomes the public API options. |
| `wbxml_charset.c` | 346 | Yes (small) | Name↔MIB table. **This build has no iconv**, so today anything other than US-ASCII/UTF-8 returns `WBXML_ERROR_NO_CHARSET_CONV`. |
| `wbxml_base64.c`, `wbxml_errors.c` | 303 | Yes (trivial) | `Base` module + an error-code table. |
| `wbxml_buffers.c`, `wbxml_lists.c`, `wbxml_mem.c`, `wbxml_log.c`, `wbxml_elt.c` | ~1670 | No | C memory/containers. Elixir binaries and lists replace them. |

XML parsing in C is done by **expat with namespace processing on**
(`XML_ParserCreateNS(NULL, '|')`): element/attribute names arrive as
`uri|local`, and `xmlns` attributes are consumed by the parser and never
reach the tree. The namespace URI is what selects the WBXML code page for
languages with a namespace table (SyncML, DevInf, DDF, AirSync, ActiveSync).

### 0.3 The upstream test suite

Upstream has three groups (`test/` in the upstream repo, **not** vendored here):

1. **`test/tools/`: 221 XML documents in 12 directories**, driven by
   `launchTests.sh` + `normalize_xml.pl`. For every file: `xml2wbxml`, then
   `wbxml2xml`, then normalise both original and result and `diff -b`.
   There are **no golden `.wbxml` files upstream**; it is a round-trip test only.

   | dir | files | DOCTYPE public ID | `wbxml2xml` flag |
   |---|---|---|---|
   | activesync | 14 | `-//MICROSOFT//DTD ActiveSync//EN` | |
   | airsync | 4 | `-//AIRSYNC//DTD AirSync//EN` | `-l AIRSYNC` |
   | conml | 2 | `-//CONML//DTD ConML//EN` | |
   | ddf | 2 | `-//OMA//DTD-DM-DDF 1.2//EN` (`.ddf`), `-//SYNCML//DTD SyncML 1.2//EN` | `-l DMDDF12` for the `.ddf` file only |
   | drmrel | 3 | `-//OMA//DTD DRMREL 1.0//EN` | **disabled upstream** (see quirk below) |
   | emn | 17 | `-//WAPFORUM//DTD EMN 1.0//EN` | |
   | ota | 3 | none; `SYSTEM "characteristic-list.dtd"` | `-l OTA` |
   | prov | 8 | `-//WAPFORUM//DTD PROV 1.0//EN` | |
   | si | 25 | `-//WAPFORUM//DTD SI 1.0//EN` | |
   | sl | 13 | `-//WAPFORUM//DTD SL 1.0//EN` | |
   | syncml | 14 | `-//SYNCML//DTD SyncML 1.1//EN` (13), `DevInf 1.1` (1) | |
   | wv | 116 | `-//OMA//DTD WV-CSP 1.1//EN` | |

   Harness quirks that the Elixir port must reproduce deliberately:
   * `NO_STR_TBL="-n"` is set on the first iteration and never cleared, so
     **every** `xml2wbxml` run in the harness has the string table disabled.
     That is why DRMREL fails ("String Table generation disabled: can't encode
     Literal") and why upstream's CMake lists exclude `drmrel`.
   * Three files are converted but **not compared**: `syncml-012.xml`,
     `syncml-013.xml`, `activesync-032-formatted-base64.xml` (CDATA/base64
     re-formatting makes text comparison impossible).
   * `normalize_xml.pl` (must be ported, it is the definition of "equal"):
     drops comments; deletes `xmlns` attributes; re-indents by 2 spaces;
     expands `<a/>` into `<a>` + `</a>`; escapes `"` `'` `<` `>` in text as
     entities; trims trailing whitespace per text line; uppercases the
     `encoding` in the XML declaration and adds `encoding="UTF-8"` if absent;
     strips a `[<?...?>]` internal subset from the DOCTYPE; and honours a
     `<!-- EXPECTED ::= value -->` comment, which replaces the *next* text
     node (used by `wv-021/022/023/106/107` because WV integers and datetimes
     are normalised by the codec). Comparison is `diff -b`.
   * Baseline with the C tools at this tag: 215 SUCCEEDED, 3 CDATA-skipped,
     3 drmrel FAILED (expected). Everything else must pass in Elixir too.

2. **`test/api/`: 8 `check`-based C unit tests** (1100 lines). Portable ones:
   `base64` (encode/decode incl. empty/NULL edge cases), `charset`
   (name↔MIB for UTF-8, UTF-16, ISO-8859-1, US-ASCII), `errors` (every code
   has a message; `BAD_DATETIME` message contains no `%`; unknown code →
   "Unknown Error Code"), `parser_internals` (OMA datetime opaque decoding:
   7/6/5/4-byte inputs → `2002-04-16T06:40:12Z` / `…06:40:00Z` / `…06:00:00Z`
   / `…00:00:00Z`; 3 bytes → bad-datetime error), `encoder_internals`
   (building XML with no language → lang-table-undefined error), `conv`
   (NULL params → bad-parameter). `buffers` and `lists` test C containers and
   are mostly not applicable, except `test_conversion_base64`,
   `test_conversion_hex`, `test_shrink_blanks`, `test_strip_blanks`,
   `test_split_words` whose *semantics* matter to the encoder.

3. **`test/fuzz/`: 3 crash reproducers** (`.fuzz` binaries, 150–2426 bytes).
   Contract: `wbxml2xml` must return an error, not crash.

### 0.4 Feasibility checks already done

* `LIBWBXML_FORCE_BUILD=true mix test` builds the NIF and passes (4 tests).
* Upstream builds with `cmake` on this machine (expat 2.7.1 from Homebrew);
  the CLI tools are at `build/tools/{xml2wbxml,wbxml2xml}` under the
  scratchpad. Sub-agents should rebuild in the repo's `_build/` or a temp dir.
* OTP's `:xmerl_sax_parser` (with `:skip_external_dtd`) parses **all 221**
  fixtures and delivers exactly the events the port needs: `startDTD
  {name, public_id, system_id}`, `startElement {uri, local, qname,
  [{uri, prefix, name, value}]}`, `startPrefixMapping`, `characters`,
  `ignorableWhitespace`, `startCDATA`/`endCDATA`, `processingInstruction`,
  `comment`. No Hex dependency for XML parsing is required.

---

## 1. Decisions to confirm before hand-off (recommendations included)

These change what sub-agents build. Defaults below are used unless overruled.

1. **Return type of `decode/1`.** Recommend returning a **binary** (UTF-8
   `String.t()`), not a charlist. Callers already doing `to_string/1` keep
   working. Breaking change → bump to `0.2.0`, note in README.
2. **Error shape.** Recommend `{:error, reason :: atom()}` using upstream's
   error names in snake_case (`:unknown_public_id`, `:strtbl_disabled`,
   `:xml_parsing_failed`, …), with `Libwbxml.Error.message/1` returning the
   upstream English text. Full list in Appendix B.
3. **Default behaviour.** Keep today's defaults exactly (encode: anonymous +
   string table + v1.3; decode: language `:activesync`, indent format with
   delta 0) so this is a drop-in replacement, and expose everything else
   through options (§2.1). Alternative: make decode auto-detect the language
   by default; not recommended because ActiveSync has no WBXML public ID, so
   the ActiveSync documents this library exists for would stop decoding.
4. **Language scope.** Port **all 29 languages** in the tables. The tables
   are generated, not hand-written, so the marginal cost is near zero and it
   keeps the upstream test suite fully applicable.
5. **Charsets.** UTF-8 and US-ASCII pass through, as today. Recommend also
   implementing ISO-8859-1, UTF-16 and UCS-2 with `:unicode` (free). Other
   charsets return `{:error, :no_charset_conv}` exactly as the current build.
6. **Licence.** The Elixir port is a derivative work of LGPL-2.1 code (and
   the vendored fixtures/tables come from it). The package currently says
   "MIT for the wrapper, LGPL for libwbxml". After the rewrite there is no
   wrapper/library split. Someone (not a sub-agent) must decide whether the
   package becomes LGPL-2.1+ or whether a clean-room approach is needed. The
   plan proceeds on the assumption the package is relicensed **LGPL-2.1-or-later**
   with attribution retained; a sub-agent will update the licence files and
   `mix.exs` accordingly in Phase 3.
7. **Differential testing against the NIF during Phase 2.** Recommend yes:
   Phase 1 renames the NIF module to `Libwbxml.Native` so the pure-Elixir
   `Libwbxml` can coexist with it until Phase 3, and a `:native`-tagged test
   compares both on every fixture and on mutated inputs. Cheap and catches
   parser divergences the fixed goldens miss.

---

## 2. Target design

### 2.1 Public API

```elixir
@spec encode(iodata(), keyword()) :: {:ok, binary()} | {:error, Libwbxml.Error.reason()}
Libwbxml.encode(xml, opts \\ [])
# :version              :"1.0" | :"1.1" | :"1.2" | :"1.3"   default :"1.3"
# :string_table         boolean                             default true
# :anonymous            boolean (omit public ID, emit 0x01)  default true   (today's NIF)
# :preserve_whitespace  boolean                             default false
# :language             atom | nil  — force instead of DOCTYPE/root detection; default nil

@spec decode(binary(), keyword()) :: {:ok, String.t()} | {:error, Libwbxml.Error.reason()}
Libwbxml.decode(wbxml, opts \\ [])
# :language             atom | nil   default :activesync   (today's NIF; nil = detect from public ID)
# :format               :indent | :compact | :canonical    default :indent
# :indent               non_neg_integer                     default 0
# :charset              atom | nil   used only if the document declares none; default nil (→ UTF-8)
# :preserve_whitespace  boolean                             default false

Libwbxml.encode!/2, Libwbxml.decode!/2  # raise Libwbxml.Error
Libwbxml.languages/0                    # list of language atoms
```

Language atoms (mirror `WBXMLLanguage`): `:wml10 :wml11 :wml12 :wml13 :wta10
:wtawml12 :channel11 :channel12 :si10 :sl10 :co10 :prov10 :emn10 :drmrel10
:ota_settings :syncml10 :devinf10 :syncml11 :devinf11 :metinf11 :syncml12
:devinf12 :metinf12 :dmddf12 :wv_csp11 :wv_csp12 :airsync :activesync :conml`.

### 2.2 Modules (all under `lib/libwbxml/`)

| Module | Ports | Responsibility |
|---|---|---|
| `Libwbxml` | `wbxml_conv.c`, NIF | Public API, option validation, wiring. |
| `Libwbxml.Error` | `wbxml_errors.c` | `reason()` atoms ↔ messages; exception struct. |
| `Libwbxml.Charset` | `wbxml_charset.c` | name↔MIB, `to_utf8/2`, `from_utf8/2`. |
| `Libwbxml.Base64` | `wbxml_base64.c` | thin wrapper over `Base` reproducing upstream's tolerance of whitespace/newlines inside base64 (activesync-032, ota icons). Verify C behaviour on invalid characters and match it. |
| `Libwbxml.Tables` | `wbxml_tables.h` lookup fns | `get(lang)`, `search(public_id, system_id, root_uri_local)`, `tag_from_xml/3`, `tag_from_token/3`, `attr_from_xml/3`, `attr_from_token/3`, `attr_value_*`, `ext_*`, `xmlns_for_page/2`, `page_for_xmlns/2`. Same prefix-matching semantics as C (`wbxml_tables_get_attr_from_xml` picks the longest matching value prefix; `wbxml_tables_get_tag_from_xml` prefers the current code page). |
| `Libwbxml.Tables.Generated.*` | `wbxml_tables.c` | **Generated** data modules, one per language family, each with `public_id/0`, `tags/0`, `namespaces/0`, `attrs/0`, `attr_values/0`, `ext_values/0` plus precomputed reverse maps. |
| `Libwbxml.Tree` | `wbxml_tree.h`, `wbxml_elt.h` | Structs: `Tree{lang, orig_charset, root}`, `Element{name, attrs, children}` where `name` is `{:token, entry}` or `{:literal, string}`, `Attribute{name, value}`, `Text{data}`, `CData{children}`, `PI{}`, `SubTree{tree}` (embedded DevInf/DDF). Helpers: `syncml_data_type/2`, `has_child_element?/1`. |
| `Libwbxml.Parser` | `wbxml_parser.c`, `wbxml_tree_clb_wbxml.c` | WBXML binary → `Tree`. Binary pattern matching, no mutable state; returns `{:error, reason}` on every malformed input (fuzz tests). |
| `Libwbxml.XML.Reader` | `wbxml_tree_clb_xml.c`, `wbxml_tree.c#wbxml_tree_from_xml` | XML → `Tree` via `:xmerl_sax_parser`. |
| `Libwbxml.XML.Writer` | XML half of `wbxml_encoder.c` (`xml_*` functions) | `Tree` → XML string in indent/compact/canonical modes. |
| `Libwbxml.Encoder` | WBXML half of `wbxml_encoder.c` (`wbxml_*`, `wbxml_strtbl_*`) | `Tree` → WBXML binary, incl. string-table construction, code-page switching, literals, attr-value tokenisation, extensions, opaque encodings. |

No runtime dependencies. Dev/test deps allowed: none required; `stream_data`
optional for the fuzz test; `benchee` optional.

### 2.3 Repository layout after the rewrite

```
lib/libwbxml.ex
lib/libwbxml/{error,charset,base64,tables,tree,parser,encoder}.ex
lib/libwbxml/xml/{reader,writer}.ex
lib/libwbxml/tables/generated/*.ex
test/libwbxml_test.exs, test/libwbxml_roundtrip_test.exs   (existing, adjusted)
test/upstream/roundtrip_test.exs        (port of launchTests.sh)
test/upstream/golden_test.exs           (byte-exact vs C output)
test/upstream/api/*_test.exs            (ports of test/api)
test/upstream/fuzz_test.exs
test/support/{normalize.ex,fixtures.ex}
test/fixtures/upstream/<dir>/…          (221 inputs + goldens + manifest)
test/fixtures/fuzz/*.fuzz
```

---

## 3. Phase 0: preparation (one agent, sequential, ~small)

**Task 0.1 — Branch and tooling script.**
* Create branch `elixir-rewrite` (no commits without the user's approval; the
  user commits).
* Add `scripts/build_upstream_tools.sh`: clones
  `https://github.com/libwbxml/libwbxml` at tag `libwbxml-0.11.10` into
  `_build/upstream/` (gitignored), runs `cmake -S … -B _build/upstream/build`
  and `cmake --build`, prints the paths of `xml2wbxml` and `wbxml2xml`. Needs
  `cmake` and expat (`brew install cmake expat`, `apt-get install cmake
  libexpat1-dev`). This script is deleted in Phase 3.
* Rename the NIF module to `Libwbxml.Native` (change `ERL_NIF_INIT` in
  `native/wbxml_nif.c`, move the `@on_load`/`load_nif` code into
  `lib/libwbxml/native.ex`) and make `Libwbxml.encode/decode` delegate to it
  for now. Existing tests must still pass. This lets Phase 2 replace
  `Libwbxml` internals while `Libwbxml.Native` stays available for
  differential tests until Phase 3.

Acceptance: `mix test` green; `scripts/build_upstream_tools.sh` produces two
working binaries.

---

## 4. Phase 1: reproduce the upstream test suite (tests must be green against the C reference)

Tasks 1.1–1.5 are independent of each other after 0.1 and can run in parallel.

**Task 1.1 — Vendor fixtures and generate goldens.** *(depends on 0.1)*
* Copy `upstream/test/tools/<dir>/*.{xml,ddf}` (not `testsuite.xml`,
  `launchTests.sh`, `normalize_xml.pl`) to `test/fixtures/upstream/<dir>/`,
  byte-for-byte. Copy the three `test/fuzz/*.fuzz` files to
  `test/fixtures/fuzz/` with short names (`sigabrt-1.fuzz`, `sigsegv-1.fuzz`,
  `sigsegv-2.fuzz`).
* Write `scripts/gen_goldens.exs` (Elixir script; deleted in Phase 3) that,
  for every fixture `B.xml`/`B.ddf`, derives the language `L` from the DOCTYPE
  (Appendix A) and runs the C tools to produce:

  | File | Command | Purpose |
  |---|---|---|
  | `B.wbxml` | `xml2wbxml -o` (defaults) | canonical encode: string table on, public ID on |
  | `B.nostrtbl.wbxml` | `xml2wbxml -n -o` | harness configuration |
  | `B.anon.wbxml` | `xml2wbxml -a -o` | today's NIF configuration |
  | `B.wbxml.xml` | `wbxml2xml [-l L only for ota, airsync, *.ddf] -o` on `B.wbxml` | canonical decode (indent, delta 0) |
  | `B.anon.wbxml.xml` | `wbxml2xml -l L -o` on `B.anon.wbxml` | today's NIF decode path (forced language) |
  | `B.wbxml.compact.xml`, `B.wbxml.canonical.xml`, `B.wbxml.indent2.xml` | `wbxml2xml -m 0`, `-m 2`, `-i 2` | format variants; **activesync, airsync, syncml, si dirs only** to limit file count |

  Also for the two existing project fixtures in `test/fixtures/*.xml`.
* Record every tool invocation's exit status in
  `test/fixtures/upstream/manifest.exs` (`%{"dir/B.xml" => %{language: :…,
  wbxml: :ok | {:error, "message"}, nostrtbl: …, …}}`). Expected failures:
  `drmrel/*` with `-n`. Anything else failing is a bug in the script.
* Commit nothing; leave generated files in the tree for the user to review.

Acceptance: manifest shows only the expected drmrel `-n` failures; re-running
the script is idempotent (byte-identical output).

**Task 1.2 — Round-trip test (port of `launchTests.sh` + `normalize_xml.pl`).**
* `test/support/normalize.ex`: faithful port of `normalize_xml.pl` (rules in
  §0.3). Unit-test it against a handful of hand-written cases including the
  `EXPECTED ::=` hook, self-closing expansion, comment stripping, and the
  `xmlns` deletion.
* `test/upstream/roundtrip_test.exs`: for each fixture (drmrel excluded, as
  upstream): `encode(xml, string_table: false)` → `decode(wbxml, language: L
  or nil per the harness rules)` → normalise both → compare with whitespace
  runs collapsed (`diff -b` semantics). For the three CDATA-skipped files
  only assert both conversions succeed.
* Until Phase 2 lands, run the same test body through the C tools (a
  `@tag :ctools` variant that shells out to the binaries from 0.1) so the
  normaliser and harness port are proven correct **before** the Elixir
  codec exists. Expected: 215 pass + 3 skipped, matching the C baseline.

**Task 1.3 — Golden tests.**
`test/upstream/golden_test.exs`, driven by the manifest: for every fixture
and every variant present, `encode(xml, opts) == File.read!(golden)` and
`decode(golden_wbxml, opts) == File.read!(golden_xml)`, byte-exact. Option
mapping: `.wbxml` → `[anonymous: false]`; `.nostrtbl.wbxml` → `[anonymous:
false, string_table: false]`; `.anon.wbxml` → `[]`; decode variants →
`[language: L | nil, format: …, indent: …]`. Mark with `@tag :golden`.
Run the `.anon.wbxml` / `.anon.wbxml.xml` subset for activesync through
`Libwbxml.Native` too, to prove the NIF and the goldens agree (they do for
the one file checked; this makes it systematic).

**Task 1.4 — API unit tests (port of `test/api`).**
One file per upstream test, same test names, under `test/upstream/api/`:
`base64_test.exs`, `charset_test.exs`, `errors_test.exs`,
`parser_internals_test.exs` (datetime opaque decoding, exposed as
`Libwbxml.Parser.decode_datetime/1`), `encoder_internals_test.exs`,
`conv_test.exs` (bad params → `{:error, :bad_parameter}` or
`ArgumentError`, pick one and document). For `buffers`, port only
`test_conversion_base64`, `test_conversion_hex`, `test_shrink_blanks`,
`test_strip_blanks`, `test_split_words` as tests of the corresponding
Elixir helpers (put the helpers in `Libwbxml.Encoder.Strings` or similar).
Write a short `test/upstream/api/README.md` listing every upstream test and
whether it was ported, adapted, or skipped and why (lists, buffer
alloc/free tests).

**Task 1.5 — Fuzz / robustness tests.**
`test/upstream/fuzz_test.exs`: the 3 upstream fuzz inputs, `<<1,2,3,4>>`,
`<<>>`, truncated versions of every golden `.wbxml` (cut at 1, 2, 3, 5, 8,
half, len-1 bytes), and random byte-flips of goldens under a fixed seed.
Contract: `decode/2` returns `{:error, _}` or `{:ok, _}`, never raises,
within a per-case timeout. With `Libwbxml.Native` available, also assert the
Elixir and C decoders agree on ok-vs-error (`@tag :native`).

**Task 1.6 — Existing tests.** Update `test/libwbxml_test.exs` and
`test/libwbxml_roundtrip_test.exs` to drop the `load_nif` setup and to
assert on the new return types once Phase 2 lands (keep `to_string/1`
tolerant assertions until then).

Phase 1 exit criteria: everything is green with `Libwbxml` delegating to the
NIF for the default path and the `:ctools` variant covering the rest;
`mix test --exclude native --exclude ctools` is the command Phase 2 agents
iterate on.

---

## 5. Phase 2: implementation

Dependency graph: 2.1 and 2.2 first (parallel); then 2.3/2.4 (decode path)
and 2.5/2.6 (encode path) in parallel; then 2.7.

**Task 2.1 — Generate the token tables.** *(independent)*
* Do **not** hand-transcribe `wbxml_tables.c`. Write `scripts/dump_tables.c`
  that links against the vendored sources with the repo's
  `native/wbxml_config.h` (all `WBXML_SUPPORT_*` on,
  `WBXML_TABLES_SEPARATE_WML_VERSIONS` off → WML 1.0–1.2 share the 1.3
  tables, exactly as the current build), walks
  `wbxml_tables_get_main()` and every per-language table until the
  terminating `NULL` entry, and prints Elixir source for
  `lib/libwbxml/tables/generated/*.ex` plus a `counts.exs` fixture
  (`%{lang => %{tags: n, attrs: n, …}}`).
* Each generated module exposes lists in table order (order matters for
  the prefix-match rules) and reverse lookup maps `%{{page, token} => entry}`.
  Entries carry: tag `{name, page, token, options}` with options as a
  MapSet of `:binary | :opaque | :cdata`; namespace `{uri, page}`; attr
  `{name, value_prefix | nil, page, token}`; attr_value `{value, page, token}`;
  ext_value `{value, token}`; public_id `{wbxml_public_id | nil, xml_public_id,
  root_element, dtd}`.
* `Libwbxml.Tables` (hand-written) implements the lookup semantics of
  `wbxml_tables.c` lines ~3700–3909 verbatim, including `search_table`'s
  three-stage search (public ID case-insensitive → system ID exact →
  namespace prefix of `uri|local` root, then root element name).
* Tests: counts match `counts.exs`; spot checks (ActiveSync `Ping` is page
  0x0D token 0x05 etc. — take five values from the C source); every
  language in `Libwbxml.languages/0` resolves. Keep `dump_tables.c` until
  Phase 3.

**Task 2.2 — Foundation modules.** *(independent)*
`Libwbxml.Error`, `Libwbxml.Charset`, `Libwbxml.Base64`, `Libwbxml.Tree`,
option parsing in `Libwbxml` (but still delegating to `Native`). Must make
Task 1.4's `errors`, `charset`, `base64` tests pass.

**Task 2.3 — WBXML parser (`Libwbxml.Parser`).** *(after 2.1, 2.2)*
Port `wbxml_parser.c` + `wbxml_tree_clb_wbxml.c` to a tree-building
recursive-descent parser over binaries. Cover: version byte (reject > 1.3
as C does — check exact behaviour), public ID as mb_u_int32 or string-table
index (index resolved *after* the string table is read), charset mb_u_int32
with `:charset` fallback then UTF-8, string table, PI, `SWITCH_PAGE` for tag
and attribute code spaces, `LITERAL`/`LITERAL_A`/`LITERAL_C`/`LITERAL_AC`,
`STR_I`/`STR_T`, `ENTITY` (→ UTF-8), `EXT_I/T/0-2` (WV extension values),
`OPAQUE` with language-specific decoding (`decode_opaque_content`,
`decode_opaque_attr_value`: SI/EMN datetime → ISO string, WV integer /
datetime, DRMREL, OTA icon → base64, ActiveSync/AirSync binary tags →
base64, SyncML `Data` carrying `application/vnd.syncml-devinf+wbxml` →
nested parse into a `SubTree`), attribute values split across tokens,
charset conversion of inline/table strings. Forced language overrides the
document's public ID; unknown public ID with no forced language →
`:unknown_public_id`. Every out-of-bounds read is an error, never a crash.
Acceptance: decode side of Task 1.3 goldens (with the Writer from 2.4),
Task 1.5, `parser_internals_test`.

**Task 2.4 — XML writer (`Libwbxml.XML.Writer`).** *(after 2.1, 2.2; can be
the same agent as 2.3)*
Port the `xml_*` half of `wbxml_encoder.c`: header + DOCTYPE from the
language's public-ID entry (PUBLIC vs SYSTEM form when the XML public ID is
empty, as OTA), `xmlns` emitted when the code page changes and for the root,
text escaping (`xml_encode_text_entities`), CDATA, PI, embedded sub-trees,
`indent`/`compact`/`canonical` modes, `indent` delta, ignorable-whitespace
rules. Build output as iodata. Acceptance: all `*.xml` goldens byte-exact.

**Task 2.5 — XML reader (`Libwbxml.XML.Reader`).** *(after 2.1, 2.2)*
Port `wbxml_tree_clb_xml.c` onto `:xmerl_sax_parser.stream/2` with
`:skip_external_dtd`, treating `characters` and `ignorableWhitespace`
identically (expat has no DTD knowledge; C decides ignorability itself).
Cover: XML declaration encoding → `orig_charset`; DOCTYPE public/system ID →
language, else root `uri|local` → language, else `:unknown_xml_language`;
element/attribute name resolution with namespace → code page; `:binary`
tags accumulate text and base64-decode it at end-element; SyncML data-type
detection (`wbxml_tree_node_get_syncml_data_type`) with the implicit CDATA
and vObject `\n`→`\r\n` hacks; embedded `syncml:devinf|DevInf` and
`syncml:dmddf1.2|MgmtTree` become `SubTree` nodes parsed with the
DevInf/DDF tables of the matching SyncML version (C re-parses raw bytes with
a synthetic DOCTYPE; the Elixir port may build the sub-tree directly from
the same event stream, which is simpler and equivalent); PIs are ignored as
in C. xmerl parse errors → `{:error, :xml_parsing_failed}`.
Acceptance: `Libwbxml.XML.Reader.read/1` on all 221 fixtures returns a tree
with the expected language (manifest) and no errors except drmrel-independent
ones; full acceptance via 2.6.

**Task 2.6 — WBXML encoder (`Libwbxml.Encoder`).** *(after 2.1, 2.2, 2.5)*
Port the `wbxml_*` half of `wbxml_encoder.c`: header (`version`, public ID
mb_u_int32, or `0x00` + string-table index of the XML public ID when the
language has no WBXML public ID, or `0x01` when anonymous; charset `0x6A`;
string-table length + bytes), string-table construction
(`wbxml_strtbl_initialize` / `collect_strings` / `collect_words` /
`check_references` / `construct` — reproduce the exact ordering rules,
because goldens are byte-exact), tags with content/attribute bits and code
page switching, literals (require string table → `:strtbl_disabled`
otherwise), attribute start tokens with value-prefix matching and
attribute-value token substitution (`wbxml_encode_value_element_buffer`),
entities, WV extension tokens and integer/datetime opaque encoding, SI/EMN
datetime opaque, DRMREL, OTA Nokia icon, ActiveSync `:binary`/`:opaque`
tags → OPAQUE, SyncML embedded DevInf/DDF sub-tree → OPAQUE containing a
complete WBXML document, empty/blank text handling under
`preserve_whitespace`. Acceptance: all `*.wbxml` goldens byte-exact
(including `.nostrtbl` and `.anon`), Task 1.2 round-trip green.

**Task 2.7 — Wire up, docs, differential run.** *(after 2.3–2.6)*
Switch `Libwbxml.encode/decode` to the pure implementation; keep
`Libwbxml.Native` only for `@tag :native` tests. Write `@moduledoc`/`@doc`
with the option tables from §2.1. Run the full suite including `:native` and
`:ctools`. Add a small `mix run` benchmark note (largest fixture is 12 KB;
pure Elixir must stay well under a millisecond per document — if not, profile
before Phase 3). Update `test/libwbxml_test.exs` to the final return types.

---

## 6. Phase 3: remove the C toolchain (one agent, sequential)

**Task 3.1 — Delete native code and build plumbing.**
`vendor/`, `native/`, `Makefile`, `checksum.exs`, `lib/libwbxml/native.ex`,
`scripts/build_upstream_tools.sh`, `scripts/gen_goldens.exs`,
`scripts/dump_tables.c`. Remove `:native`/`:ctools` tests and the
`Libwbxml.Native` references. Keep the generated tables and all fixtures.

**Task 3.2 — `mix.exs`.** Remove `compilers: [:elixir_make]`, `make_*`
keys, the `elixir_make` and `cc_precompiler` deps; run `mix deps.unlock
--unused`; package `files` → `lib`, `mix.exs`, `README.md`, `LICENSE*`,
`CHANGELOG.md`; version `0.2.0`; `licenses` per decision 6; `elixir: "~> 1.19"`
stays (no `elixirc_paths` needed). Add `docs` config for `ex_doc` (dev only).

**Task 3.3 — CI and release.** `ci.yml`: drop the apt-get expat step and
`LIBWBXML_FORCE_BUILD`; keep `mix test --warnings-as-errors` and `mix
format --check-formatted`; add `mix compile --warnings-as-errors`. Delete
`release.yml` (no precompiled artifacts any more) or reduce it to `mix
hex.build` on tags if the user wants — leave a note, don't invent a Hex
publish flow.

**Task 3.4 — Docs.** Rewrite `README.md` (no mention of NIF, elixir_make,
expat, checksum, force-build, precompiled downloads; new options; language
list; licence statement; upstream attribution and pinned tag the tables and
fixtures came from). Add `CHANGELOG.md` with the 0.2.0 breaking changes
(decode returns binary; error atoms). `.gitignore`: drop `wbxml_nif-*.tar`.
`vendor/libwbxml/VENDORED_VERSION` goes away; record the upstream commit in
the README and in a header comment of the generated tables.

Exit criteria: `mix test` passes on a machine with **no** C compiler, cmake
or expat; `mix hex.build` succeeds; `git grep -i "nif\|elixir_make\|expat\|vendor/"` is empty outside `CHANGELOG.md`.

---

## 7. Hand-off notes for every sub-agent

* Never commit or push. Never touch GitHub. Leave changes in the working tree.
* Work on branch `elixir-rewrite`. Run `mix format` before finishing.
* The C reference lives in `vendor/libwbxml/src/` until Phase 3; the upstream
  tests and tools are **not** vendored — use `scripts/build_upstream_tools.sh`
  (Task 0.1) or clone `https://github.com/libwbxml/libwbxml` at tag
  `libwbxml-0.11.10`.
* Byte-exactness is the bar for goldens. When Elixir output differs from a
  golden, the C behaviour wins unless it is a demonstrable C bug, in which
  case: keep C's behaviour, add a `# NOTE(upstream-quirk):` comment, and list
  it in the task report.
* Do not add runtime dependencies. XML parsing is `:xmerl_sax_parser`.
* Tests to iterate on: `mix test --exclude native --exclude ctools`.
  Full run: `mix test --include native --include ctools`.
* Each task report must list: files touched, tests added, test counts
  (pass/skip/fail), any upstream quirks reproduced, anything deferred.

---

## Appendix A — Language detection table for fixtures and goldens

| XML public ID (case-insensitive) | language atom | `wbxml2xml -l` |
|---|---|---|
| `-//MICROSOFT//DTD ActiveSync//EN` | `:activesync` | `ACTIVESYNC` |
| `-//AIRSYNC//DTD AirSync//EN` | `:airsync` | `AIRSYNC` |
| `-//CONML//DTD ConML//EN` | `:conml` | `CONML` |
| `-//OMA//DTD-DM-DDF 1.2//EN` | `:dmddf12` | `DMDDF12` |
| `-//OMA//DTD DRMREL 1.0//EN` | `:drmrel10` | `DRMREL10` |
| `-//WAPFORUM//DTD EMN 1.0//EN` | `:emn10` | `EMN10` |
| (none; `SYSTEM "characteristic-list.dtd"`) | `:ota_settings` | `OTA` |
| `-//WAPFORUM//DTD PROV 1.0//EN` | `:prov10` | `PROV10` |
| `-//WAPFORUM//DTD SI 1.0//EN` | `:si10` | `SI10` |
| `-//WAPFORUM//DTD SL 1.0//EN` | `:sl10` | `SL10` |
| `-//SYNCML//DTD SyncML 1.1//EN` | `:syncml11` | `SYNCML11` |
| `-//SYNCML//DTD DevInf 1.1//EN` | `:devinf11` | `DEVINF11` |
| `-//SYNCML//DTD SyncML 1.2//EN` | `:syncml12` | `SYNCML12` |
| `-//OMA//DTD WV-CSP 1.1//EN` | `:wv_csp11` | `CSP11` |

The full 29-entry list (with WBXML public IDs, root elements and DTD URLs)
is in `vendor/libwbxml/src/wbxml_tables.c` lines 55–127 and
`wbxml_tables.h` lines 53–134; the generator in Task 2.1 emits it.

## Appendix B — Error atoms (from `wbxml_errors.h`)

`:attr_table_undefined :bad_datetime :bad_parameter :internal
:lang_table_undefined :not_enough_memory :not_implemented
:tag_table_undefined :b64_enc :b64_dec :wv_datetime_format
:no_charset_conv :charset_str_len :charset_unknown :charset_conv_init
:charset_conv :charset_not_found :attr_value_table_undefined
:bad_literal_index :bad_null_terminated_string_in_string_table
:bad_opaque_length :empty_wbxml :end_of_buffer :entity_code_overflow
:ext_value_table_undefined :invalid_strtbl_index
:literal_not_null_terminated_in_string_table
:not_null_terminated_inline_string :null_parser :null_string_table
:string_expected :strtbl_length :unknown_attr :unknown_attr_value
:unknown_extension_token :unknown_extension_value :unknown_public_id
:unknown_tag :unvalid_mbuint32 :wv_integer_overflow :encoder_append_data
:strtbl_disabled :unknown_xml_language :xml_node_not_allowed
:xml_null_attr_name :xml_parsing_failed :xml_devinf_conv_failed
:no_xmlparser :xmlparser_output_utf16 :invalid_unicode`

Messages come from `wbxml_errors.c` (copy verbatim; `errors_test` checks
that none is "Unknown Error Code" and that the datetime message has no `%`).

## Appendix C — Golden file naming (Task 1.1)

```
test/fixtures/upstream/<dir>/<name>.xml                 input (verbatim upstream)
test/fixtures/upstream/<dir>/<name>.wbxml               xml2wbxml (defaults)
test/fixtures/upstream/<dir>/<name>.nostrtbl.wbxml      xml2wbxml -n
test/fixtures/upstream/<dir>/<name>.anon.wbxml          xml2wbxml -a
test/fixtures/upstream/<dir>/<name>.wbxml.xml           wbxml2xml [-l L] <name>.wbxml
test/fixtures/upstream/<dir>/<name>.anon.wbxml.xml      wbxml2xml -l L <name>.anon.wbxml
test/fixtures/upstream/<dir>/<name>.wbxml.compact.xml   wbxml2xml -m 0      (subset of dirs)
test/fixtures/upstream/<dir>/<name>.wbxml.canonical.xml wbxml2xml -m 2      (subset)
test/fixtures/upstream/<dir>/<name>.wbxml.indent2.xml   wbxml2xml -i 2      (subset)
test/fixtures/upstream/manifest.exs                     language + tool results per fixture
```
