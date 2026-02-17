defmodule A2AExExamples.DataViz do
  @moduledoc """
  Example 3: Data Analyst & Visualization Agent

  Demonstrates a data-processing A2A pipeline with two agents:

  - **Analyst Agent** — Accepts a dataset (embedded as CSV) and a question,
    then performs analysis: aggregations, comparisons, and key insights.
  - **Visualizer Agent** — Takes the structured analysis and produces
    chart specifications and descriptions suitable for rendering.

  ## A2A Concepts Demonstrated

  - Passing structured data between agents via text artifacts
  - Multi-step data transformation pipeline
  - Agents with distinct domain expertise cooperating on a task

  ## Usage

      mix example.data_viz "Which product category has the highest growth?"
  """

  alias A2AExExamples.ServerHelper
  alias ADK.Agent.LlmAgent

  @sample_data """
  quarter,category,revenue,units_sold,returns
  Q1-2024,Electronics,245000,1200,45
  Q1-2024,Clothing,189000,3400,120
  Q1-2024,Home & Garden,156000,890,32
  Q1-2024,Sports,98000,760,18
  Q2-2024,Electronics,267000,1350,52
  Q2-2024,Clothing,201000,3600,115
  Q2-2024,Home & Garden,178000,1020,28
  Q2-2024,Sports,112000,840,22
  Q3-2024,Electronics,298000,1500,48
  Q3-2024,Clothing,195000,3200,130
  Q3-2024,Home & Garden,203000,1180,35
  Q3-2024,Sports,134000,960,15
  Q4-2024,Electronics,356000,1890,65
  Q4-2024,Clothing,278000,4800,180
  Q4-2024,Home & Garden,221000,1340,40
  Q4-2024,Sports,156000,1120,20
  """

  @doc """
  Runs the data analysis and visualization pipeline.

  Uses a built-in sample sales dataset. Pass a question to focus the analysis.
  """
  def run(question \\ "Which product category grew the fastest and what drove that growth?") do
    model = ServerHelper.claude_model()

    ServerHelper.header("Example 3: Data Analyst & Visualizer")
    IO.puts("Question: #{question}\n")

    {analyst_pid, analyst_url} = start_analyst(model)
    {viz_pid, viz_url} = start_visualizer(model)

    try do
      IO.puts("Analyst agent running at #{analyst_url}")
      IO.puts("Visualizer agent running at #{viz_url}")

      # Step 1: Send data + question to analyst
      ServerHelper.subheader("Step 1: Sending data to Analyst Agent")
      IO.puts("Dataset: #{count_rows()} rows of quarterly sales data")

      {:ok, analysis_result} = ServerHelper.send_message(analyst_url, analyst_prompt(question))
      analysis_text = ServerHelper.extract_text(analysis_result)

      IO.puts("Analysis received (#{String.length(analysis_text)} chars)")
      IO.puts("Task state: #{analysis_result["status"]["state"]}")

      ServerHelper.subheader("Analysis Summary")
      IO.puts(analysis_text)

      # Step 2: Send analysis to visualizer
      ServerHelper.subheader("Step 2: Sending analysis to Visualizer Agent")

      {:ok, viz_result} = ServerHelper.send_message(viz_url, viz_prompt(question, analysis_text))
      viz_text = ServerHelper.extract_text(viz_result)

      IO.puts("Visualization spec received (#{String.length(viz_text)} chars)")
      IO.puts("Task state: #{viz_result["status"]["state"]}")

      ServerHelper.subheader("Visualization Output")
      IO.puts(viz_text)

      ServerHelper.header("Pipeline Complete")
    after
      ServerHelper.stop_server(analyst_pid)
      ServerHelper.stop_server(viz_pid)
    end
  end

  defp start_analyst(model) do
    agent = %LlmAgent{
      name: "analyst",
      model: model,
      description: "Analyzes datasets and produces structured insights",
      instruction: """
      You are a data analyst. You receive CSV datasets and questions about the data.
      Perform thorough analysis and present your findings as:

      1. **Summary Statistics** — Key aggregations (totals, averages, min/max)
      2. **Trends** — Quarter-over-quarter changes, growth rates
      3. **Comparisons** — How categories/segments compare
      4. **Key Insights** — 3-5 notable findings that answer the question
      5. **Data Table** — A summary table with the most relevant computed metrics

      Show your calculations. Use percentages for growth rates.
      Be precise with numbers — no rounding beyond 1 decimal place.
      """
    }

    ServerHelper.start_agent_server(agent,
      name: "Data Analyst",
      description: "Analyzes datasets and produces structured insights",
      skills: [
        ServerHelper.skill("analysis", "Data Analysis", "Statistical analysis of tabular data")
      ]
    )
  end

  defp start_visualizer(model) do
    agent = %LlmAgent{
      name: "visualizer",
      model: model,
      description: "Creates chart specifications from analysis results",
      instruction: """
      You are a data visualization specialist. You receive analysis results
      and create visualization specifications. For each chart, provide:

      1. **Chart Type** — Bar, line, pie, heatmap, etc. and why it fits
      2. **Title** — Clear, descriptive chart title
      3. **Axes / Labels** — What goes on each axis
      4. **Data Points** — The exact values to plot
      5. **SVG Code** — A complete, valid SVG element that renders the chart
         (use simple shapes: rect, line, circle, text)

      Create 2-3 complementary charts that together tell the full story.
      Include a brief caption under each chart explaining what it shows.

      Make the SVGs self-contained (no external CSS), sized at 600x400,
      with readable labels and a clean, modern look.
      """
    }

    ServerHelper.start_agent_server(agent,
      name: "Visualization Specialist",
      description: "Creates chart specifications and SVG visualizations",
      skills: [
        ServerHelper.skill("visualization", "Chart Creation", "Creates SVG charts from data")
      ]
    )
  end

  defp analyst_prompt(question) do
    """
    Analyze this sales dataset and answer the question: #{question}

    ## Dataset (CSV)
    ```csv
    #{String.trim(@sample_data)}
    ```
    """
  end

  defp viz_prompt(question, analysis) do
    """
    Create visualizations for this analysis. The original question was:
    "#{question}"

    ## Analysis Results
    #{analysis}
    """
  end

  defp count_rows do
    @sample_data
    |> String.trim()
    |> String.split("\n")
    |> length()
    |> Kernel.-(1)
  end
end
