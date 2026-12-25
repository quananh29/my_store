defmodule MyStore.Orders.OrderItem do
  use Ecto.Schema
  import Ecto.Changeset

  schema "order_items" do
    field :product_name, :string
    field :unit_price, :decimal
    field :quantity, :integer
    field :subtotal, :decimal

    belongs_to :order, MyStore.Orders.Order
    belongs_to :product, MyStore.Catalog.Product

    timestamps(type: :utc_datetime)
  end

  def changeset(order_item, attrs) do
    order_item
    |> cast(attrs, [:product_id, :product_name, :unit_price, :quantity, :subtotal])
    |> validate_required([:product_name, :unit_price, :quantity, :subtotal])
    |> validate_number(:quantity, greater_than: 0)
    |> validate_number(:unit_price, greater_than_or_equal_to: 0)
    |> validate_number(:subtotal, greater_than_or_equal_to: 0)
  end
end
