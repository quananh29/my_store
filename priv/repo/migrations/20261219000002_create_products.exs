defmodule MyStore.Repo.Migrations.CreateProducts do
  use Ecto.Migration

  def change do
    create table(:products) do
      add :product_name, :string, null: false
      add :category, :integer, null: false, default: 1
      add :price, :decimal, null: false, default: 0, precision: 14, scale: 2
      add :old_price, :decimal, null: false, default: 0, precision: 14, scale: 2
      add :stock_status, :integer, null: false, default: 0
      add :new_status, :integer, null: false, default: 0
      add :screen_size, :string
      add :refresh_rate, :string
      add :ram, :integer, null: false, default: 2
      add :storage, :integer
      add :installment, :boolean, null: false, default: true
      add :brand, :integer, null: false, default: 1

      timestamps(type: :utc_datetime)
    end

    create unique_index(:products, [:product_name])
  end
end
