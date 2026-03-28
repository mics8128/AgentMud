defmodule AgentMud.World.Tile do
  @moduledoc false

  @type biome ::
          :ocean
          | :lake
          | :river
          | :forest
          | :jungle
          | :grassland
          | :savanna
          | :desert
          | :tundra
          | :taiga
          | :mountain
          | :snow_peak
          | :wasteland
          | :ruins_zone
          | :radiation_zone

  @type terrain_detail :: :flat | :hills | :cliff | :valley | :ridge | :canyon

  @type water_type :: nil | :river | :lake | :ocean

  @type vegetation_type ::
          nil
          | :grass
          | :bush
          | :deciduous_tree
          | :conifer_tree
          | :jungle_tree
          | :cactus
          | :dead_tree

  @type resource :: %{
          type: atom(),
          amount: non_neg_integer(),
          max_amount: non_neg_integer(),
          regen_rate: float()
        }

  @type t :: %__MODULE__{
          x: integer(),
          y: integer(),
          elevation: float(),
          moisture: float(),
          temperature: float(),
          biome: biome(),
          terrain_detail: terrain_detail(),
          water_type: water_type(),
          water_flow: float(),
          vegetation_density: float(),
          vegetation_type: vegetation_type(),
          resources: [resource()],
          radiation_level: float(),
          danger_level: float(),
          ruin_id: nil | integer(),
          structure_id: nil | integer(),
          explored_by: MapSet.t(),
          last_tick_activity: integer()
        }

  @enforce_keys [:x, :y]
  defstruct x: 0,
            y: 0,
            elevation: 0.0,
            moisture: 0.0,
            temperature: 0.5,
            biome: :grassland,
            terrain_detail: :flat,
            water_type: nil,
            water_flow: 0.0,
            vegetation_density: 0.0,
            vegetation_type: nil,
            resources: [],
            radiation_level: 0.0,
            danger_level: 0.0,
            ruin_id: nil,
            structure_id: nil,
            explored_by: MapSet.new(),
            last_tick_activity: 0
end
