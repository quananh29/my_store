defmodule MyStore.Repo.Migrations.AddCouponToOrders do
  use Ecto.Migration

  def change do
    alter table(:orders) do
      add :coupon_code, :string
      add :discount_amount, :decimal, null: false, default: 0, precision: 14, scale: 2
    end

    create index(:orders, [:coupon_code])
  end
end
