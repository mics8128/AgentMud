defmodule AgentMud.World.Generator.Ruins do
  @moduledoc false

  alias AgentMud.World.Tile
  alias AgentMud.World.Generator.Noise

  @spec assign(Tile.t(), integer()) :: Tile.t()
  def assign(%Tile{} = tile, seed) do
    ruin_noise =
      Noise.fbm(tile.x * 0.002, tile.y * 0.002, seed: seed + 8000, octaves: 3, persistence: 0.5)

    rad_noise =
      Noise.fbm(tile.x * 0.003, tile.y * 0.003, seed: seed + 8500, octaves: 2, persistence: 0.4)

    danger_noise = Noise.noise(tile.x * 0.01, tile.y * 0.01, seed + 8800)

    {radiation, danger, ruin_id, biome_override} = compute(tile, ruin_noise, rad_noise)

    tile = %{
      tile
      | radiation_level: radiation,
        danger_level: danger + danger_noise * 0.1,
        ruin_id: ruin_id
    }

    if biome_override, do: %{tile | biome: biome_override}, else: tile
  end

  defp compute(tile, ruin_noise, rad_noise) do
    base_radiation = max(0.0, rad_noise - 0.6) * 2.5
    base_danger = ruin_noise * 0.3
    is_land = tile.elevation >= 0.05 and tile.water_type == nil

    cond do
      rad_noise > 0.75 and is_land ->
        {min(1.0, base_radiation), 0.6 + base_danger, nil, :radiation_zone}

      ruin_noise > 0.7 and is_land and tile.elevation < 0.5 ->
        ruin_id =
          if ruin_noise > 0.8,
            do: :erlang.phash2({floor(tile.x / 10), floor(tile.y / 10)}, 1_000_000),
            else: nil

        {base_radiation * 0.3, 0.4 + base_danger, ruin_id, :ruins_zone}

      true ->
        {base_radiation * 0.1, base_danger, nil, nil}
    end
  end
end
