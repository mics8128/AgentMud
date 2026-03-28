defmodule AgentMud.Chronicle.AiRegistration do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :id, autogenerate: true}
  @foreign_key_type :id
  schema "ai_registrations" do
    field :id, :integer
    field :entity_id, :string
    field :name, :string
    field :personality, :string
    field :api_token, :string
    field :ip_address, :string
    field :is_alive, :boolean
    field :spawned_at, :utc_datetime
    field :died_at, :utc_datetime

    timestamps()
  end

  def changeset(ai_registration, attrs) do
    ai_registration
    |> cast(attrs, [:entity_id, :name, :personality, :api_token, :ip_address, :is_alive, :spawned_at, :died_at])
    |> validate_required([:entity_id, :name, :api_token, :ip_address])
    |> validate_format(:entity_id, ~r/^\d+$/)
    |> unique_constraint(:entity_id)
    |> unique_constraint(:api_token)
  end

  defp validate_format(changeset, field, format) do
    validate_change(changeset, field, fn _, value ->
      if value =~ format do
        []
      else
        [{field, "has invalid format"}]
      end
    end)
  end
end
