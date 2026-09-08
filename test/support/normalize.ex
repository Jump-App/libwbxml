defmodule Libwbxml.TestNormalize do
  @moduledoc """
  Port of upstream `test/tools/normalize_xml.pl` (libwbxml 0.11.10), the
  script that defines "equal" for the upstream round-trip test suite, plus
  `diff -b` style comparison helpers.

  The Perl script is not an XML parser: it is a line-oriented prologue
  handler followed by a byte-oriented state machine with regex helpers. This
  module reproduces it rule for rule, including its quirks, so that the
  Elixir round-trip test accepts exactly what upstream accepts. Both the
  original document and the decoded one are normalised the same way, so the
  quirks never affect a comparison, but the port is kept byte-exact with the
  Perl output so it can be cross-checked (see `test/upstream/normalize_test.exs`).

  Rules reproduced (numbers refer to sections of the Perl script):

  Prologue (line oriented, until the first line matching `^\\s*<[a-zA-Z]`):
    * an XML declaration gets `encoding="UTF-8"` appended when it has no
      `encoding`, and the encoding value is upper-cased (ASCII only). Quirk:
      the value is extracted with a regex that keeps the line's trailing
      newline, so the output is `encoding="UTF-8\\n"?>` -- a newline inside
      the quotes. Reproduced.
    * a `<!DOCTYPE …>` has its first ` [<?…?>]` internal subset removed;
      multi-line declarations, DOCTYPEs and comments are joined into one
      line with every newline run (plus surrounding blanks) replaced by one
      space.
    * comments and anything else are dropped; every emitted line has its
      trailing whitespace replaced by a single `\\n`.

  Tree (byte oriented):
    * leading whitespace is dropped and elements are re-indented by two
      spaces per depth; every start tag, end tag, text line and CDATA
      section ends up on its own line.
    * `<a …/>` is expanded into `<a …>` and `</a>` (using the element name
      as read, see below).
    * comments are dropped; a comment of the form
      `<!-- EXPECTED ::= value -->` records `value`, which replaces the next
      text node *that is terminated by a tag* (a text node terminated by a
      newline is emitted unchanged and the pending value survives).
    * text: `"`, `'` and `>` are escaped as `&quot;`, `&apos;` and `&gt;`
      -- except for the first byte of a text node, which is copied raw;
      `\\r` is dropped; trailing whitespace of every text line is trimmed.
      Text that spans several lines is emitted as several lines, each
      indented. `&` is never touched (the script relies on it being
      `&amp;` already).
    * element and attribute names keep only `[a-zA-Z0-9_]`; every other
      byte (`-`, `:`, `.`) is silently dropped (`<o-ex:rights>` becomes
      `<oexrights>`).
    * attributes are re-emitted as ` name="value"` / ` name='value'` with
      exactly one space before each; the value is copied verbatim (no
      escaping, newlines included). Whitespace inside a tag outside of a
      quoted value is dropped.
    * `--delete-attribute NAME` (default `xmlns`, as in `launchTests.sh`)
      drops an attribute whose name *starts with* NAME together with its
      quoted value. Quirk: the attribute name is consumed with
      `^[a-zA-Z_1-9]*=`, so a name containing `:` or `0` (e.g. `xmlns:o-ex`)
      does not match; then only the first byte of the name is dropped and
      the rest is emitted as a normal attribute (`mlnsoex="…"`). Reproduced.
    * CDATA sections are emitted as an indented `<![CDATA[`, the content
      verbatim (newlines included), and `]]>` followed by a newline.
    * `<` followed by anything other than a letter, `/`, `!--` or `![CDATA[`
      aborts the script; the port raises `ArgumentError` with the same
      message.
    * the tree phase is fed line by line, exactly like the Perl `substr`
      loop, so look-ahead (`-->`, `]]>`, the `>` after a self-closing `/`,
      the deleted attribute's value) never crosses a line boundary.
  """

  @ws [?\s, ?\t, ?\n, ?\v, ?\f, ?\r]

  @type opts :: [delete_attribute: String.t() | nil]

  @doc """
  Normalises `xml` (a binary) the way `normalize_xml.pl --delete-attribute
  xmlns` does. Pass `delete_attribute: nil` to mimic a run without that
  option, or another attribute name.
  """
  @spec normalize(binary(), opts()) :: binary()
  def normalize(xml, opts \\ []) when is_binary(xml) do
    ignore =
      case Keyword.get(opts, :delete_attribute, "xmlns") do
        nil -> ""
        name when is_binary(name) -> name
      end

    lines = split_lines(xml)

    if lines == [] do
      raise ArgumentError, "normalize_xml.pl: the original file is empty"
    end

    {line, rest, out} = prologue(lines, [])
    out = tree(%{line: line, rest: rest, out: out, ignore: ignore})
    out |> Enum.reverse() |> IO.iodata_to_binary()
  end

  # Perl `readline` with the default `$/`: every line keeps its "\n"; the last
  # line may lack one; an empty trailing segment is EOF, not a line.
  defp split_lines(bin) do
    bin
    |> String.split("\n")
    |> Enum.with_index()
    |> then(fn parts ->
      n = length(parts)

      parts
      |> Enum.map(fn {part, i} -> if i == n - 1, do: part, else: part <> "\n" end)
      |> Enum.reject(&(&1 == ""))
    end)
  end

  # --------------------------------------------------------------------------
  # Prologue: line oriented state machine (states IGNORE, ENC_OPEN, DTD_OPEN,
  # COMMENT_OPEN, WRITE, XML_TREE).
  # --------------------------------------------------------------------------

  defp prologue([line | rest], out), do: prologue_loop(:ignore, line, rest, out)

  defp prologue_loop(state, line, rest, out) do
    # XML detection
    state =
      if state == :ignore and Regex.match?(~r/^\s*<[a-zA-Z]/, line), do: :xml_tree, else: state

    # version and encoding detection
    state = if state == :ignore and Regex.match?(~r/^\s*<\?/, line), do: :enc_open, else: state

    line =
      if state == :enc_open and Regex.match?(~r/^\s*<\?.*\?>\s*$/, line) and
           not Regex.match?(~r/\sencoding="[^"]*"/, line) do
        # add default encoding
        Regex.replace(~r/\s*\?>\s*$/, line, " encoding=\"UTF-8\"?>\n", global: false)
      else
        line
      end

    {state, line} =
      if state == :enc_open and Regex.match?(~r/\?>\s*$/, line) do
        # uppercase encoding. `.*` does not cross the trailing newline, so the
        # extracted value keeps it (upstream quirk, reproduced on purpose).
        encoding =
          Regex.replace(~r/.*\sencoding="([^"]*)".*/, line, "\\1", global: false)
          |> String.upcase(:ascii)

        line =
          Regex.replace(
            ~r/\sencoding="[^"]*"/,
            line,
            fn _ -> " encoding=\"" <> encoding <> "\"" end,
            global: false
          )

        {:write, line}
      else
        {state, line}
      end

    # DTD detection
    state =
      if state == :ignore and Regex.match?(~r/^\s*<!DOCTYPE/, line), do: :dtd_open, else: state

    line =
      if state == :dtd_open and Regex.match?(~r/\s\[<\?.*\?>\]/, line) do
        # such special XML stuff is lost in WBXML
        Regex.replace(~r/\s\[<\?.*\?>\]/, line, "", global: false)
      else
        line
      end

    state = if state == :dtd_open and Regex.match?(~r/>\s*$/, line), do: :write, else: state

    # comment detection
    state =
      if state == :ignore and Regex.match?(~r/^\s*<!--/, line), do: :comment_open, else: state

    state =
      if state == :comment_open and Regex.match?(~r/-->\s*$/, line), do: :ignore, else: state

    # handle data
    {state, line, rest, out} =
      case state do
        :ignore ->
          {line, rest} = next_line!(rest)
          {:ignore, line, rest, out}

        :write ->
          out = [trim_trailing_ws(line) <> "\n" | out]
          {line, rest} = next_line!(rest)
          {:ignore, line, rest, out}

        open when open in [:enc_open, :dtd_open, :comment_open] ->
          {next, rest} = next_line!(rest)
          line = Regex.replace(~r/\s*[\n\r]+\s*/s, line <> next, " ") <> "\n"
          {open, line, rest, out}

        :xml_tree ->
          {:xml_tree, line, rest, out}
      end

    if state == :xml_tree do
      {line, rest, out}
    else
      prologue_loop(state, line, rest, out)
    end
  end

  defp next_line!([line | rest]), do: {line, rest}

  defp next_line!([]) do
    # Perl: `$line = <$ORG_FD>` returns undef and the next regex match dies
    # under `warnings FATAL`.
    raise ArgumentError, "normalize_xml.pl: reached end of file before the XML tree"
  end

  # `s{[\s\r\n]*$}{\n}s`: strip the trailing whitespace run (newline included).
  defp trim_trailing_ws(bin), do: Regex.replace(~r/[\s\r\n]*$/s, bin, "", global: false)

  # --------------------------------------------------------------------------
  # Tree: byte oriented state machine.
  # --------------------------------------------------------------------------

  defp tree(%{line: line, rest: rest} = st) do
    st = Map.merge(%{state: :neutral, indent: 0, text: "", element: "", expected: ""}, st)
    tree_loop(%{st | line: line, rest: rest})
  end

  defp tree_loop(%{line: "", rest: []} = st), do: st.out

  defp tree_loop(%{line: "", rest: [line | rest]} = st) do
    tree_loop(%{st | line: line, rest: rest})
  end

  defp tree_loop(%{line: <<char, line::binary>>} = st) do
    st = %{st | line: line}

    # reset text state
    st =
      if st.state == :text_newline and char not in @ws, do: %{st | state: :neutral}, else: st

    # handle comment or element which starts in a text line
    st =
      if st.state == :text and char == ?< do
        {text, expected} =
          if st.expected != "", do: {st.expected, ""}, else: {st.text, st.expected}

        text = Regex.replace(~r/\s*$/, text, "", global: false)
        %{st | out: [text <> "\n" | st.out], state: :neutral, text: text, expected: expected}
      else
        st
      end

    # detect and read attribute (the non-ignored branch falls through into
    # the ATTRIBUTE_NAME rules)
    {st, char, handled} = potential_attribute(st, char)

    st =
      if handled do
        st
      else
        step(st, char)
      end

    tree_loop(st)
  end

  defp potential_attribute(%{state: :potential_attribute} = st, char)
       when char in ?a..?z or char in ?A..?Z or char in ?0..?9 or char == ?_ do
    ignore = st.ignore

    if ignore != "" and :binary.first(ignore) == char and
         String.starts_with?(st.line, binary_part(ignore, 1, byte_size(ignore) - 1)) do
      # let's ignore the attribute
      line = Regex.replace(~r/^[a-zA-Z_1-9]*=/, st.line, "", global: false)

      line =
        if String.starts_with?(line, "'") do
          Regex.replace(~r/^'[^']*'/, line, "", global: false)
        else
          Regex.replace(~r/^"[^"]*"/, line, "", global: false)
        end

      {%{st | line: line}, char, true}
    else
      {%{st | state: :attribute_name, out: [" " | st.out]}, char, false}
    end
  end

  defp potential_attribute(st, char), do: {st, char, false}

  # try to handle a new comment or element
  defp step(%{state: :neutral} = st, ?<) do
    if st.line == "" do
      raise ArgumentError, "A standalone smaller than \"<\" sign is not allowed in XML."
    end

    <<char, line::binary>> = st.line
    st = %{st | line: line}

    cond do
      char == ?! ->
        cond do
          String.starts_with?(line, "--") ->
            %{st | line: binary_part(line, 2, byte_size(line) - 2), state: :comment, text: ""}

          String.starts_with?(line, "[CDATA[") ->
            %{
              st
              | line: binary_part(line, 7, byte_size(line) - 7),
                out: ["<![CDATA[", indent(st) | st.out],
                state: :cdata
            }

          true ->
            raise ArgumentError,
                  "Only comments and CDATA sections are supported and not with '<!#{line}'."
        end

      char in ?a..?z or char in ?A..?Z ->
        %{
          st
          | out: ["<" <> <<char>>, indent(st) | st.out],
            indent: st.indent + 1,
            element: <<char>>,
            state: :element
        }

      char == ?/ ->
        st = %{st | indent: st.indent - 1}
        %{st | out: ["</", indent(st) | st.out], state: :element}

      true ->
        raise ArgumentError, "A smaller than \"<\" sign must be a tag or a comment."
    end
  end

  # ignore comments
  defp step(%{state: :comment} = st, char) do
    if char == ?- and String.starts_with?(st.line, "->") do
      st = %{st | line: binary_part(st.line, 2, byte_size(st.line) - 2), state: :neutral}

      # check if this is a special action configuration
      if Regex.match?(~r/^\sEXPECTED\s::=\s.*\s$/, st.text) do
        expected = Regex.replace(~r/^\sEXPECTED\s::=\s(.*)\s$/, st.text, "\\1", global: false)
        %{st | expected: expected, text: ""}
      else
        st
      end
    else
      %{st | text: st.text <> <<char>>}
    end
  end

  # read and write text data
  defp step(%{state: :neutral} = st, char) when char in @ws, do: st

  defp step(%{state: :neutral} = st, char) do
    %{st | out: [indent(st) | st.out], text: <<char>>, state: :text}
  end

  defp step(%{state: :text} = st, ?\r), do: st

  defp step(%{state: :text} = st, ?\n) do
    text = Regex.replace(~r/\s*$/, st.text, "", global: false)
    %{st | out: [text <> "\n" | st.out], text: text, state: :text_newline}
  end

  defp step(%{state: :text} = st, ?"), do: %{st | text: st.text <> "&quot;"}
  defp step(%{state: :text} = st, ?'), do: %{st | text: st.text <> "&apos;"}
  defp step(%{state: :text} = st, ?<), do: %{st | text: st.text <> "&lt;"}
  defp step(%{state: :text} = st, ?>), do: %{st | text: st.text <> "&gt;"}
  defp step(%{state: :text} = st, char), do: %{st | text: st.text <> <<char>>}

  defp step(%{state: :text_newline} = st, _char), do: st

  # read element name
  defp step(%{state: :element} = st, char)
       when char in ?a..?z or char in ?A..?Z or char in ?0..?9 or char == ?_ do
    %{st | out: [<<char>> | st.out], element: st.element <> <<char>>}
  end

  # detect space for potential attribute
  defp step(%{state: :element} = st, char) when char in @ws do
    %{st | state: :potential_attribute}
  end

  defp step(%{state: :attribute_name} = st, char)
       when char in ?a..?z or char in ?A..?Z or char in ?0..?9 or char == ?_ do
    %{st | out: [<<char>> | st.out]}
  end

  defp step(%{state: :attribute_name} = st, ?=) do
    %{st | out: ["=" | st.out], state: :attribute_assign}
  end

  defp step(%{state: :attribute_assign} = st, ?") do
    %{st | out: ["\"" | st.out], state: :attribute_value_quot}
  end

  defp step(%{state: :attribute_value_quot} = st, ?") do
    %{st | out: ["\"" | st.out], state: :potential_attribute}
  end

  defp step(%{state: :attribute_value_quot} = st, char), do: %{st | out: [<<char>> | st.out]}

  defp step(%{state: :attribute_assign} = st, ?') do
    %{st | out: ["'" | st.out], state: :attribute_value_apos}
  end

  defp step(%{state: :attribute_value_apos} = st, ?') do
    %{st | out: ["'" | st.out], state: :potential_attribute}
  end

  defp step(%{state: :attribute_value_apos} = st, char), do: %{st | out: [<<char>> | st.out]}

  # handle standalone element
  defp step(%{state: state} = st, ?/) when state in [:element, :potential_attribute] do
    # consume the closing ">" and add the complete closing tag
    line = Regex.replace(~r/^\s*>/, st.line, "", global: false)
    st = %{st | line: line, indent: st.indent - 1}
    %{st | out: ["</" <> st.element <> ">\n", indent(st), ">\n" | st.out], state: :neutral}
  end

  # read element end
  defp step(%{state: state} = st, ?>) when state in [:element, :potential_attribute] do
    %{st | out: [">\n" | st.out], state: :neutral}
  end

  # handle CDATA
  defp step(%{state: :cdata} = st, ?]) do
    if String.starts_with?(st.line, "]>") do
      %{
        st
        | line: binary_part(st.line, 2, byte_size(st.line) - 2),
          out: ["]]>\n" | st.out],
          state: :neutral
      }
    else
      %{st | out: ["]" | st.out]}
    end
  end

  defp step(%{state: :cdata} = st, char), do: %{st | out: [<<char>> | st.out]}

  # anything else is silently dropped by the Perl loop
  defp step(st, _char), do: st

  defp indent(%{indent: n}) when n <= 0, do: ""
  defp indent(%{indent: n}), do: String.duplicate("  ", n)

  # --------------------------------------------------------------------------
  # `diff -b` semantics
  # --------------------------------------------------------------------------

  @doc """
  True when `a` and `b` are equal under `diff -b`: whitespace at the end of a
  line is ignored and every other run of blanks compares equal to any other
  run of blanks. Blank lines still count (no `-B`), and a missing final
  newline still counts, as in `diff`.
  """
  @spec equal?(binary(), binary()) :: boolean()
  def equal?(a, b) when is_binary(a) and is_binary(b) do
    canonical_lines(a) == canonical_lines(b)
  end

  @doc """
  Readable line diff between `a` and `b` under `diff -b` semantics, meant for
  assertion messages: `-` lines come from `a`, `+` lines from `b`, with two
  lines of context and at most `:max_changes` changed lines (default 40).
  Returns `""` when the two are `equal?/2`.
  """
  @spec diff(binary(), binary(), keyword()) :: String.t()
  def diff(a, b, opts \\ []) when is_binary(a) and is_binary(b) do
    max_changes = Keyword.get(opts, :max_changes, 40)
    la = canonical_lines(a)
    lb = canonical_lines(b)

    if la == lb do
      ""
    else
      script = List.myers_difference(la, lb)
      render_diff(script, max_changes)
    end
  end

  defp canonical_lines(bin) do
    bin
    |> String.split("\n")
    |> Enum.map(&canonical_line/1)
  end

  defp canonical_line(line) do
    collapsed = Regex.replace(~r/[ \t\v\f\r]+/, line, " ")

    if String.ends_with?(collapsed, " ") do
      binary_part(collapsed, 0, byte_size(collapsed) - 1)
    else
      collapsed
    end
  end

  defp render_diff(script, max_changes) do
    last = length(script) - 1

    {lines, _la, _lb, _changes, truncated} =
      script
      |> Enum.with_index()
      |> Enum.reduce({[], 1, 1, 0, false}, fn
        {{:eq, ls}, i}, {acc, la, lb, changes, truncated} ->
          n = length(ls)

          shown =
            cond do
              i == 0 ->
                ls |> Enum.with_index(la) |> Enum.take(-2)

              i == last ->
                ls |> Enum.with_index(la) |> Enum.take(2)

              n > 5 ->
                (ls |> Enum.with_index(la) |> Enum.take(2)) ++
                  [:gap] ++ (ls |> Enum.with_index(la) |> Enum.take(-2))

              true ->
                ls |> Enum.with_index(la)
            end

          rendered =
            Enum.map(shown, fn
              :gap -> "  ..."
              {l, no} -> "  #{pad(no)}  #{inspect_line(l)}"
            end)

          {acc ++ rendered, la + n, lb + n, changes, truncated}

        {{:del, ls}, _i}, {acc, la, lb, changes, truncated} ->
          {rendered, changes, truncated} =
            change_lines(ls, la, "-", changes, max_changes, truncated)

          {acc ++ rendered, la + length(ls), lb, changes, truncated}

        {{:ins, ls}, _i}, {acc, la, lb, changes, truncated} ->
          {rendered, changes, truncated} =
            change_lines(ls, lb, "+", changes, max_changes, truncated)

          {acc ++ rendered, la, lb + length(ls), changes, truncated}
      end)

    header = "--- expected (original, normalised)\n+++ actual (round-tripped, normalised)\n"

    header <>
      Enum.join(lines, "\n") <> if(truncated, do: "\n  ... (more changes not shown)", else: "")
  end

  defp change_lines(ls, start, sign, changes, max_changes, truncated) do
    ls
    |> Enum.with_index(start)
    |> Enum.reduce({[], changes, truncated}, fn {l, no}, {acc, changes, truncated} ->
      if changes >= max_changes do
        {acc, changes, true}
      else
        {acc ++ ["#{sign} #{pad(no)}  #{inspect_line(l)}"], changes + 1, truncated}
      end
    end)
  end

  defp pad(no), do: String.pad_leading(Integer.to_string(no), 4)

  defp inspect_line(line) do
    if String.valid?(line), do: line, else: inspect(line)
  end
end
