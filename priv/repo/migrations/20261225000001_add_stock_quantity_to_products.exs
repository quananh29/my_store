defmodule MyStore.Repo.Migrations.AddStockQuantityToProducts do
  use Ecto.Migration

  def change do
    alter table(:products) do
      add :stock_quantity, :integer, null: false, default: 0
    end
  end
end
