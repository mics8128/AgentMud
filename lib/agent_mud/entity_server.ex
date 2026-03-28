defmodule AgentMud.EntityServer do
  @moduledoc false

  use GenServer

  @registry AgentMud.EntityRegistry

  def child_spec(entity) do
    %{
      id: {__MODULE__, entity.id},
      start: {__MODULE__, :start_link, [entity]},
      restart: :temporary
    }
  end

  def start_link(entity) do
    GenServer.start_link(__MODULE__, entity, name: via(entity.id))
  end

  def get_state(entity_id) do
    GenServer.call(via(entity_id), :get_state)
  end

  def move(entity_id, dx, dy) do
    GenServer.call(via(entity_id), {:move, dx, dy})
  end

  def look(entity_id, radius) do
    GenServer.call(via(entity_id), {:look, radius})
  end

  def apply_tick(entity_id, tick_count) do
    GenServer.cast(via(entity_id), {:tick, tick_count})
  end

  def stop(entity_id) do
    GenServer.cast(via(entity_id), :stop)
  end

  def exists?(entity_id) do
    case Registry.lookup(@registry, entity_id) do
      [{_pid, _}] -> true
      [] -> false
    end
  end

  @impl true
  def init(entity) do
    {:ok, entity}
  end

  @impl true
  def handle_call(:get_state, _from, entity) do
    {:reply, entity, entity}
  end

  @impl true
  def handle_call({:move, dx, dy}, _from, entity) do
    new_x = entity.x + dx
    new_y = entity.y + dy

    tile = AgentMud.World.get_tile(new_x, new_y)

    case tile do
      nil ->
        {:reply, {:error, :void}, entity}

      %{biome: :ocean} ->
        {:reply, {:error, :impassable, "深不可測的海洋"}, entity}

      %{elevation: e} when e > 0.85 ->
        {:reply, {:error, :impassable, "陡峭的雪峰，無法攀登"}, entity}

      _tile ->
        new_entity = %{entity | x: new_x, y: new_y}
        Phoenix.PubSub.broadcast(AgentMud.PubSub, "entity:#{entity.id}", {:moved, new_x, new_y})
        {:reply, {:ok, tile}, new_entity}
    end
  end

  @impl true
  def handle_call({:look, radius}, _from, entity) do
    tiles = AgentMud.World.get_tiles_in_range(entity.x, entity.y, radius)
    {:reply, tiles, entity}
  end

  @impl true
  def handle_cast({:tick, tick_count}, entity) do
    new_hunger = min(100.0, entity.hunger + 0.1)
    new_thirst = min(100.0, entity.thirst + 0.15)
    new_hp = apply_survival(entity.hp, new_hunger, new_thirst)
    new_quota = min(entity.max_action_quota, entity.action_quota + 1)

    new_entity = %{
      entity
      | hunger: new_hunger,
        thirst: new_thirst,
        hp: new_hp,
        action_quota: new_quota,
        tick_count: tick_count
    }

    if new_hp <= 0 do
      Phoenix.PubSub.broadcast(AgentMud.PubSub, "entity:#{entity.id}", :dead)
      {:stop, :normal, new_entity}
    else
      {:noreply, new_entity}
    end
  end

  @impl true
  def handle_cast(:stop, entity) do
    {:stop, :normal, entity}
  end

  defp apply_survival(hp, hunger, thirst) do
    dmg = 0
    dmg = if hunger >= 90.0, do: dmg + 1.0, else: dmg
    dmg = if thirst >= 90.0, do: dmg + 1.5, else: dmg
    hp - dmg
  end

  defp via(entity_id) do
    {:via, Registry, {@registry, entity_id}}
  end
end
