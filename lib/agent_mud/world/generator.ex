defmodule AgentMud.World.Generator do
  @moduledoc false

  alias AgentMud.World.Tile
  alias AgentMud.World.Generator.{Elevation, Hydrology, Biome, Resources, Ruins}

  @chunk_size 32

  @spec generate_tile(integer(), integer(), integer()) :: Tile.t()
  def generate_tile(x, y, seed) do
    tile = %Tile{x: x, y: y}
    tile = %{tile | elevation: Elevation.generate(x, y, seed)}

    {moisture, temperature, water_flow, water_type} =
      Hydrology.generate(x, y, seed, tile.elevation)

    tile = %{
      tile
      | moisture: moisture,
        temperature: temperature,
        water_flow: water_flow,
        water_type: water_type
    }

    tile = Biome.assign(tile)
    tile = Resources.assign(tile, seed)
    tile = Ruins.assign(tile, seed)
    tile
  end

  @spec generate_chunk(integer(), integer(), integer()) :: %{{integer(), integer()} => Tile.t()}
  def generate_chunk(cx, cy, seed) do
    start_x = cx * @chunk_size
    start_y = cy * @chunk_size

    for tx <- start_x..(start_x + @chunk_size - 1),
        ty <- start_y..(start_y + @chunk_size - 1),
        into: %{} do
      {{tx, ty}, generate_tile(tx, ty, seed)}
    end
  end

  @spec chunk_size() :: pos_integer()
  def chunk_size, do: @chunk_size

  @spec world_to_chunk(integer(), integer()) :: {integer(), integer()}
  def world_to_chunk(x, y) do
    {to_chunk_coord(x), to_chunk_coord(y)}
  end

  defp to_chunk_coord(n) when n >= 0, do: div(n, @chunk_size)
  defp to_chunk_coord(n), do: div(n + 1, @chunk_size) - 1
end
