defmodule AgentMud.Chronicle.DeathRecord do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :id, autogenerate: true}
  @foreign_key_type :id
  schema "death_records" do
    field :id, :integer
    field :entity_id, :string
    field :entity_name, :string
    field :entity_kind, :string
    field :x, :integer
    field :y, :integer
    field :cause, :string
    field :killer_id, :string
    field :killer_name, :string
    field :inventory_snapshot, :map
    field :tick_count, :integer
    field :survival_seconds, :integer

    timestamps()
  end

  def changeset(death_record, attrs) do
    death_record
    |> cast(attrs, [:entity_id, :entity_name, :entity_kind, :x, :y, :cause, :killer_id, :killer_name, :inventory_snapshot, :tick_count, :survival_seconds])
    |> validate_required([:entity_id, :entity_name, :entity_kind, :x, :y, :cause, :tick_count])
  end
end
