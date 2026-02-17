defmodule A2AExExamples.CodeReview do
  @moduledoc """
  Example 2: Code Generator & Code Reviewer

  Demonstrates an A2A review loop with two agents:

  - **Developer Agent** — Takes a feature spec and generates an implementation
    with tests.
  - **Reviewer Agent** — Reviews the code and returns structured feedback.
    Responds with either APPROVED or REVISE with specific feedback.

  If the reviewer requests revisions, the developer receives the feedback
  and produces a new version. This loops up to a configurable number of rounds.

  ## A2A Concepts Demonstrated

  - Multi-turn task lifecycle (submitted → working → completed)
  - Back-and-forth message exchange between agents
  - Iterative refinement through agent cooperation
  - Structured feedback via text artifacts

  ## Usage

      mix example.code_review "an Elixir GenServer that manages a rate limiter"
  """

  alias A2AExExamples.ServerHelper
  alias ADK.Agent.LlmAgent

  @max_rounds 3

  @doc """
  Runs the code-review loop for the given feature spec.
  """
  def run(spec \\ "an Elixir function that validates and parses ISO 8601 datetime strings") do
    model = ServerHelper.claude_model()

    ServerHelper.header("Example 2: Code Generator & Code Reviewer")
    IO.puts("Spec: #{spec}\n")

    {dev_pid, dev_url} = start_developer(model)
    {reviewer_pid, reviewer_url} = start_reviewer(model)

    try do
      IO.puts("Developer agent running at #{dev_url}")
      IO.puts("Reviewer agent running at #{reviewer_url}")

      review_loop(dev_url, reviewer_url, spec, 1)

      ServerHelper.header("Review Process Complete")
    after
      ServerHelper.stop_server(dev_pid)
      ServerHelper.stop_server(reviewer_pid)
    end
  end

  defp review_loop(dev_url, _reviewer_url, prompt, round) when round > @max_rounds do
    ServerHelper.subheader("Maximum rounds (#{@max_rounds}) reached")
    IO.puts("Requesting final code from developer...")

    {:ok, result} = ServerHelper.send_message(dev_url, final_prompt(prompt))
    code = ServerHelper.extract_text(result)

    ServerHelper.subheader("Final Code (after #{@max_rounds} rounds)")
    IO.puts(code)
  end

  defp review_loop(dev_url, reviewer_url, prompt, round) do
    ServerHelper.subheader("Round #{round}/#{@max_rounds}: Developer")

    dev_prompt =
      if round == 1,
        do: initial_dev_prompt(prompt),
        else: prompt

    {:ok, dev_result} = ServerHelper.send_message(dev_url, dev_prompt)
    code = ServerHelper.extract_text(dev_result)

    IO.puts("Developer produced code (#{String.length(code)} chars)")
    IO.puts("Task state: #{dev_result["status"]["state"]}")

    # Send to reviewer
    ServerHelper.subheader("Round #{round}/#{@max_rounds}: Reviewer")
    {:ok, review_result} = ServerHelper.send_message(reviewer_url, review_prompt(code))
    feedback = ServerHelper.extract_text(review_result)

    IO.puts("Reviewer feedback (#{String.length(feedback)} chars)")

    if approved?(feedback) do
      ServerHelper.subheader("Code APPROVED in round #{round}")
      IO.puts(code)
    else
      IO.puts("Reviewer requested revisions. Sending feedback to developer...\n")
      IO.puts("Feedback summary:")
      IO.puts(String.slice(feedback, 0, 500))
      IO.puts("...\n")

      revision_prompt = revision_dev_prompt(code, feedback)
      review_loop(dev_url, reviewer_url, revision_prompt, round + 1)
    end
  end

  defp approved?(feedback) do
    normalized = String.upcase(feedback)
    String.contains?(normalized, "APPROVED") and not String.contains?(normalized, "NOT APPROVED")
  end

  defp start_developer(model) do
    agent = %LlmAgent{
      name: "developer",
      model: model,
      description: "Generates Elixir code from specifications",
      instruction: """
      You are an expert Elixir developer. When given a feature spec, produce:

      1. A complete, working implementation module
      2. Comprehensive ExUnit tests
      3. A brief explanation of your design choices

      Follow these Elixir best practices:
      - Use pattern matching and guard clauses
      - Write @doc and @spec for public functions
      - Handle errors with tagged tuples ({:ok, _} / {:error, _})
      - Keep functions short and focused

      Output the code in fenced code blocks with the module and tests clearly separated.
      """
    }

    ServerHelper.start_agent_server(agent,
      name: "Elixir Developer",
      description: "Generates Elixir code from feature specifications",
      skills: [
        ServerHelper.skill("codegen", "Code Generation", "Generates Elixir modules and tests")
      ]
    )
  end

  defp start_reviewer(model) do
    agent = %LlmAgent{
      name: "reviewer",
      model: model,
      description: "Reviews Elixir code for quality, correctness, and style",
      instruction: """
      You are a senior Elixir code reviewer. Review the submitted code and respond
      with a structured review. Your review MUST start with one of:

      - **APPROVED** — if the code is production-ready
      - **REVISE** — if changes are needed

      Then provide:

      1. **Correctness** — Are there bugs or logic errors?
      2. **Error Handling** — Are edge cases covered?
      3. **Style** — Does it follow Elixir conventions?
      4. **Tests** — Are the tests comprehensive?
      5. **Specific Changes** — List exact changes needed (if REVISE)

      Be constructive and specific. If requesting revisions, explain exactly
      what needs to change and why.
      """
    }

    ServerHelper.start_agent_server(agent,
      name: "Code Reviewer",
      description: "Reviews code for correctness, style, and best practices",
      skills: [
        ServerHelper.skill("review", "Code Review", "Reviews code and provides feedback")
      ]
    )
  end

  defp initial_dev_prompt(spec) do
    "Implement the following in Elixir with tests: #{spec}"
  end

  defp review_prompt(code) do
    """
    Review the following Elixir code. Start your response with APPROVED or REVISE.

    #{code}
    """
  end

  defp revision_dev_prompt(code, feedback) do
    """
    Revise the following code based on the reviewer's feedback.
    Produce the complete updated implementation and tests.

    ## Current Code
    #{code}

    ## Reviewer Feedback
    #{feedback}
    """
  end

  defp final_prompt(prompt) do
    """
    Produce the final, polished version of the code incorporating all feedback.

    #{prompt}
    """
  end
end
