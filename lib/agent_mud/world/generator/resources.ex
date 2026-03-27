defmodule AgentMud.World.Generator.Resources do
  @moduledoc false

  alias AgentMud.World.Tile
  alias AgentMud.World.Generator.Noise

  @spec assign(Tile.t(), integer()) -> Tile.t()
  def assign(%Tile{} = tile, seed) do
    resources = generate_resources(tile, seed)
    %{tile | resources: resources}
  end

  defp generate_resources(tile, seed) do
    base = biome_resources(tile.biome)
    n1 = Noise.noise(tile.x * 0.1, tile.y * 0.1, seed + 9000)
    n2 = Noise.noise(tile.x * 0.15, tile.y * 0.15, seed + 9100)

    base
    |> Enum.filter(fn _ -> n1 > 0.3 end)
    |> Enum.map(fn {type, max_amount, regen} ->
      amount = floor(max_amount * (0.5 + n2 * 0.5))
      %{type: type, amount: amount, max_amount: max_amount, regen_rate: regen}
    end)
  end

  defp biome_resources(:mountain),
    do: [{:stone, 100, 0.01}, {:iron_ore, 40, 0.005}, {:copper_ore, 30, 0.005}]

  defp biome_resources(:snow_peak), do: [{:ice, 50, 0.02}, {:stone, 80, 0.01}]

  defp biome_resources(:forest),
    do: [{:wood, 120, 0.1}, {:fiber, 60, 0.08}, {:herb, 20, 0.05}]

  defp biome_resources(:jungle),
    do: [{:wood, 150, 0.12}, {:herb, 40, 0.06}, {:fiber, 80, 0.1}]

  defp biome_resources(:taiga),
    do: [{:wood, 100, 0.06}, {:herb, 15, 0.03}, {:stone, 30, 0.01}]

  defp biome_resources(:grassland),
    do: [{:herb, 25, 0.08}, {:clay, 40, 0.01}, {:fiber, 30, 0.06}]

  defp biome_resources(:savanna), do: [{:herb, 15, 0.04}, {:clay, 30, 0.01}]
  defp biome_resources(:desert), do: [{:sand, 80, 0.0}, {:salt, 20, 0.0}]
  defp biome_resources(:tundra), do: [{:stone, 40, 0.005}, {:ice, 30, 0.01}]

  defp biome_resources(:wasteland),
    do: [{:scrap, 15, 0.001}, {:stone, 20, 0.01}]

  defp biome_resources(:river),
    do: [{:water, 200, 0.5}, {:fish, 30, 0.1}, {:sand, 40, 0.02}]

  defp biome_resources(:lake),
    do: [{:water, 300, 0.5}, {:fish, 50, 0.1}, {:sand, 30, 0.01}]

  defp biome_resources(:ruins_zone),
    do: [{:scrap, 60, 0.001}, {:electronic_parts, 20, 0.0}, {:blueprint_fragment, 5, 0.0}]

  defp biome_resources(:radiation_zone),
    do: [{:mutated_material, 30, 0.0}, {:energy_crystal, 10, 0.0}, {:scrap, 40, 0.001}]

  defp biome_resources(_), do: []
end
