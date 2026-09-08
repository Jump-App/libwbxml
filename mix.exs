defmodule Libwbxml.MixProject do
  use Mix.Project

  @version "0.2.0"
  @source_url "https://github.com/Jump-App/libwbxml"

  def project do
    [
      app: :libwbxml,
      version: @version,
      elixir: "~> 1.19",
      elixirc_paths: elixirc_paths(Mix.env()),
      test_ignore_filters: [&String.starts_with?(&1, "test/fixtures/")],
      start_permanent: Mix.env() == :prod,
      description: description(),
      package: package(),
      docs: docs(),
      deps: deps()
    ]
  end

  # The XML reader parses with OTP's xmerl (:xmerl_sax_parser).
  def application do
    [extra_applications: [:xmerl]]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:ex_doc, "~> 0.34", only: :dev, runtime: false}
    ]
  end

  defp description do
    "Pure-Elixir WBXML encoder/decoder: a port of libwbxml 0.11.10 with the " <>
      "same token tables and byte-identical output (ActiveSync, SyncML, WML, " <>
      "SI/SL, Wireless Village and 20 more languages)."
  end

  defp package do
    [
      files: ["lib", "mix.exs", "README.md", "CHANGELOG.md", "LICENSE", "NOTICE"],
      maintainers: ["Jump AI"],
      licenses: ["LGPL-2.1-or-later"],
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "readme",
      source_url: @source_url,
      source_ref: "v#{@version}",
      extras: ["README.md", "CHANGELOG.md"]
    ]
  end
end
