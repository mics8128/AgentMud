defmodule AgentMud.Game.Inventory do
  @moduledoc """
  Slotless inventory management for entities.
  Items are stored as a map of atom => count.
  """

  @type t :: %{atom() => non_neg_integer()}

  @spec add_item(t, atom(), non_neg_integer()) :: t
  def add_item(inventory, item_type, count \\ 1) do
    Map.update(inventory, item_type, 0, fn current -> current + count end)
  end

  @spec remove_item(t, atom(), non_neg_integer()) :: {:ok, t} | {:error, :not_found}
  def remove_item(inventory, item_type, count \\ 1) do
    case Map.get(inventory, item_type) do
      nil -> {:error, :not_found}
      current when current < count -> {:error, :not_found}
      current when current == count -> {:ok, Map.delete(inventory, item_type)}
      current -> {:ok, Map.put(inventory, item_type, current - count)}
    end
  end

  @spec has_item?(t, atom()) :: boolean
  def has_item?(inventory, item_type) do
    Map.has_key?(inventory, item_type) and Map.get(inventory, item_type) > 0
  end

  @spec count_item(t, atom()) :: non_neg_integer()
  def count_item(inventory, item_type) do
    Map.get(inventory, item_type, 0)
  end
end
