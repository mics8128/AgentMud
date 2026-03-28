defmodule AgentMud.Repo.Migrations.CreateDeathRecords do
  use Ecto.Migration

  def change do
    create table(:death_records, primary_key: false) do
      add :id, :bigserial, primary_key: true
      add :entity_id, :string, null: false
      add :entity_name, :string, null: false
      add :entity_kind, :string, null: false
      add :x, :integer, null: false
      add :y, :integer, null: false
      add :cause, :string, null: false
      add :killer_id, :string
      add :killer_name, :string
      add :inventory_snapshot, :map
      add :tick_count, :integer, null: false
      add :survival_seconds, :integer
      timestamps()
    end

    create index(:death_records, [:x, :y])
    create index(:death_records, [:entity_kind])
    create index(:death_records, [:inserted_at])
  end
end
