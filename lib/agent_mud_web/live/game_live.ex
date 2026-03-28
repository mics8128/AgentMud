defmodule AgentMudWeb.GameLive do
  @moduledoc false

  use AgentMudWeb, :live_view

  alias AgentMud.{Entity, EntityServer, World}

  @map_radius 15

  @impl true
  def mount(_params, _session, socket) do
    entity = Entity.new(:human, "異變者-#{:rand.uniform(9999)}", 0, 0)

    socket =
      socket
      |> assign(:entity, entity)
      |> assign(:tiles, %{})
      |> assign(:current_tile, nil)
      |> assign(:log, [])
      |> assign(:tick, 0)
      |> assign(:world_ready, false)
      |> assign(:page_title, "廢土紀元")

    if connected?(socket) do
      {:ok, _pid} = AgentMud.EntitySupervisor.spawn_entity(entity)
      Phoenix.PubSub.subscribe(AgentMud.PubSub, "entity:#{entity.id}")
      Phoenix.PubSub.subscribe(AgentMud.PubSub, "tick")

      {:ok,
       socket
       |> hydrate_world(entity)
       |> assign(:world_ready, true)
       |> assign(:log, ["你在大崩壞後的廢土中甦醒了...", "使用 WASD / 方向鍵或點擊附近地圖移動。"])}
    else
      {:ok, socket}
    end
  end

  @impl true
  def handle_event("move", %{"dx" => dx, "dy" => dy}, socket) do
    entity = socket.assigns.entity
    dx = String.to_integer(dx)
    dy = String.to_integer(dy)

    case EntityServer.move(entity.id, dx, dy) do
      {:ok, _tile} ->
        new_entity = EntityServer.get_state(entity.id)

        {:noreply,
         socket
         |> assign(:entity, new_entity)
         |> hydrate_world(new_entity)}

      {:error, :impassable, reason} ->
        {:noreply, add_log(socket, "你無法前進 - #{reason}")}

      {:error, :void} ->
        {:noreply, add_log(socket, "前方是虛空，無法通過。")}
    end
  end

  @impl true
  def handle_event("gather", _, socket) do
    entity = socket.assigns.entity

    case EntityServer.gather(entity.id) do
      {:ok, item_type} ->
        new_entity = EntityServer.get_state(entity.id)
        item_name = item_name(item_type)
        {:noreply, add_log(socket, "採集了 #{item_name}")}
      {:error, :no_resources} ->
        {:noreply, add_log(socket, "這裡沒有可採集的資源")}
      {:error, :insufficient_quota} ->
        {:noreply, add_log(socket, "行動配額不足")}
      {:error, reason} ->
        {:noreply, add_log(socket, "採集失敗: #{inspect(reason)}")}
    end
  end

  @impl true
  def handle_event("consume", %{"item" => item}, socket) do
    entity = socket.assigns.entity
    item_type = String.to_atom(item)

    case EntityServer.consume(entity.id, item_type) do
      {:ok, _updated_entity} ->
        new_entity = EntityServer.get_state(entity.id)
        item_name = item_name(item_type)
        {:noreply, socket |> assign(:entity, new_entity) |> add_log(socket, "消耗了 #{item_name}")}
      {:error, :not_found} ->
        {:noreply, add_log(socket, "沒有這個物品")}
      {:error, :insufficient_quota} ->
        {:noreply, add_log(socket, "行動配額不足")}
      {:error, reason} ->
        {:noreply, add_log(socket, "消耗失敗: #{inspect(reason)}")}
    end
  end

  @impl true
  def handle_event("key", %{"key" => key}, socket) do
    case key do
      "ArrowLeft" -> handle_event("move", %{"dx" => "-1", "dy" => "0"}, socket)
      "a" -> handle_event("move", %{"dx" => "-1", "dy" => "0"}, socket)
      "ArrowRight" -> handle_event("move", %{"dx" => "1", "dy" => "0"}, socket)
      "d" -> handle_event("move", %{"dx" => "1", "dy" => "0"}, socket)
      "ArrowUp" -> handle_event("move", %{"dx" => "0", "dy" => "-1"}, socket)
      "w" -> handle_event("move", %{"dx" => "0", "dy" => "-1"}, socket)
      "ArrowDown" -> handle_event("move", %{"dx" => "0", "dy" => "1"}, socket)
      "s" -> handle_event("move", %{"dx" => "0", "dy" => "1"}, socket)
      "g" -> handle_event("gather", %{}, socket)
      "e" -> handle_event("consume", %{"item" => "water"}, socket)
      _ -> {:noreply, socket}
    end
  end

  @impl true
  def handle_info({:tick, count}, socket) do
    entity = socket.assigns.entity

    socket =
      if EntityServer.exists?(entity.id) do
        EntityServer.apply_tick(entity.id, count)
        new_entity = EntityServer.get_state(entity.id)

        socket
        |> maybe_log_survival(new_entity)
        |> assign(:entity, new_entity)
        |> assign(:tick, count)
      else
        socket
      end

    {:noreply, socket}
  end

  @impl true
  def handle_info({:moved, _x, _y}, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_info(:dead, socket) do
    {:noreply, add_log(socket, "你已經死亡。世界仍在繼續運轉...")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div
        class="h-screen w-screen overflow-hidden bg-gray-950 text-green-400 font-mono flex flex-col"
        phx-window-keydown="key"
      >
        <header class="flex items-center justify-between px-4 py-2 bg-gray-900 border-b border-green-900">
          <h1 class="text-lg font-bold text-green-300">廢土紀元 - AgentMud</h1>
          <div class="flex gap-4 text-xs">
            <span>座標: ({@entity.x}, {@entity.y})</span>
            <span>Tick: {@tick}</span>
          </div>
        </header>

        <div class="flex flex-1 overflow-hidden">
          <div class="flex-1 overflow-hidden">
            <div :if={!@world_ready} class="h-full flex items-center justify-center">
              <p class="text-green-500 animate-pulse">正在連接世界...</p>
            </div>

            <.map_canvas :if={@world_ready} tiles={@tiles} entity={@entity} radius={@map_radius} />
          </div>

          <aside class="w-80 bg-gray-900 border-l border-green-900 flex flex-col">
            <.status_panel entity={@entity} />
            <.tile_info tile={@current_tile} />
            <.log_panel log={@log} />
          </aside>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp hydrate_world(socket, entity) do
    tiles = World.get_tiles_in_range(entity.x, entity.y, @map_radius)
    current_tile = World.get_tile(entity.x, entity.y)

    socket
    |> assign(:tiles, tiles)
    |> assign(:current_tile, current_tile)
  end

  defp maybe_log_survival(socket, entity) do
    cond do
      entity.thirst > 70.0 -> add_log(socket, "你感到口渴...")
      entity.hunger > 70.0 -> add_log(socket, "你感到飢餓...")
      true -> socket
    end
  end

  defp add_log(socket, message) do
    assign(socket, :log, Enum.take(socket.assigns.log ++ [message], -50))
  end

  attr :tiles, :map, required: true
  attr :entity, :map, required: true
  attr :radius, :integer, required: true

  defp map_canvas(assigns) do
    ~H"""
    <div class="w-full h-full flex items-center justify-center p-2 overflow-auto">
      <div
        class="inline-grid leading-none"
        style={"grid-template-columns: repeat(#{@radius * 2 + 1}, 20px); font-size: 14px;"}
      >
        <%= for dy <- -@radius..@radius do %>
          <%= for dx <- -@radius..@radius do %>
            <% tx = @entity.x + dx %>
            <% ty = @entity.y + dy %>
            <% tile = Map.get(@tiles, {tx, ty}) %>
            <% is_player = dx == 0 and dy == 0 %>
            <div
              class={[
                "w-[20px] h-[20px] flex items-center justify-center select-none",
                !is_player && "cursor-pointer",
                tile_classes(tile, is_player)
              ]}
              phx-click={if(!is_player, do: "move")}
              phx-value-dx={if(!is_player, do: Integer.to_string(dx))}
              phx-value-dy={if(!is_player, do: Integer.to_string(dy))}
              title={tile_tooltip(tile, tx, ty)}
            >
              <%= if is_player do %>
                @
              <% else %>
                {tile_char(tile)}
              <% end %>
            </div>
          <% end %>
        <% end %>
      </div>
    </div>
    """
  end

  defp tile_char(%{biome: :ocean}), do: "~"
  defp tile_char(%{biome: :lake}), do: "~"
  defp tile_char(%{biome: :river}), do: "~"
  defp tile_char(%{biome: :forest}), do: "T"
  defp tile_char(%{biome: :jungle}), do: "J"
  defp tile_char(%{biome: :grassland}), do: ","
  defp tile_char(%{biome: :savanna}), do: "."
  defp tile_char(%{biome: :desert}), do: "."
  defp tile_char(%{biome: :tundra}), do: "*"
  defp tile_char(%{biome: :taiga}), do: "A"
  defp tile_char(%{biome: :mountain}), do: "^"
  defp tile_char(%{biome: :snow_peak}), do: "M"
  defp tile_char(%{biome: :wasteland}), do: "-"
  defp tile_char(%{biome: :ruins_zone}), do: "#"
  defp tile_char(%{biome: :radiation_zone}), do: "!"
  defp tile_char(_), do: " "

  defp tile_classes(_tile, true), do: "bg-yellow-500/30 text-yellow-300 font-bold"
  defp tile_classes(tile, false), do: "bg-transparent " <> biome_color(tile)

  defp biome_color(%{biome: :ocean}), do: "text-blue-600"
  defp biome_color(%{biome: :lake}), do: "text-blue-500"
  defp biome_color(%{biome: :river}), do: "text-cyan-400"
  defp biome_color(%{biome: :forest}), do: "text-green-600"
  defp biome_color(%{biome: :jungle}), do: "text-green-700"
  defp biome_color(%{biome: :grassland}), do: "text-green-400"
  defp biome_color(%{biome: :savanna}), do: "text-yellow-600"
  defp biome_color(%{biome: :desert}), do: "text-yellow-500"
  defp biome_color(%{biome: :tundra}), do: "text-blue-200"
  defp biome_color(%{biome: :taiga}), do: "text-green-500"
  defp biome_color(%{biome: :mountain}), do: "text-gray-400"
  defp biome_color(%{biome: :snow_peak}), do: "text-white"
  defp biome_color(%{biome: :wasteland}), do: "text-gray-500"
  defp biome_color(%{biome: :ruins_zone}), do: "text-orange-400"
  defp biome_color(%{biome: :radiation_zone}), do: "text-red-500"
  defp biome_color(_), do: "text-gray-700"

  defp tile_tooltip(tile, x, y) do
    if tile do
      biome_label(tile.biome) <> " (#{x}, #{y})" <> resources_text(tile)
    else
      "未知 (#{x}, #{y})"
    end
  end

  defp biome_label(:ocean), do: "海洋"
  defp biome_label(:lake), do: "湖泊"
  defp biome_label(:river), do: "河流"
  defp biome_label(:forest), do: "森林"
  defp biome_label(:jungle), do: "叢林"
  defp biome_label(:grassland), do: "草原"
  defp biome_label(:savanna), do: "乾草原"
  defp biome_label(:desert), do: "沙漠"
  defp biome_label(:tundra), do: "凍原"
  defp biome_label(:taiga), do: "針葉林"
  defp biome_label(:mountain), do: "山脈"
  defp biome_label(:snow_peak), do: "雪峰"
  defp biome_label(:wasteland), do: "荒地"
  defp biome_label(:ruins_zone), do: "廢墟"
  defp biome_label(:radiation_zone), do: "輻射區"
  defp biome_label(_), do: "未知"

  defp resources_text(%{resources: []}), do: ""

  defp resources_text(%{resources: resources}) do
    " - " <> Enum.map_join(resources, ", ", &resource_name(&1.type))
  end

  defp resources_text(_), do: ""

  defp resource_name(:wood), do: "木材"
  defp resource_name(:stone), do: "石材"
  defp resource_name(:iron_ore), do: "鐵礦"
  defp resource_name(:copper_ore), do: "銅礦"
  defp resource_name(:fiber), do: "纖維"
  defp resource_name(:herb), do: "藥草"
  defp resource_name(:clay), do: "黏土"
  defp resource_name(:water), do: "水"
  defp resource_name(:fish), do: "魚"
  defp resource_name(:sand), do: "砂"
  defp resource_name(:salt), do: "鹽"
  defp resource_name(:scrap), do: "殘片"
  defp resource_name(:ice), do: "冰"
  defp resource_name(:electronic_parts), do: "電子零件"
  defp resource_name(:blueprint_fragment), do: "藍圖殘頁"
  defp resource_name(:mutated_material), do: "變異材料"
  defp resource_name(:energy_crystal), do: "能量結晶"
  defp resource_name(other), do: Atom.to_string(other)

  attr :entity, :map, required: true

  defp status_panel(assigns) do
    ~H"""
    <div class="p-3 border-b border-green-900">
      <h2 class="text-sm font-bold text-green-300 mb-2">{@entity.name}</h2>
      <div class="space-y-1 text-xs">
        <.bar label="HP" value={@entity.hp} max={@entity.max_hp} color="bg-red-600" />
        <.bar label="飢餓" value={@entity.hunger} max={100.0} color="bg-orange-600" />
        <.bar label="口渴" value={@entity.thirst} max={100.0} color="bg-blue-600" />
        <.bar label="配額" value={@entity.action_quota} max={@entity.max_action_quota} color="bg-green-600" />
      </div>
      <div class="mt-2 text-xs">
        <h3 class="font-bold text-green-300 mb-1">背包</h3>
        <div class="text-green-400">
          {if Enum.empty?(@entity.inventory), do: "空", else: render_inventory(@entity.inventory))}
        </div>
      </div>
    </div>
    """
  end

  defp render_inventory(inventory) do
    inventory
    |> Enum.sort_by(fn {item, count} -> -count end)
    |> Enum.map(fn {item, count} ->
      "#{item_name(item)} x#{count}"
    end)
    |> Enum.join(", ")
  end

  defp item_name(:water), do: "水"
  defp item_name(:herb), do: "藥草"
  defp item_name(:fish), do: "魚"
  defp item_name(:ice), do: "冰"
  defp item_name(:wood), do: "木材"
  defp item_name(:stone), do: "石材"
  defp item_name(:fiber), do: "纖維"
  defp item_name(:scrap), do: "殘片"
  defp item_name(other), do: Atom.to_string(other)

  attr :label, :string, required: true
  attr :value, :float, required: true
  attr :max, :float, required: true
  attr :color, :string, required: true

  defp bar(assigns) do
    assigns = assign(assigns, :pct, max(0.0, min(100.0, assigns.value / assigns.max * 100.0)))

    ~H"""
    <div class="flex items-center gap-2">
      <span class="w-8 text-right">{@label}</span>
      <div class="flex-1 h-3 bg-gray-800 rounded-sm overflow-hidden">
        <div class={"h-full #{@color} transition-all duration-300"} style={"width: #{@pct}%"}></div>
      </div>
      <span class="w-12 text-right">{round(@value)}/{round(@max)}</span>
    </div>
    """
  end

  attr :tile, :any, required: true

  defp tile_info(assigns) do
    ~H"""
    <div class="p-3 border-b border-green-900 text-xs">
      <h3 class="font-bold text-green-300 mb-1">所在地</h3>
      <%= if @tile do %>
        <p>{biome_label(@tile.biome)} - {biome_detail(@tile)}</p>

        <div :if={length(@tile.resources) > 0} class="mt-2">
          <h4 class="font-bold text-green-400 mb-1">可採集資源</h4>
          <div class="space-y-1">
            <%= for {resource_type, _deduction} <- gatherable_resources(@tile.resources) do %>
              <div class="flex items-center gap-2">
                <span>{resource_name(resource_type)}</span>
                <button
                  phx-click="gather"
                  class="px-2 py-1 bg-green-700 hover:bg-green-600 rounded text-white text-xs"
                >
                  採集 (G)
                </button>
              </div>
            <% end %>
          </div>
        </div>

        <div :if={Enum.empty?(@entity.inventory) == false} class="mt-2">
          <h4 class="font-bold text-green-400 mb-1">消耗物品</h4>
          <div class="space-y-1">
            <%= for {item_type, _count} <- consumable_items(@entity.inventory) do %>
              <div class="flex items-center gap-2">
                <span>{item_name(item_type)} x{@entity.inventory[item_type]}</span>
                <button
                  phx-click="consume"
                  phx-value-item={Atom.to_string(item_type)}
                  class="px-2 py-1 bg-blue-700 hover:bg-blue-600 rounded text-white text-xs"
                >
                  消耗 (E)
                </button>
              </div>
            <% end %>
          </div>
        </div>

        <p :if={@tile.radiation_level > 0.1} class="mt-1 text-red-400">
          輻射: {:erlang.float_to_binary(@tile.radiation_level, decimals: 2)}
        </p>
      <% else %>
        <p class="text-gray-500">未知區域</p>
      <% end %>
    </div>
    """
  end

  defp gatherable_resources(resources) do
    Enum.filter(resources, fn %{amount: amount} -> amount > 0 end)
    |> Enum.map(fn %{type: type} -> {type, nil} end)
  end

  defp consumable_items(inventory) do
    Enum.filter(inventory, fn {item_type, _count} ->
      item_type in [:water, :herb, :fish, :ice]
    end)
  end

  defp biome_detail(%{elevation: e, moisture: m, temperature: t}) do
    elev =
      cond do
        e > 0.7 -> "高海拔"
        e > 0.3 -> "丘陵"
        e > -0.05 -> "平地"
        true -> "低窪"
      end

    temp =
      cond do
        t > 0.6 -> "炎熱"
        t > 0.3 -> "溫和"
        t > 0.0 -> "涼爽"
        true -> "寒冷"
      end

    moist = if(m > 0.5, do: "潮濕", else: "乾燥")
    Enum.join([elev, temp, moist], " / ")
  end

  attr :log, :list, required: true

  defp log_panel(assigns) do
    ~H"""
    <div class="flex-1 overflow-hidden flex flex-col">
      <h3 class="p-2 text-xs font-bold text-green-300 border-b border-green-900">事件紀錄</h3>
      <div id="game-log" class="flex-1 overflow-y-auto p-2 text-xs space-y-1">
        <%= for msg <- @log do %>
          <p class="text-green-500/80">{msg}</p>
        <% end %>
      </div>
    </div>
    """
  end
end
