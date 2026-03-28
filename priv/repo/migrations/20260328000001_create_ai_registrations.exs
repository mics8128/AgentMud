defmodule AgentMud.Repo.Migrations.CreateAiRegistrations do
  use Ecto.Migration

  def change do
    create table(:ai_registrations, primary_key: false) do
      add :id, :bigserial, primary_key: true
      add :entity_id, :string, null: false
      add :name, :string, null: false
      add :personality, :text
      add :api_token, :string, null: false
      add :ip_address, :string, null: false
      add :is_alive, :boolean, default: true, null: false
      add :spawned_at, :utc_datetime, null: false, default: fragment("NOW()")
      add :died_at, :utc_datetime
    end

    create unique_index(:ai_registrations, [:entity_id])
    create unique_index(:ai_registrations, [:api_token])
    create index(:ai_registrations, [:ip_address, :is_alive])
  end
end
