defmodule MyStore.Repo.Migrations.CreateStockMovements do
  use Ecto.Migration

  def change do
    create table(:stock_movements) do
      add :product_id, references(:products, on_delete: :delete_all), null: false
      add :order_id, references(:orders, on_delete: :nilify_all)
      add :quantity_change, :integer, null: false
      add :reason, :string, null: false
      add :note, :string

      timestamps(type: :utc_datetime)
    end

    create index(:stock_movements, [:product_id])
    create index(:stock_movements, [:order_id])
    create index(:stock_movements, [:inserted_at])
  end
end
