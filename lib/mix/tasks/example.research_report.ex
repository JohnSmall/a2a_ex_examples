defmodule Mix.Tasks.Example.ResearchReport do
  @shortdoc "Run the Research & Report Writer A2A example"
  @moduledoc """
  Runs Example 1: Two A2A agents cooperate in a pipeline —
  a Researcher gathers findings, then a Writer produces a polished report.

  ## Usage

      mix example.research_report
      mix example.research_report "quantum computing breakthroughs"

  Requires `ANTHROPIC_API_KEY` environment variable.
  """

  use Mix.Task

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")

    case args do
      [topic | _] -> A2AExExamples.ResearchReport.run(topic)
      [] -> A2AExExamples.ResearchReport.run()
    end
  end
end
