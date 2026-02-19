defmodule A2AExExamples.ServerHelper do
  @moduledoc """
  Shared helpers for starting A2A agent servers, creating clients,
  and exchanging messages between agents.
  """

  alias A2AEx.{
    ADKExecutor,
    AgentCapabilities,
    AgentCard,
    AgentSkill,
    Client,
    RequestHandler,
    TaskStore
  }

  @doc """
  Returns a Claude model configured from environment variables.

  Requires `ANTHROPIC_API_KEY`. Model defaults to `claude-sonnet-4-5-20250929`
  but can be overridden with `ANTHROPIC_MODEL`.
  """
  def claude_model do
    api_key = System.get_env("ANTHROPIC_API_KEY") || raise "Set ANTHROPIC_API_KEY env var"
    model_name = System.get_env("ANTHROPIC_MODEL") || "claude-sonnet-4-5-20250929"

    %ADK.Model.Claude{
      model_name: model_name,
      api_key: api_key
    }
  end

  @doc """
  Starts an A2A server for the given ADK agent on a random available port.

  Returns `{server_pid, url}`.
  """
  def start_agent_server(agent, opts \\ []) do
    name = Keyword.get(opts, :name, "Agent")
    description = Keyword.get(opts, :description, "An A2A agent")
    skills = Keyword.get(opts, :skills, [])

    session_name = :"session_#{System.unique_integer([:positive])}"
    {:ok, session_svc} = ADK.Session.InMemory.start_link(name: session_name)

    {:ok, runner} =
      ADK.Runner.new(
        app_name: "a2a_examples_#{System.unique_integer([:positive])}",
        root_agent: agent,
        session_service: session_svc
      )

    adk_config = %ADKExecutor.Config{
      runner: runner,
      app_name: "a2a_examples"
    }

    {:ok, store} = TaskStore.InMemory.start_link()

    handler = %RequestHandler{
      executor: {ADKExecutor, adk_config},
      task_store: {TaskStore.InMemory, store},
      agent_card: %AgentCard{
        name: name,
        description: description,
        url: "http://localhost",
        version: "1.0",
        protocol_version: "0.3.0",
        capabilities: %AgentCapabilities{streaming: true},
        skills: skills
      }
    }

    {:ok, server_pid} =
      Bandit.start_link(
        plug: {A2AEx.Server, [handler: handler]},
        port: 0,
        ip: :loopback
      )

    {:ok, {_ip, port}} = ThousandIsland.listener_info(server_pid)
    url = "http://127.0.0.1:#{port}"

    {server_pid, url}
  end

  @doc """
  Stops a running A2A server.
  """
  def stop_server(pid) do
    if Process.alive?(pid), do: Process.exit(pid, :normal)
    Process.sleep(50)
  end

  @doc """
  Sends a text message to an A2A agent and returns the completed task result.
  """
  def send_message(url, text) do
    client = Client.new(url)

    params = %{
      "message" => %{
        "role" => "user",
        "messageId" => "msg-#{System.unique_integer([:positive])}",
        "parts" => [%{"kind" => "text", "text" => text}]
      }
    }

    Client.send_message(client, params)
  end

  @doc """
  Like `send_message/2` but raises with a descriptive message on failure.
  """
  def send_message!(url, text) do
    case send_message(url, text) do
      {:ok, result} ->
        result

      {:error, %Req.TransportError{reason: reason}} ->
        raise "Failed to reach agent at #{url}: #{inspect(reason)}"

      {:error, reason} ->
        raise "Agent request failed: #{inspect(reason)}"
    end
  end

  @doc """
  Extracts all text content from a completed task result (map with string keys).
  """
  def extract_text(task_result) do
    artifacts = task_result["artifacts"] || []

    artifact_texts =
      Enum.flat_map(artifacts, fn art ->
        (art["parts"] || [])
        |> Enum.flat_map(fn
          %{"text" => t} when is_binary(t) -> [t]
          _ -> []
        end)
      end)

    status_texts =
      case get_in(task_result, ["status", "message", "parts"]) do
        parts when is_list(parts) ->
          Enum.flat_map(parts, fn
            %{"text" => t} when is_binary(t) -> [t]
            _ -> []
          end)

        _ ->
          []
      end

    all = artifact_texts ++ status_texts
    Enum.join(all, "\n")
  end

  @doc """
  Creates an AgentSkill struct.
  """
  def skill(id, name, description) do
    %AgentSkill{id: id, name: name, description: description}
  end

  @doc """
  Prints a section header.
  """
  def header(text) do
    bar = String.duplicate("=", 70)
    IO.puts("\n#{bar}")
    IO.puts("  #{text}")
    IO.puts(bar)
  end

  @doc """
  Prints a subsection.
  """
  def subheader(text) do
    IO.puts("\n--- #{text} ---\n")
  end
end
