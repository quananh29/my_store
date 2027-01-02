defmodule MyStore.Repo.Migrations.CreateCoupons do
  use Ecto.Migration

  def change do
    create table(:coupons) do
      add :code, :string, null: false
      add :discount_type, :string, null: false, default: "fixed"
      add :value, :decimal, null: false, precision: 14, scale: 2
      add :min_order_amount, :decimal, null: false, default: 0, precision: 14, scale: 2
      add :max_uses, :integer
      add :used_count, :integer, null: false, default: 0
      add :expires_at, :date
      add :active, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:coupons, [:code])
    create index(:coupons, [:active])
    create index(:coupons, [:expires_at])

    create constraint(:coupons, :coupons_discount_type_valid,
             check: "discount_type IN ('fixed', 'percent')"
           )

    create constraint(:coupons, :coupons_value_positive, check: "value > 0")
    create constraint(:coupons, :coupons_min_order_non_negative, check: "min_order_amount >= 0")

    create constraint(:coupons, :coupons_max_uses_positive,
             check: "max_uses IS NULL OR max_uses > 0"
           )

    create constraint(:coupons, :coupons_used_count_non_negative, check: "used_count >= 0")
  end
end
