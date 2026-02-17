defmodule A2AExExamples.MixProject do
  use Mix.Project

  def project do
    [
      app: :a2a_ex_examples,
      version: "0.1.0",
      elixir: "~> 1.17",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {A2AExExamples.Application, []}
    ]
  end

  defp deps do
    [
      {:a2a_ex, path: "../a2a_ex"},
      {:bandit, "~> 1.0"},
      {:jason, "~> 1.4"},
      {:req, "~> 0.5"}
    ]
  end
end
