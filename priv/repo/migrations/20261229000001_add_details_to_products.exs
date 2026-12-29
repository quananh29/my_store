defmodule MyStore.Repo.Migrations.AddDetailsToProducts do
  use Ecto.Migration

  def up do
    alter table(:products) do
      add :description, :text
      add :sku, :string
      add :warranty_months, :integer, null: false, default: 12
    end

    execute "UPDATE products SET sku = 'SKU-' || id WHERE sku IS NULL"
    execute "ALTER TABLE products ALTER COLUMN sku SET NOT NULL"

    create unique_index(:products, [:sku])
  end

  def down do
    drop_if_exists unique_index(:products, [:sku])

    alter table(:products) do
      remove :warranty_months
      remove :sku
      remove :description
    end
  end
end
