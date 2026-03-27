defmodule AgentMud.World.Chunk do
  @moduledoc false

  use GenServer

  alias AgentMud.World.Generator

  @registry AgentMud.World.ChunkRegistry

  def child_spec({cx, cy, seed}) do
    %{
      id: {__MODULE__, cx, cy},
      start: {__MODULE__, :start_link, [{cx, cy, seed}]},
      restart: :temporary
    }
  end

  def start_link({cx, cy, seed}) do
    GenServer.start_link(__MODULE__, {cx, cy, seed}, name: via(cx, cy))
  end

  def get_tile(cx, cy, tx, ty) do
    GenServer.call(via(cx, cy), {:get_tile, tx, ty})
  end

  def update_tile(cx, cy, tx, ty, updates) do
    GenServer.call(via(cx, cy), {:update_tile, tx, ty, updates})
  end

  def get_tiles_in_range(cx, cy, x, y, radius) do
    GenServer.call(via(cx, cy), {:get_tiles_in_range, x, y, radius})
  end

  def add_entity(cx, cy, entity_id) do
    GenServer.call(via(cx, cy), {:add_entity, entity_id})
  end

  def remove_entity(cx, cy, entity_id) do
    GenServer.call(via(cx, cy), {:remove_entity, entity_id})
  end

  def get_entities(cx, cy) do
    GenServer.call(via(cx, cy), :get_entities)
  end

  def tick(cx, cy, tick_count) do
    GenServer.cast(via(cx, cy), {:tick, tick_count})
  end

  def exists?(cx, cy) do
    case Registry.lookup(@registry, {cx, cy}) do
      [{_pid, _}] -> true
      [] -> false
    end
  end

  @impl true
  def init({cx, cy, seed}) do
    tiles = Generator.generate_chunk(cx, cy, seed)

    {:ok,
     %{
       chunk_x: cx,
       chunk_y: cy,
       tiles: tiles,
       entities: MapSet.new(),
       tick_count: 0
     }}
  end

  @impl true
  def handle_call({:get_tile, tx, ty}, _from, state) do
    {:reply, Map.get(state.tiles, {tx, ty}), state}
  end

  @impl true
  def handle_call({:update_tile, tx, ty, updates}, _from, state) do
    case Map.get(state.tiles, {tx, ty}) do
      nil ->
        {:reply, {:error, :not_found}, state}

      tile ->
        updated = struct(tile, updates)
        {:reply, {:ok, updated}, put_in(state, [:tiles, {tx, ty}], updated)}
    end
  end

  @impl true
  def handle_call({:get_tiles_in_range, x, y, radius}, _from, state) do
    tiles =
      state.tiles
      |> Enum.filter(fn {{tx, ty}, _} ->
        abs(tx - x) <= radius and abs(ty - y) <= radius
      end)
      |> Enum.into(%{})

    {:reply, tiles, state}
  end

  @impl true
  def handle_call({:add_entity, entity_id}, _from, state) do
    {:reply, :ok, %{state | entities: MapSet.put(state.entities, entity_id)}}
  end

  @impl true
  def handle_call({:remove_entity, entity_id}, _from, state) do
    {:reply, :ok, %{state | entities: MapSet.delete(state.entities, entity_id)}}
  end

  @impl true
  def handle_call(:get_entities, _from, state) do
    {:reply, MapSet.to_list(state.entities), state}
  end

  @impl true
  def handle_cast({:tick, tick_count}, state) do
    new_tiles = maybe_regen_resources(state.tiles, tick_count)
    {:noreply, %{state | tiles: new_tiles, tick_count: tick_count}}
  end

  defp maybe_regen_resources(tiles, tick_count) do
    if rem(tick_count, 10) == 0 do
      Map.new(tiles, fn {key, tile} ->
        new_resources =
          Enum.map(tile.resources, fn res ->
            %{res | amount: min(res.max_amount, res.amount + res.regen_rate * 10)}
          end)

        {key, %{tile | resources: new_resources, last_tick_activity: tick_count}}
      end)
    else
      tiles
    end
  end

  defp via(cx, cy) do
    {:via, Registry, {@registry, {cx, cy}}}
  end
end
