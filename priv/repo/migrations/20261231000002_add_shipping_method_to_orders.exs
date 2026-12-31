defmodule MyStore.Repo.Migrations.AddShippingMethodToOrders do
  use Ecto.Migration

  def change do
    alter table(:orders) do
      add :shipping_method, :string, null: false, default: "standard"
    end
  end
end
