defmodule AgentMud.World.Generator.Noise do
  @moduledoc false

  @spec noise(number(), number(), integer()) :: float()
  def noise(x, y, seed \\ 0)

  def noise(x, y, seed) when is_number(x) and is_number(y) do
    ix = floor(x)
    iy = floor(y)
    fx = x - ix
    fy = y - iy

    sx = fx * fx * (3.0 - 2.0 * fx)
    sy = fy * fy * (3.0 - 2.0 * fy)

    n00 = hash(ix, iy, seed)
    n10 = hash(ix + 1, iy, seed)
    n01 = hash(ix, iy + 1, seed)
    n11 = hash(ix + 1, iy + 1, seed)

    nx0 = n00 + sx * (n10 - n00)
    nx1 = n01 + sx * (n11 - n01)

    nx0 + sy * (nx1 - nx0)
  end

  @spec fbm(number(), number(), keyword()) :: float()
  def fbm(x, y, opts \\ []) do
    octaves = Keyword.get(opts, :octaves, 4)
    lacunarity = Keyword.get(opts, :lacunarity, 2.0)
    persistence = Keyword.get(opts, :persistence, 0.5)
    seed = Keyword.get(opts, :seed, 0)

    do_fbm(x, y, seed, octaves, lacunarity, persistence, 0.0, 1.0)
  end

  @spec ridged(number(), number(), keyword()) :: float()
  def ridged(x, y, opts \\ []) do
    octaves = Keyword.get(opts, :octaves, 4)
    lacunarity = Keyword.get(opts, :lacunarity, 2.0)
    persistence = Keyword.get(opts, :persistence, 0.5)
    seed = Keyword.get(opts, :seed, 0)

    do_ridged(x, y, seed, octaves, lacunarity, persistence, 0.0, 1.0)
  end

  defp do_fbm(_x, _y, _seed, 0, _lac, _pers, acc, _amp), do: acc

  defp do_fbm(x, y, seed, octaves, lac, pers, acc, amp) do
    val = noise(x, y, seed + octaves * 31)
    do_fbm(x * lac, y * lac, seed, octaves - 1, lac, pers, acc + amp * val, amp * pers)
  end

  defp do_ridged(_x, _y, _seed, 0, _lac, _pers, acc, _amp), do: acc

  defp do_ridged(x, y, seed, octaves, lac, pers, acc, amp) do
    val = noise(x, y, seed + octaves * 47)
    ridged_val = 1.0 - abs(val * 2.0 - 1.0)

    do_ridged(
      x * lac,
      y * lac,
      seed,
      octaves - 1,
      lac,
      pers,
      acc + amp * ridged_val * ridged_val,
      amp * pers
    )
  end

  defp hash(x, y, seed) do
    :erlang.phash2({x, y, seed}, 1_000_000) / 1_000_000.0
  end
end
