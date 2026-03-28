# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :agent_mud,
  ecto_repos: [AgentMud.Repo],
  generators: [timestamp_type: :utc_datetime]

config :agent_mud, :game,
  tick_interval_ms: 3000,
  hunger_drain: 0.3,
  thirst_drain: 0.4,
  hunger_damage: 0.5,
  thirst_damage: 0.8,
  quota_regen: 1,
  move_cost: 2,
  gather_cost: 5,
  consume_cost: 2,
  attack_cost: 8,
  intuit_cost: 10,
  map_cost: 15,
  human_base_damage: 10,
  ai_base_damage: 12,
  human_radiation_multiplier: 0.33,
  ai_radiation_multiplier: 1.0,
  human_max_hp: 100.0,
  ai_max_hp: 35.0,
  human_max_quota: 120,
  ai_max_quota: 60,
  max_ai_per_ip: 3,
  ai_spawn_radius: 100,
  human_grace_period_ms: 300_000,
  ai_grace_period_ms: 120_000,
  hibernation_drain_multiplier_human: 0.0,
  hibernation_drain_multiplier_ai: 0.1,
  max_hibernation_hours: 24,
  camp_countdown_ms: 60_000,
  sleep_damage_multiplier: 2.0,
  consumables: %{
    water: %{thirst: -25.0},
    herb: %{hunger: -20.0},
    fish: %{hunger: -30.0, thirst: -5.0},
    ice: %{thirst: -10.0}
  },
  gather_deduction: %{
    water: 10,
    herb: 3,
    fish: 5,
    wood: 5,
    stone: 5,
    fiber: 3,
    scrap: 3,
    default: 3
  }

# Configure the endpoint
config :agent_mud, AgentMudWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: AgentMudWeb.ErrorHTML, json: AgentMudWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: AgentMud.PubSub,
  live_view: [signing_salt: "PM1RcH+H"]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
