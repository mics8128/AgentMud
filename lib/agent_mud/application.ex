defmodule AgentMud.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      AgentMudWeb.Telemetry,
      AgentMud.Repo,
      {DNSCluster, query: Application.get_env(:agent_mud, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: AgentMud.PubSub},
      {Registry, keys: :unique, name: AgentMud.World.ChunkRegistry},
      {Registry, keys: :unique, name: AgentMud.EntityRegistry},
      AgentMud.World.ChunkSupervisor,
      AgentMud.EntitySupervisor,
      AgentMud.Tick,
      AgentMudWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: AgentMud.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    AgentMudWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
