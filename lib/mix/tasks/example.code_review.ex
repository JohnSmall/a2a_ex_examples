defmodule Mix.Tasks.Example.CodeReview do
  @shortdoc "Run the Code Generator & Reviewer A2A example"
  @moduledoc """
  Runs Example 2: Two A2A agents cooperate in a review loop —
  a Developer generates code, a Reviewer provides feedback, and the
  Developer revises until approved (up to 3 rounds).

  ## Usage

      mix example.code_review
      mix example.code_review "a GenServer that manages a rate limiter"

  Requires `ANTHROPIC_API_KEY` environment variable.
  """

  use Mix.Task

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.start")

    case args do
      [spec | _] -> A2AExExamples.CodeReview.run(spec)
      [] -> A2AExExamples.CodeReview.run()
    end
  end
end
