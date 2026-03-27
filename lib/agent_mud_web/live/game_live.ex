defmodule AgentMudWeb.GameLive do
  @moduledoc false

  use AgentMudWeb, :live_view

  alias AgentMud.{Entity, EntityServer, World}

  @map_radius 15

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      entity = Entity.new(:human, "異變者-#{:rand.uniform(9999)}", 0, 0)
      {:ok, _pid} = AgentMud.EntitySupervisor.spawn_entity(entity)

      Phoenix.PubSub.subscribe(AgentMud.PubSub, "entity:#{entity.id}")
      Phoenix.PubSub.subscribe(AgentMud.PubSub, "tick")

      tiles = World.get_tiles_in_range(entity.x, entity.y, @map_radius)
      tile = World.get_tile(entity.x, entity.y)

      {:ok,
       socket
       |> assign(entity: entity)
       |> assign(tiles: tiles)
       |> assign(current_tile: tile)
       |> assign(log: ["你在大崩壞後的廢土中甦醒了...", "使用 WASD 或方向鍵移動，探索這個世界。"])
       |> assign(tick: 0)}
    else
      {:ok, assign(socket, entity: nil, tiles: %{}, current_tile: nil, log: [], tick: 0)}
    end
  end

  @impl true
  def handle_event("move", %{"dx" => dx, "dy" => dy}, socket) do
    entity = socket.assigns.entity
    result = EntityServer.move(entity.id, dx, dy)

    case result do
      {:ok, _tile} ->
        new_entity = EntityServer.get_state(entity.id)
        tiles = World.get_tiles_in_range(new_entity.x, new_entity.y, @map_radius)
        current = World.get_tile(new_entity.x, new_entity.y)

        {:noreply,
         socket
         |> assign(entity: new_entity)
         |> assign(tiles: tiles)
         |> assign(current_tile: current)}

      {:error, :impassable, reason} ->
        {:noreply, add_log(socket, "你無法前進 — #{reason}")}

      {:error, :void} ->
        {:noreply, add_log(socket, "前方是虛空，無法通過。")}
    end
  end

  @impl true
  def handle_event("key", %{"key" => key}, socket) do
    dx = case key do
      "ArrowLeft" -> -1
      "a" -> -1
      "ArrowRight" -> 1
      "d" -> 1
      _ -> 0
    end

    dy = case key do
      "ArrowUp" -> -1
      "w" -> -1
      "ArrowDown" -> 1
      "s" -> 1
      _ -> 0
    end

    if dx != 0 or dy != 0 do
      handle_event("move", %{"dx" => dx, "dy" => dy}, socket)
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_info({:tick, count}, socket) do
    entity = socket.assigns.entity

    new_socket =
      if entity && EntityServer.exists?(entity.id) do
        EntityServer.apply_tick(entity.id, count)
        new_entity = EntityServer.get_state(entity.id)

        cond do
          new_entity.hunger > 70 ->
            add_log(socket, "你感到飢餓...")

          new_entity.thirst > 70 ->
            add_log(socket, "你感到口渴...")

          true ->
            socket
        end
        |> assign(entity: new_entity, tick: count)
      else
        socket
      end

    {:noreply, new_socket}
  end

  def handle_info({:moved, _x, _y}, socket) do
    {:noreply, socket}
  end

  def handle_info(:dead, socket) do
    {:noreply, add_log(socket, "你已經死亡。世界繼續運轉...")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="h-screen w-screen overflow-hidden bg-gray-950 text-green-400 font-mono flex flex-col" phx-window-keydown="key" phx-target="@myself">
      <header class="flex items-center justify-between px-4 py-2 bg-gray-900 border-b border-green-900">
        <h1 class="text-lg font-bold text-green-300">廢土紀元 — AgentMud</h1>
        <div class="flex gap-4 text-xs">
          <span>座標: ({@entity.x}, {@entity.y})</span>
          <span>Tick: {@tick}</span>
        </div>
      </header>

      <div class="flex flex-1 overflow-hidden">
        <div class="flex-1 relative overflow-hidden">
          <.map_canvas tiles={@tiles} entity={@entity} radius={@map_radius} />
        </div>

        <aside class="w-72 bg-gray-900 border-l border-green-900 flex flex-col">
          <.status_panel entity={@entity} />
          <.tile_info tile={@current_tile} />
          <.log_panel log={@log} />
        </aside>
      </div>
    </div>
    """
  end

  defp add_log(socket, message) do
    log = Enum.take(socket.assigns.log ++ [message], -50)
    assign(socket, :log, log)
  end

  attr :tiles, :map, required: true
  attr :entity, :map, required: true
  attr :radius, :integer, required: true

  defp map_canvas(assigns) do
    ~H"""
    <div class="w-full h-full flex items-center justify-center p-2">
      <div class="inline-grid leading-none" style={"grid-template-columns: repeat(#{@radius * 2 + 1}, minmax(0, 1fr)); font-size: 14px;"}>
        <%= for dy <- -@radius..@radius do %>
          <%= for dx <- -@radius..@radius do %>
            <% tx = @entity.x + dx %>
            <% ty = @entity.y + dy %>
            <% tile = Map.get(@tiles, {tx, ty}) %>
            <% is_player = dx == 0 and dy == 0 %>
            <div
              class={"w-[20px] h-[20px] flex items-center justify-center cursor-pointer select-none #{tile_classes(tile, is_player)}"}
              phx-click={if not is_player, do: "move", else: nil}
              phx-value-dx={if not is_player, do: dx, else: nil}
              phx-value-dy={if not is_player, do: dy, else: nil}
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
  defp tile_char(%{biome: :river}), do: "≈"
  defp tile_char(%{biome: :forest}), do: "♠"
  defp tile_char(%{biome: :jungle}), do: "♣"
  defp tile_char(%{biome: :grassland}), do: ","
  defp tile_char(%{biome: :savanna}), do: "."
  defp tile_char(%{biome: :desert}), do: "."
  defp tile_char(%{biome: :tundra}), do: "⋅"
  defp tile_char(%{biome: :taiga}), do: "▲"
  defp tile_char(%{biome: :mountain}), do: "▲"
  defp tile_char(%{biome: :snow_peak}), do: "△"
  defp tile_char(%{biome: :wasteland}), do: "·"
  defp tile_char(%{biome: :ruins_zone}), do: "#"
  defp tile_char(%{biome: :radiation_zone}), do: "¤"
  defp tile_char(_), do: " "

  defp tile_classes(tile, is_player) do
    if is_player do
      "bg-yellow-500/30 text-yellow-300 font-bold"
    else
      "bg-transparent " <> biome_color(tile)
    end
  end

  defp biome_color(%{biome: :ocean}), do: "text-blue-600"
  defp biome_color(%{biome: :lake}), do: "text-blue-500"
  defp biome_color(%{biome: :river}), do: "text-blue-400"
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
    names = Enum.map(resources, fn r -> resource_name(r.type) end)
    " — " <> Enum.join(names, ", ")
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
      </div>
    </div>
    """
  end

  attr :label, :string, required: true
  attr :value, :float, required: true
  attr :max, :float, required: true
  attr :color, :string, required: true

  defp bar(assigns) do
    pct = max(0, min(100, assigns.value / assigns.max * 100))
    assigns = assign(assigns, :pct, pct)
    ~H"""
    <div class="flex items-center gap-2">
      <span class="w-8 text-right">{@label}</span>
      <div class="flex-1 h-3 bg-gray-800 rounded-sm overflow-hidden">
        <div class={"h-full #{@color} transition-all duration-300"} style={"width: #{@pct}%"}></div>
      </div>
      <span class="w-12 text-right">{:erlang.float_to_binary(@value, decimals: 0)}/{:erlang.float_to_binary(@max, decimals: 0)}</span>
    </div>
    """
  end

  attr :tile, :any, required: true

  defp tile_info(assigns) do
    ~H"""
    <div class="p-3 border-b border-green-900 text-xs">
      <h3 class="font-bold text-green-300 mb-1">所在地</h3>
      <%= if @tile do %>
        <p>{biome_label(@tile.biome)} · {biome_detail(@tile)}</p>
        <p :if={length(@tile.resources) > 0} class="mt-1 text-green-500">
          資源: {Enum.map(@tile.resources, &resource_name(&1.type)) |> Enum.join(", ")}
        </p>
        <p :if={@tile.radiation_level > 0.1} class="mt-1 text-red-400">
          ⚠ 輻射等級: {:erlang.float_to_binary(@tile.radiation_level, decimals: 2)}
        </p>
      <% else %>
        <p class="text-gray-500">未知區域</p>
      <% end %>
    </div>
    """
  end

  defp biome_detail(%{elevation: e, moisture: m, temperature: t}) do
    elev_str = cond do
      e > 0.7 -> "高海拔"
      e > 0.3 -> "丘陵"
      e > -0.05 -> "平地"
      true -> "低窪"
    end

    temp_str = cond do
      t > 0.6 -> "炎熱"
      t > 0.3 -> "溫和"
      t > 0.0 -> "涼爽"
      true -> "寒冷"
    end

    moist_str = if m > 0.5, do: "潮濕", else: "乾燥"
    "#{elev_str} · #{temp_str} · #{moist_str}"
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
