defmodule AgentMud.World.Generator.Elevation do
  @moduledoc false

  alias AgentMud.World.Generator.Noise

  @spec generate(integer(), integer(), integer()) :: float()
  def generate(x, y, seed) do
    continental = Noise.fbm(x * 0.002, y * 0.002, seed: seed, octaves: 3, persistence: 0.5)
    hills = Noise.fbm(x * 0.008, y * 0.008, seed: seed + 1000, octaves: 4, persistence: 0.5)

    mountains =
      Noise.ridged(x * 0.005, y * 0.005, seed: seed + 2000, octaves: 5, persistence: 0.6)

    detail = Noise.fbm(x * 0.03, y * 0.03, seed: seed + 3000, octaves: 3, persistence: 0.3)

    raw = continental * 0.4 + hills * 0.25 + mountains * 0.25 + detail * 0.1

    sea_level = 0.38

    if raw < sea_level do
      max(-1.0, raw / sea_level * 0.3 - 0.3)
    else
      min(1.0, (raw - sea_level) / (1.0 - sea_level))
    end
  end
end
