defmodule Libwbxml.Upstream.NormalizeTest do
  @moduledoc """
  Tests for `Libwbxml.TestNormalize`, the port of upstream
  `test/tools/normalize_xml.pl`.

  The hand-written expectations below were all produced by running the Perl
  script itself on the same input, quirks included -- most visibly the newline that the script leaves inside
  `encoding="UTF-8\\n"` (see the module doc of `Libwbxml.TestNormalize`).
  """

  use ExUnit.Case, async: true

  alias Libwbxml.TestNormalize

  import TestNormalize, only: [normalize: 1, normalize: 2, equal?: 2, diff: 2]

  @decl "<?xml version=\"1.0\" encoding=\"UTF-8\n\"?>\n"

  describe "normalize/2 prologue" do
    test "adds encoding=\"UTF-8\" when the declaration has none" do
      assert normalize("<?xml version=\"1.0\"?>\n<a/>\n") == @decl <> "<a>\n</a>\n"
    end

    test "upper-cases an existing encoding (keeping the trailing newline, as upstream)" do
      assert normalize("<?xml version=\"1.0\" encoding=\"iso-8859-1\"?>\n<a/>\n") ==
               "<?xml version=\"1.0\" encoding=\"ISO-8859-1\n\"?>\n<a>\n</a>\n"
    end

    test "appends the default encoding after other declaration attributes" do
      assert normalize("<?xml version='1.0' standalone=\"yes\"?>\n<a/>\n") ==
               "<?xml version='1.0' standalone=\"yes\" encoding=\"UTF-8\n\"?>\n<a>\n</a>\n"
    end

    test "strips a [<?…?>] internal subset from the DOCTYPE" do
      xml =
        "<?xml version=\"1.0\"?>\n" <>
          "<!DOCTYPE a PUBLIC \"-//X//DTD a//EN\" \"http://x/a.dtd\" [<?oma-dm-ddf-ver 1.2?>]>\n" <>
          "<a/>\n"

      assert normalize(xml) ==
               @decl <>
                 "<!DOCTYPE a PUBLIC \"-//X//DTD a//EN\" \"http://x/a.dtd\">\n<a>\n</a>\n"
    end

    test "joins a multi-line DOCTYPE into one line" do
      xml =
        "<?xml version=\"1.0\"?>\n" <>
          "<!DOCTYPE si PUBLIC \"-//WAPFORUM//DTD SI 1.0//EN\"\n" <>
          "\t\t\"http://www.wapforum.org/DTD/si.dtd\">\n" <>
          "<si>\n <indication>x</indication>\n</si>\n"

      assert normalize(xml) ==
               @decl <>
                 "<!DOCTYPE si PUBLIC \"-//WAPFORUM//DTD SI 1.0//EN\" \"http://www.wapforum.org/DTD/si.dtd\">\n" <>
                 "<si>\n  <indication>\n    x\n  </indication>\n</si>\n"
    end

    test "drops comments and blank lines before the root element" do
      assert normalize("\n\n<?xml version=\"1.0\"?>\n\n<!-- c -->\n\n<a/>\n") ==
               @decl <> "<a>\n</a>\n"

      assert normalize("<!-- top -->\n<?xml version=\"1.0\"?>\n<!-- multi\nline -->\n<a/>\n") ==
               @decl <> "<a>\n</a>\n"
    end

    test "works without an XML declaration" do
      assert normalize("<a>\n<b>t</b>\n</a>\n") == "<a>\n  <b>\n    t\n  </b>\n</a>\n"
    end

    test "handles CRLF line endings" do
      xml =
        "<?xml version=\"1.0\"?>\r\n<!DOCTYPE a SYSTEM \"a.dtd\">\r\n<a>\r\n  <b>t</b>\r\n</a>\r\n"

      assert normalize(xml) ==
               @decl <> "<!DOCTYPE a SYSTEM \"a.dtd\">\n<a>\n  <b>\n    t\n  </b>\n</a>\n"
    end
  end

  describe "normalize/2 tree" do
    test "re-indents by two spaces per depth, one node per line" do
      assert normalize("<?xml version=\"1.0\"?>\n<a>\n<b>\n<c>t</c>\n</b>\n</a>\n") ==
               @decl <> "<a>\n  <b>\n    <c>\n      t\n    </c>\n  </b>\n</a>\n"
    end

    test "expands self-closing elements" do
      assert normalize(
               "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<a><b/><c x=\"1\" /><d></d></a>\n"
             ) ==
               @decl <>
                 "<a>\n  <b>\n  </b>\n  <c x=\"1\">\n  </c>\n  <d>\n  </d>\n</a>\n"
    end

    test "strips comments inside the tree, splitting the surrounding text" do
      assert normalize("<?xml version=\"1.0\"?>\n<a><!-- inline -->x<!-- y --> z</a>\n") ==
               @decl <> "<a>\n  x\n  z\n</a>\n"
    end

    test "EXPECTED ::= replaces the next text node terminated by a tag" do
      xml =
        "<?xml version=\"1.0\"?>\n<a>\n  <!-- EXPECTED ::= 42 -->\n  <b>0x2A</b>\n  <c>keep</c>\n</a>\n"

      assert normalize(xml) ==
               @decl <> "<a>\n  <b>\n    42\n  </b>\n  <c>\n    keep\n  </c>\n</a>\n"
    end

    test "EXPECTED ::= survives a text node terminated by a newline (upstream quirk)" do
      xml =
        "<?xml version=\"1.0\"?>\n<a>\n  <!-- EXPECTED ::= 42 -->\n" <>
          "  <b>text ends with newline\n  </b>\n  <c>replaced</c>\n</a>\n"

      assert normalize(xml) ==
               @decl <>
                 "<a>\n  <b>\n    text ends with newline\n  </b>\n  <c>\n    42\n  </c>\n</a>\n"
    end

    test "deletes xmlns attributes (and anything whose name starts with xmlns)" do
      xml =
        "<?xml version=\"1.0\"?>\n<a xmlns=\"urn:x\" b='2'><c xmlns='urn:y'/><d xmlnsfoo=\"q\" e=\"f\"/></a>\n"

      assert normalize(xml) ==
               @decl <> "<a b='2'>\n  <c>\n  </c>\n  <d e=\"f\">\n  </d>\n</a>\n"
    end

    test "delete_attribute: nil keeps xmlns" do
      assert normalize("<?xml version=\"1.0\"?>\n<a xmlns=\"urn:x\"/>\n", delete_attribute: nil) ==
               @decl <> "<a xmlns=\"urn:x\">\n</a>\n"
    end

    test "prefixed xmlns:… is mangled, not deleted (upstream quirk)" do
      xml =
        "<?xml version=\"1.0\"?>\n<o-ex:rights xmlns:o-ex=\"http://x\" xmlns:o-dd=\"http://y\">" <>
          "<o-dd:uid>1</o-dd:uid></o-ex:rights>\n"

      assert normalize(xml) ==
               @decl <>
                 "<oexrights mlnsoex=\"http://x\" mlnsodd=\"http://y\">\n  <odduid>\n    1\n  </odduid>\n</oexrights>\n"
    end

    test "escapes quotes, apostrophes and > in text, except the first byte (upstream quirk)" do
      xml = "<?xml version=\"1.0\"?>\n<a>\"quoted\" 'apos' 1 > 0 &amp; more</a>\n<b>>first</b>\n"

      assert normalize(xml) ==
               @decl <>
                 "<a>\n  \"quoted&quot; &apos;apos&apos; 1 &gt; 0 &amp; more\n</a>\n<b>\n  >first\n</b>\n"
    end

    test "trims trailing whitespace of every text line, drops CR and blank lines" do
      xml = "<?xml version=\"1.0\"?>\n<a>line one   \n   line two\r\n\n  line three</a>\n"
      assert normalize(xml) == @decl <> "<a>\n  line one\n  line two\n  line three\n</a>\n"
    end

    test "copies CDATA sections verbatim" do
      assert normalize("<?xml version=\"1.0\"?>\n<a><b><![CDATA[<x>\n  &amp; ]]></b></a>\n") ==
               @decl <> "<a>\n  <b>\n    <![CDATA[<x>\n  &amp; ]]>\n  </b>\n</a>\n"
    end

    test "re-emits attributes with one space each, values verbatim, tag whitespace dropped" do
      assert normalize(
               "<?xml version=\"1.0\"?>\n<a\n  x=\"1\"\n  y = '2'\n  data-z=\"3\"\n>t</a>\n"
             ) ==
               @decl <> "<a x=\"1\" y='2' dataz=\"3\">\n  t\n</a>\n"

      assert normalize("<?xml version=\"1.0\"?>\n<a x=\"a>b\" y='c<d'>t</a>\n") ==
               @decl <> "<a x=\"a>b\" y='c<d'>\n  t\n</a>\n"
    end

    test "drops non [a-zA-Z0-9_] bytes from element and attribute names (upstream quirk)" do
      assert normalize("<?xml version=\"1.0\"?>\n<a-b.c:d e-f=\"1\"><g/></a-b.c:d>\n") ==
               @decl <> "<abcd ef=\"1\">\n  <g>\n  </g>\n</abcd>\n"
    end

    test "input without a trailing newline" do
      assert normalize("<?xml version=\"1.0\"?>\n<a>t</a>") == @decl <> "<a>\n  t\n</a>\n"
    end

    test "aborts on what the Perl script dies on" do
      assert_raise ArgumentError, ~r/must be a tag or a comment/, fn ->
        normalize("<?xml version=\"1.0\"?>\n<a><1/></a>\n")
      end

      assert_raise ArgumentError, ~r/Only comments and CDATA sections/, fn ->
        normalize("<?xml version=\"1.0\"?>\n<a><!DOCTYPE x></a>\n")
      end

      assert_raise ArgumentError, fn -> normalize("") end

      assert_raise ArgumentError, fn ->
        normalize("<?xml version=\"1.0\"?>\n<!-- never closed\n")
      end
    end
  end

  describe "equal?/2 (diff -b semantics)" do
    test "ignores changes in the amount of whitespace and trailing whitespace" do
      assert equal?("a  b\n", "a b\n")
      assert equal?("a\tb  \n", "a b\n")
      assert equal?("  a\n", "\ta\n")
      assert equal?("a\n  \n", "a\n\n")
    end

    test "does not ignore whitespace presence, blank lines or a missing final newline" do
      refute equal?("  a\n", "a\n")
      refute equal?("a\n\nb\n", "a\nb\n")
      refute equal?("a\n", "a")
      refute equal?("a\n", "b\n")
    end
  end

  describe "diff/2" do
    test "is empty for equal inputs" do
      assert diff("a\n  b\n", "a\n b\n") == ""
    end

    test "shows the first mismatching lines with context" do
      d = diff("<a>\n  <b>\n    1\n  </b>\n</a>\n", "<a>\n  <b>\n    2\n  </b>\n</a>\n")
      assert d =~ ~r/^-\s+3\s+1$/m
      assert d =~ ~r/^\+\s+3\s+2$/m
      assert d =~ ~r/^\s+2\s+<b>$/m
    end
  end
end
