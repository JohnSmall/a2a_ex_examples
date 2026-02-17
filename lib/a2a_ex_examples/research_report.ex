defmodule A2AExExamples.ResearchReport do
  @moduledoc """
  Example 1: Research & Report Writer

  Demonstrates a simple A2A pipeline with two agents:

  - **Researcher Agent** — Given a topic, produces structured research findings
    (key facts, statistics, trends, and sources).
  - **Writer Agent** — Takes the research findings and produces a polished,
    well-structured report.

  ## A2A Concepts Demonstrated

  - Agent Cards with skills advertising capabilities
  - Task lifecycle: submitted → working → completed
  - Artifacts containing text parts passed between agents
  - Client-server communication over HTTP

  ## Usage

      mix example.research_report "renewable energy trends"
  """

  alias A2AExExamples.ServerHelper
  alias ADK.Agent.LlmAgent

  @doc """
  Runs the research-and-report pipeline for the given topic.
  """
  def run(topic \\ "the impact of AI on software development in 2025") do
    model = ServerHelper.claude_model()

    ServerHelper.header("Example 1: Research & Report Writer")
    IO.puts("Topic: #{topic}\n")

    # Start both agent servers
    {researcher_pid, researcher_url} = start_researcher(model)
    {writer_pid, writer_url} = start_writer(model)

    try do
      IO.puts("Researcher agent running at #{researcher_url}")
      IO.puts("Writer agent running at #{writer_url}")

      # Step 1: Send topic to researcher
      ServerHelper.subheader("Step 1: Sending topic to Researcher Agent")
      {:ok, research_result} = ServerHelper.send_message(researcher_url, research_prompt(topic))
      research_text = ServerHelper.extract_text(research_result)

      IO.puts("Research findings received (#{String.length(research_text)} chars)")
      IO.puts("Task state: #{research_result["status"]["state"]}")

      # Step 2: Send findings to writer
      ServerHelper.subheader("Step 2: Sending findings to Writer Agent")
      {:ok, report_result} = ServerHelper.send_message(writer_url, writer_prompt(topic, research_text))
      report_text = ServerHelper.extract_text(report_result)

      IO.puts("Report state: #{report_result["status"]["state"]}")

      # Print the final report
      ServerHelper.subheader("Final Report")
      IO.puts(report_text)

      ServerHelper.header("Pipeline Complete")
    after
      ServerHelper.stop_server(researcher_pid)
      ServerHelper.stop_server(writer_pid)
    end
  end

  defp start_researcher(model) do
    agent = %LlmAgent{
      name: "researcher",
      model: model,
      description: "Researches topics and produces structured findings",
      instruction: """
      You are a research specialist. When given a topic, produce thorough,
      structured research findings. Include:

      1. **Key Facts** — 5-8 important facts about the topic
      2. **Current Trends** — 3-5 notable trends
      3. **Statistics** — Any relevant numbers or data points
      4. **Different Perspectives** — Present multiple viewpoints
      5. **Key Players** — Notable companies, people, or organizations

      Format your output clearly with markdown headers and bullet points.
      Be factual and cite specific details where possible.
      """
    }

    ServerHelper.start_agent_server(agent,
      name: "Research Specialist",
      description: "Researches topics and produces structured findings",
      skills: [
        ServerHelper.skill("research", "Topic Research", "Deep research on any topic")
      ]
    )
  end

  defp start_writer(model) do
    agent = %LlmAgent{
      name: "writer",
      model: model,
      description: "Transforms research findings into polished reports",
      instruction: """
      You are a professional report writer. You receive research findings
      and transform them into a polished, well-structured report. Your output should:

      1. Start with an **Executive Summary** (2-3 sentences)
      2. Have clear **sections** with headers
      3. Synthesize and reorganize the raw findings into a coherent narrative
      4. Add a **Conclusions** section with actionable insights
      5. End with a **Key Takeaways** bullet list (3-5 items)

      Write in a professional but accessible tone. The report should be
      ready to share with stakeholders.
      """
    }

    ServerHelper.start_agent_server(agent,
      name: "Report Writer",
      description: "Produces polished reports from research findings",
      skills: [
        ServerHelper.skill("writing", "Report Writing", "Transforms findings into reports")
      ]
    )
  end

  defp research_prompt(topic) do
    "Research the following topic thoroughly and present structured findings: #{topic}"
  end

  defp writer_prompt(topic, findings) do
    """
    Write a polished report on the topic "#{topic}" using these research findings:

    #{findings}
    """
  end
end
