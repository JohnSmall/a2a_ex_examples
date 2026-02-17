defmodule Mix.Tasks.Example.DataViz do
  @shortdoc "Run the Data Analyst & Visualizer A2A example"
  @moduledoc """
  Runs Example 3: Two A2A agents cooperate in a data pipeline —
  an Analyst crunches a sample sales dataset, then a Visualizer
  creates SVG chart specifications from the results.

  ## Usage

      mix example.data_viz
      mix example.data_viz "What seasonal patterns exist in the data?"

  Requires `ANTHROPIC_API_KEY` environment variable.
  """

  use Mix.Task

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")

    case args do
      [question | _] -> A2AExExamples.DataViz.run(question)
      [] -> A2AExExamples.DataViz.run()
    end
  end
end
