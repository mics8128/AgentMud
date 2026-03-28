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

  def gather(entity_id) do
    GenServer.call(via(entity_id), :gather)
  end

  def consume(entity_id, item_type) do
    GenServer.call(via(entity_id), {:consume, item_type})
  end

  def attack(entity_id, target_id) do
    GenServer.call(via(entity_id), {:attack, target_id})
  end

  def make_camp(entity_id) do
    GenServer.call(via(entity_id), :make_camp)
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
    with :ok <- AgentMud.Game.Actions.check_quota(entity, :move),
         new_x = entity.x + dx,
         new_y = entity.y + dy,
         {:ok, tile} when not is_nil(tile) <- validate_tile(new_x, new_y) do
      new_entity = AgentMud.Game.Actions.deduct_quota(entity, :move)
      new_entity = %{new_entity | x: new_x, y: new_y}
      Phoenix.PubSub.broadcast(AgentMud.PubSub, "entity:#{entity.id}", {:moved, new_x, new_y})
      {:reply, {:ok, tile}, new_entity}
    else
      {:error, :insufficient_quota} -> {:reply, {:error, :insufficient_quota}, entity}
      {:error, reason} -> {:reply, {:error, reason}, entity}
      nil -> {:reply, {:error, :void}, entity}
    end
  end

  defp validate_tile(x, y) do
    tile = AgentMud.World.get_tile(x, y)
    cond do
      is_nil(tile) -> {:error, :void}
      tile.biome == :ocean -> {:error, {:impassable, "深不可測的海洋"}}
      tile.elevation > 0.85 -> {:error, {:impassable, "陡峭的雪峰，無法攀登"}}
      true -> {:ok, tile}
    end
  end

  @impl true
  def handle_call({:look, radius}, _from, entity) do
    tiles = AgentMud.World.get_tiles_in_range(entity.x, entity.y, radius)
    {:reply, tiles, entity}
  end

  @impl true
  def handle_call(:gather, _from, entity) do
    with :ok <- AgentMud.Game.Actions.check_quota(entity, :gather),
         tile when not is_nil(tile) <- AgentMud.World.get_tile(entity.x, entity.y),
         {item_type, deduction} when not is_nil(item_type) <- find_gatherable_resource(tile),
         {:ok, _updated_tile} <- AgentMud.World.update_tile(entity.x, entity.y, fn tile ->
           updated_resources = Enum.map(tile.resources, fn resource ->
             if resource.type == item_type do
               %{resource | amount: max(0, resource.amount - deduction)}
             else
               resource
             end
           end)
           %{tile | resources: updated_resources}
         end) do
      new_entity = AgentMud.Game.Actions.deduct_quota(entity, :gather)
      new_inventory = AgentMud.Game.Inventory.add_item(new_entity.inventory, item_type, 1)
      updated_entity = %{new_entity | inventory: new_inventory}
      {:reply, {:ok, item_type}, updated_entity}
    else
      {:error, :insufficient_quota} -> {:reply, {:error, :insufficient_quota}, entity}
      {:error, :not_found} -> {:reply, {:error, :no_resources}, entity}
      _ -> {:reply, {:error, :no_resources}, entity}
    end
  end

  defp find_gatherable_resource(tile) do
    game_config = Application.get_env(:agent_mud, :game, [])
    Enum.find_value(tile.resources, fn resource ->
      if resource.amount > 0 do
        deduction = game_config[:gather_deduction][resource.type] || game_config[:gather_deduction][:default]
        {resource.type, deduction}
      else
        nil
      end
    end)
  end

  @impl true
  def handle_call({:consume, item_type}, _from, entity) do
    with :ok <- AgentMud.Game.Actions.check_quota(entity, :consume),
         true <- AgentMud.Game.Inventory.has_item?(entity.inventory, item_type),
         game_config <- Application.get_env(:agent_mud, :game, []),
         {:ok, new_inventory} <- AgentMud.Game.Inventory.remove_item(entity.inventory, item_type, 1) do
      consumable = game_config[:consumables][item_type]
      new_entity = AgentMud.Game.Actions.deduct_quota(entity, :consume)
      new_entity = %{new_entity | inventory: new_inventory}
      new_hunger = clamp(entity.hunger + Map.get(consumable, :hunger, 0.0), 0.0, 100.0)
      new_thirst = clamp(entity.thirst + Map.get(consumable, :thirst, 0.0), 0.0, 100.0)
      updated_entity = %{new_entity | hunger: new_hunger, thirst: new_thirst}
      {:reply, {:ok, updated_entity}, updated_entity}
    else
      {:error, :insufficient_quota} -> {:reply, {:error, :insufficient_quota}, entity}
      _ -> {:reply, {:error, :not_found}, entity}
    end
  end

  defp clamp(value, min_val, max_val), do: max(min_val, min(max_val, value))

  @impl true
  def handle_call({:attack, _target_id}, _from, entity) do
    {:reply, {:error, :not_implemented_yet}, entity}
  end

  @impl true
  def handle_call(:make_camp, _from, entity) do
    {:reply, {:error, :not_implemented_yet}, entity}
  end

  @impl true
  def handle_cast({:tick, tick_count}, entity) do
    game_config = Application.get_env(:agent_mud, :game, [])
    tile = AgentMud.World.get_tile(entity.x, entity.y)

    new_entity = apply_tick_logic(entity, tile, tick_count, game_config)

    if new_entity.hp <= 0 do
      cause = determine_death_cause(entity, tile, new_entity.hp)
      Phoenix.PubSub.broadcast(AgentMud.PubSub, "entity:#{entity.id}", {:dead, cause})
      {:stop, :normal, new_entity}
    else
      {:noreply, new_entity}
    end
  end

  @impl true
  def handle_cast(:stop, entity) do
    {:stop, :normal, entity}
  end

  defp apply_tick_logic(entity, tile, tick_count, config) do
    drain_multiplier = case entity.status do
      :active -> 1.0
      :grace -> 1.0
      :hibernating -> if(entity.kind == :human, do: 0.0, else: 0.1)
    end

    new_hunger = min(100.0, entity.hunger + config[:hunger_drain] * drain_multiplier)
    new_thirst = min(100.0, entity.thirst + config[:thirst_drain] * drain_multiplier)

    hp_damage = apply_survival_damage(new_hunger, new_thirst, tile, entity, config)
    new_hp = entity.hp + hp_damage

    new_quota = case entity.status do
      :active -> min(entity.max_action_quota, entity.action_quota + config[:quota_regen])
      :grace -> min(entity.max_action_quota, entity.action_quota + config[:quota_regen])
      :hibernating -> entity.action_quota
    end

    %{entity
      | hunger: new_hunger,
        thirst: new_thirst,
        hp: new_hp,
        action_quota: new_quota,
        tick_count: tick_count
    }
  end

  defp apply_survival_damage(hunger, thirst, tile, entity, config) do
    hunger_damage = if hunger >= 90.0, do: -config[:hunger_damage], else: 0.0
    thirst_damage = if thirst >= 90.0, do: -config[:thirst_damage], else: 0.0

    radiation_damage = if tile do
      base_damage = tile.radiation_level * 1.5
      entity.radiation_resistance * base_damage
    else
      0.0
    end

    -(hunger_damage + thirst_damage + radiation_damage)
  end

  defp determine_death_cause(_entity, tile, hp) do
    cond do
      tile && tile.radiation_level > 0.3 -> :radiation
      hp <= 0 -> :unknown
      true -> :unknown
    end
  end

  defp via(entity_id) do
    {:via, Registry, {@registry, entity_id}}
  end
end
