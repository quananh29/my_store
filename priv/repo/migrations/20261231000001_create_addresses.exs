defmodule MyStore.Repo.Migrations.CreateAddresses do
  use Ecto.Migration

  def change do
    create table(:addresses) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :recipient_name, :string, null: false
      add :phone, :string, null: false
      add :address, :string, null: false
      add :is_default, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create index(:addresses, [:user_id])
    create index(:addresses, [:user_id, :is_default])

    create unique_index(:addresses, [:user_id],
             where: "is_default = true",
             name: :addresses_one_default_per_user_index
           )
  end
end
