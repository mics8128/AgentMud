defmodule AgentMud.World.Generator.Biome do
  @moduledoc false

  alias AgentMud.World.Tile

  @spec assign(Tile.t()) :: Tile.t()
  def assign(%Tile{} = tile) do
    biome = determine_biome(tile.elevation, tile.moisture, tile.temperature, tile.water_type)
    terrain = determine_terrain(tile.elevation)
    {veg_density, veg_type} = determine_vegetation(biome, tile.moisture)

    %{
      tile
      | biome: biome,
        terrain_detail: terrain,
        vegetation_density: veg_density,
        vegetation_type: veg_type
    }
  end

  defp determine_biome(elevation, moisture, temperature, water_type) do
    cond do
      water_type == :ocean -> :ocean
      water_type == :lake -> :lake
      water_type == :river -> :river
      elevation < -0.05 -> :ocean
      elevation > 0.85 -> :snow_peak
      elevation > 0.65 -> :mountain
      temperature < -0.2 -> :tundra
      temperature < 0.1 -> if(moisture > 0.4, do: :taiga, else: :tundra)
      temperature > 0.7 and moisture < 0.2 -> :desert
      temperature > 0.5 and moisture < 0.35 -> :savanna
      moisture > 0.7 and temperature > 0.5 -> :jungle
      moisture > 0.5 -> :forest
      moisture > 0.3 -> :grassland
      true -> :wasteland
    end
  end

  defp determine_terrain(elevation) do
    cond do
      elevation > 0.8 -> :cliff
      elevation > 0.65 -> :ridge
      elevation > 0.4 -> :hills
      elevation > -0.05 -> :flat
      elevation > -0.2 -> :valley
      true -> :canyon
    end
  end

  defp determine_vegetation(biome, moisture) do
    {density, type} =
      case biome do
        :ocean -> {0.0, nil}
        :lake -> {0.0, nil}
        :river -> {0.3, :grass}
        :snow_peak -> {0.0, nil}
        :mountain -> {0.1, :bush}
        :tundra -> {0.05, :grass}
        :taiga -> {0.6, :conifer_tree}
        :desert -> {0.02, :cactus}
        :savanna -> {0.3, :grass}
        :jungle -> {0.9, :jungle_tree}
        :forest -> {0.7, :deciduous_tree}
        :grassland -> {0.4, :grass}
        :wasteland -> {0.05, :dead_tree}
        :ruins_zone -> {0.1, :dead_tree}
        :radiation_zone -> {0.02, :dead_tree}
      end

    {density * (0.7 + moisture * 0.3), type}
  end
end
