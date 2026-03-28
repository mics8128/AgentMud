defmodule AgentMud.World do
  @moduledoc false

  alias AgentMud.World.{Chunk, ChunkSupervisor, Generator}

  @world_seed 42

  def get_tile(x, y) do
    {cx, cy} = Generator.world_to_chunk(x, y)
    ensure_chunk(cx, cy)
    Chunk.get_tile(cx, cy, x, y)
  end

  def get_tiles_in_range(x, y, radius) do
    {min_cx, min_cy} = Generator.world_to_chunk(x - radius, y - radius)
    {max_cx, max_cy} = Generator.world_to_chunk(x + radius, y + radius)

    for cx <- min_cx..max_cx,
        cy <- min_cy..max_cy,
        reduce: %{} do
      acc ->
        ensure_chunk(cx, cy)
        Map.merge(acc, Chunk.get_tiles_in_range(cx, cy, x, y, radius))
    end
  end

  def ensure_chunk(cx, cy) do
    ChunkSupervisor.ensure_chunk(cx, cy, @world_seed)
  end

  def update_tile(x, y, updates) do
    {cx, cy} = Generator.world_to_chunk(x, y)
    case Chunk.update_tile(cx, cy, x, y, updates) do
      {:ok, tile} -> {:ok, tile}
      {:error, :not_found} -> {:error, :not_found}
    end
  end

  def world_seed, do: @world_seed
end
