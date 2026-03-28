defmodule AgentMud.Entity do
  @moduledoc false

  @type kind :: :human | :agent

  @type t :: %__MODULE__{
          id: String.t(),
          name: String.t(),
          kind: kind(),
          x: integer(),
          y: integer(),
          hp: float(),
          max_hp: float(),
          hunger: float(),
          thirst: float(),
          action_quota: integer(),
          max_action_quota: integer(),
          tick_count: integer(),
          inventory: %{atom() => integer()},
          base_damage: integer(),
          radiation_resistance: float(),
          status: atom(),
          status_since_tick: integer(),
          camp_countdown_ref: reference() | nil
        }

  @enforce_keys [:id, :name, :kind, :x, :y]
  defstruct id: "",
            name: "",
            kind: :human,
            x: 0,
            y: 0,
            hp: 100.0,
            max_hp: 100.0,
            hunger: 0.0,
            thirst: 0.0,
            action_quota: 60,
            max_action_quota: 60,
            tick_count: 0,
            inventory: %{},
            base_damage: 10,
            radiation_resistance: 0.33,
            status: :active,
            status_since_tick: 0,
            camp_countdown_ref: nil

  def new(kind, name, x, y) do
    id = :erlang.unique_integer([:positive]) |> Integer.to_string()

    %__MODULE__{
      id: id,
      name: name,
      kind: kind,
      x: x,
      y: y,
      max_hp: if(kind == :human, do: 100.0, else: 35.0),
      hp: if(kind == :human, do: 100.0, else: 35.0),
      max_action_quota: if(kind == :human, do: 120, else: 60),
      action_quota: if(kind == :human, do: 120, else: 60),
      base_damage: if(kind == :human, do: 10, else: 12),
      radiation_resistance: if(kind == :human, do: 0.33, else: 1.0)
    }
  end
end
