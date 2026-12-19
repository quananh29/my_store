defmodule MyStore.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    create table(:users) do
      add :email, :string, null: false
      add :hashed_password, :string, null: false
      add :name, :string, null: false, default: ""
      add :phone, :string, null: false, default: ""

      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:email])
  end
end
