defmodule AgentMud.World.Generator.Hydrology do
  @moduledoc false

  alias AgentMud.World.Generator.Noise

  @spec generate(integer(), integer(), integer(), float()) ::
          {float(), float(), float(), atom() | nil}
  def generate(x, y, seed, elevation) do
    moisture = compute_moisture(x, y, seed, elevation)
    temperature = compute_temperature(x, y, elevation)
    {water_flow, water_type} = compute_water(x, y, seed, elevation, moisture)
    {moisture, temperature, water_flow, water_type}
  end

  defp compute_moisture(x, y, seed, elevation) do
    base = Noise.fbm(x * 0.006, y * 0.006, seed: seed + 5000, octaves: 4, persistence: 0.5)

    water_proximity =
      Noise.fbm(x * 0.004, y * 0.004, seed: seed + 5100, octaves: 2, persistence: 0.4)

    elev_penalty = if elevation > 0.6, do: 0.3, else: 0.0

    raw = base * 0.6 + water_proximity * 0.3 + (1.0 - elev_penalty) * 0.1
    max(0.0, min(1.0, raw))
  end

  defp compute_temperature(x, _y, elevation) do
    latitude_factor = 1.0 - min(1.0, abs(x) / 5000.0)
    elev_cooling = max(0.0, elevation) * 0.4

    raw = latitude_factor * 0.7 + 0.15 - elev_cooling
    max(-0.5, min(1.0, raw))
  end

  defp compute_water(x, y, seed, elevation, moisture) do
    river_noise = Noise.fbm(x * 0.003, y * 0.003, seed: seed + 6000, octaves: 3, persistence: 0.4)

    cond do
      elevation < -0.1 ->
        {1.0, :ocean}

      elevation < 0.05 and moisture > 0.65 ->
        {0.8, :lake}

      abs(river_noise - 0.5) < 0.02 and elevation > 0.05 and elevation < 0.6 ->
        {0.3 + moisture * 0.5, :river}

      true ->
        {0.0, nil}
    end
  end
end
