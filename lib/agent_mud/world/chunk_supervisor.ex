defmodule AgentMud.World.ChunkSupervisor do
  @moduledoc false

  use DynamicSupervisor

  def start_link(init_arg) do
    DynamicSupervisor.start_link(__MODULE__, init_arg, name: __MODULE__)
  end

  def ensure_chunk(cx, cy, seed) do
    case Registry.lookup(AgentMud.World.ChunkRegistry, {cx, cy}) do
      [{pid, _}] ->
        {:ok, pid}

      [] ->
        spec = {AgentMud.World.Chunk, {cx, cy, seed}}

        case DynamicSupervisor.start_child(__MODULE__, spec) do
          {:ok, pid} -> {:ok, pid}
          {:error, {:already_started, pid}} -> {:ok, pid}
          error -> error
        end
    end
  end

  def chunk_count do
    DynamicSupervisor.which_children(__MODULE__)
    |> length()
  end

  @impl true
  def init(_init_arg) do
    DynamicSupervisor.init(strategy: :one_for_one)
  end
end
