defmodule MyStore.Repo.Migrations.AddRoleToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :role, :string, null: false, default: "customer"
    end

    create constraint(:users, :users_role_valid, check: "role IN ('admin', 'customer')")
  end
end
