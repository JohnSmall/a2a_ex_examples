import Config

config :logger, level: :info

# Disable OTLP exporter — opentelemetry_exporter is not a dependency.
# Without this, opentelemetry repeatedly warns about the missing module.
config :opentelemetry, traces_exporter: :none
