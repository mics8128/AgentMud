defmodule AgentMud.Repo do
  use Ecto.Repo,
    otp_app: :agent_mud,
    adapter: Ecto.Adapters.Postgres
end
