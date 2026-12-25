defmodule MyStore.Repo.Migrations.CreateOrders do
  use Ecto.Migration

  def change do
    create table(:orders) do
      add :order_code, :string, null: false
      add :status, :string, null: false, default: "pending"
      add :customer_name, :string, null: false
      add :customer_email, :string, null: false
      add :customer_phone, :string, null: false
      add :shipping_address, :string, null: false
      add :note, :text
      add :payment_method, :string, null: false, default: "cod"
      add :subtotal, :decimal, null: false, default: 0, precision: 14, scale: 2
      add :shipping_fee, :decimal, null: false, default: 0, precision: 14, scale: 2
      add :total, :decimal, null: false, default: 0, precision: 14, scale: 2
      add :user_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:orders, [:order_code])
    create index(:orders, [:status])
    create index(:orders, [:user_id])
    create index(:orders, [:inserted_at])

    create table(:order_items) do
      add :order_id, references(:orders, on_delete: :delete_all), null: false
      add :product_id, references(:products, on_delete: :nilify_all)
      add :product_name, :string, null: false
      add :unit_price, :decimal, null: false, precision: 14, scale: 2
      add :quantity, :integer, null: false
      add :subtotal, :decimal, null: false, precision: 14, scale: 2

      timestamps(type: :utc_datetime)
    end

    create index(:order_items, [:order_id])
    create index(:order_items, [:product_id])
  end
end
