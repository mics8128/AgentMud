defmodule AgentMud.Game.Actions do
  @moduledoc """
  Action cost definitions and quota management.
  """

  @type action :: :move | :gather | :consume | :attack | :intuit | :map | :make_camp

  @spec get_cost(action) :: non_neg_integer()
  def get_cost(:move), do: Application.compile_env(:agent_mud, :game)[:move_cost] || 2
  def get_cost(:gather), do: Application.compile_env(:agent_mud, :game)[:gather_cost] || 5
  def get_cost(:consume), do: Application.compile_env(:agent_mud, :game)[:consume_cost] || 2
  def get_cost(:attack), do: Application.compile_env(:agent_mud, :game)[:attack_cost] || 8
  def get_cost(:intuit), do: Application.compile_env(:agent_mud, :game)[:intuit_cost] || 10
  def get_cost(:map), do: Application.compile_env(:agent_mud, :game)[:map_cost] || 15
  def get_cost(:make_camp), do: 0

  @spec check_quota(AgentMud.Entity.t(), action) :: :ok | {:error, :insufficient_quota}
  def check_quota(%{action_quota: current}, action_type) do
    cost = get_cost(action_type)

    if current >= cost do
      :ok
    else
      {:error, :insufficient_quota}
    end
  end

  @spec deduct_quota(AgentMud.Entity.t(), action) :: AgentMud.Entity.t()
  def deduct_quota(%{action_quota: current} = entity, action_type) do
    cost = get_cost(action_type)
    %{entity | action_quota: current - cost}
  end
end
