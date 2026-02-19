# A2A Examples - Claude CLI Instructions

## Project Overview

Example applications demonstrating the A2A (Agent-to-Agent) protocol using the `a2a_ex` and `adk_ex` Elixir libraries. Each example runs two Claude-powered agents as separate A2A HTTP servers that cooperate on a task.

## Quick Start

```bash
cd /workspace/elixir_code/a2a_ex_examples
export ANTHROPIC_API_KEY="sk-..."
mix deps.get
mix compile
mix example.research_report          # Example 1
mix example.code_review              # Example 2
mix example.data_viz                 # Example 3
```

## Dependencies

- **a2a_ex** (path: `../a2a_ex`) — A2A protocol server + client
- **adk_ex** (transitive via a2a_ex) — Agent Development Kit
- **bandit** — HTTP server for A2A endpoints
- **jason** — JSON encoding
- **req** — HTTP client

## Project Structure

```
a2a_ex_examples/
├── mix.exs
├── config/config.exs
├── lib/
│   ├── a2a_ex_examples/
│   │   ├── application.ex          # OTP application
│   │   ├── server_helper.ex        # Shared: start/stop servers, send messages, extract text
│   │   ├── research_report.ex      # Example 1: Researcher → Writer pipeline
│   │   ├── code_review.ex          # Example 2: Developer ↔ Reviewer loop (max 3 rounds)
│   │   └── data_viz.ex             # Example 3: Analyst → Visualizer pipeline (with CSV data)
│   └── mix/tasks/
│       ├── example.research_report.ex
│       ├── example.code_review.ex
│       └── example.data_viz.ex
└── CLAUDE.md
```

## Examples

### Example 1: Research & Report Writer (`mix example.research_report [topic]`)
- **Pipeline pattern**: Agent A → Agent B
- Researcher agent gathers structured findings, Writer agent produces polished report
- Demonstrates: Agent Cards, task lifecycle, artifact passing

### Example 2: Code Generator & Reviewer (`mix example.code_review [spec]`)
- **Review loop pattern**: Agent A → Agent B → feedback → Agent A (max 3 rounds)
- Developer generates Elixir code, Reviewer approves or sends back for revision
- Demonstrates: Multi-turn interaction, iterative refinement, structured feedback

### Example 3: Data Analyst & Visualizer (`mix example.data_viz [question]`)
- **Data pipeline pattern**: Agent A → Agent B
- Analyst crunches embedded sales CSV data, Visualizer creates SVG chart specs
- Demonstrates: Structured data exchange, domain-specific agents

## Key Patterns

### Starting an A2A Agent Server
```elixir
model = ServerHelper.claude_model()

agent = %ADK.Agent.LlmAgent{
  name: "my-agent",
  model: model,
  description: "Does something",
  instruction: "You are a specialist..."
}

{server_pid, url} = ServerHelper.start_agent_server(agent,
  name: "My Agent",
  description: "A2A agent description",
  skills: [ServerHelper.skill("id", "Skill Name", "Description")]
)
```

### Sending Messages Between Agents
```elixir
# Raising variant (preferred in examples — gives clear error on failure):
result = ServerHelper.send_message!(agent_url, "Your prompt here")
text = ServerHelper.extract_text(result)
# result is a map with "status", "artifacts", "id", etc.

# Non-raising variant (for custom error handling):
{:ok, result} = ServerHelper.send_message(agent_url, "Your prompt here")
```

## Configuration

- `ANTHROPIC_API_KEY` (required) — Claude API key
- `ANTHROPIC_MODEL` (optional) — Model name, defaults to `claude-sonnet-4-5-20250929`
- `config :opentelemetry, traces_exporter: :none` — Set in `config/config.exs` to suppress OTLP exporter warnings. The transitive `opentelemetry` dependency (via `adk_ex`) defaults to the `opentelemetry_exporter` module which is not included. Without this config, repeated warnings are logged every 5 seconds.

## Current Status

- All three examples compile and run cleanly (zero warnings)
- Tested end-to-end with live Claude API calls (research_report example verified working)
- Future work: mix models (Codex, Gemini, Claude) for cross-provider A2A interop

## Design Decisions

- **`send_message!` over pattern matching**: Examples use `ServerHelper.send_message!/2` (raising variant) rather than `{:ok, result} = ServerHelper.send_message(...)`. The bare pattern match produces an opaque `MatchError` on failure; the raising variant gives descriptive messages like `"Failed to reach agent at http://...: :timeout"`. The non-raising `send_message/2` is still available for custom error handling.
- **OTLP exporter disabled**: The `opentelemetry` library (transitive dep via `adk_ex`) tries to load `opentelemetry_exporter` by default. Since that module isn't a dependency, we set `traces_exporter: :none` in config to suppress warnings. Users who want telemetry can override this in their own config.

## Critical Rules

1. **ServerHelper.start_agent_server** uses port 0 (random available port) — no hardcoded ports
2. **Always stop servers** in `try/after` blocks to avoid port leaks
3. **a2a_ex dependency**: Uses `{:adk_ex, path: "../adk_ex"}` — dep name must match app name
4. **Use `send_message!` in examples**: Prefer the raising variant for clear error messages; reserve `send_message` for code that needs custom error handling
