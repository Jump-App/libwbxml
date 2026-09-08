defmodule Libwbxml.TestFixtures do
  @moduledoc """
  Access to the vendored upstream fixtures and their goldens.

  The manifest (`test/fixtures/upstream/manifest.exs`) was generated once
  from the upstream C reference tools and is frozen; its header documents the
  golden naming scheme.
  """

  @root Path.expand("../..", __DIR__)
  @manifest_path Path.join(@root, "test/fixtures/upstream/manifest.exs")

  @doc "Repository root."
  def root, do: @root

  @doc "The manifest as a map of `\"dir/name.xml\" => %{...}`, keys sorted."
  def manifest do
    {manifest, _} = Code.eval_file(@manifest_path)
    manifest
  end

  @doc "Manifest entries as a sorted list of `{key, entry}`."
  def entries, do: manifest() |> Enum.sort_by(&elem(&1, 0))

  @doc "Absolute path of the fixture input named by a manifest entry."
  def input_path(%{path: path}), do: Path.join(@root, path)

  @doc """
  Absolute path of a golden variant for a manifest entry.

  `variant` is one of `:wbxml`, `:nostrtbl`, `:anon`, `:wbxml_xml`,
  `:anon_wbxml_xml`, `:compact`, `:canonical`, `:indent2`.
  """
  def golden_path(%{path: path}, variant) do
    base = Path.join(@root, path)
    stem = Path.rootname(base)

    suffix =
      case variant do
        :wbxml -> ".wbxml"
        :nostrtbl -> ".nostrtbl.wbxml"
        :anon -> ".anon.wbxml"
        :wbxml_xml -> ".wbxml.xml"
        :anon_wbxml_xml -> ".anon.wbxml.xml"
        :compact -> ".wbxml.compact.xml"
        :canonical -> ".wbxml.canonical.xml"
        :indent2 -> ".wbxml.indent2.xml"
      end

    stem <> suffix
  end

  @doc "Upstream test directory of a manifest key (`\"si\"`), or `nil` for project fixtures."
  def dir(key) do
    case Path.split(key) do
      [dir, _file] -> dir
      [_file] -> nil
    end
  end

  @doc "Paths of the fuzz reproducer inputs."
  def fuzz_inputs do
    Path.join(@root, "test/fixtures/fuzz/*.fuzz") |> Path.wildcard() |> Enum.sort()
  end
end
