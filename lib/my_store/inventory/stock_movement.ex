defmodule MyStore.Inventory.StockMovement do
  use Ecto.Schema
  import Ecto.Changeset

  @reasons ~w(import export correction order_placed order_cancelled)
  @adjustment_reasons ~w(import export correction)

  schema "stock_movements" do
    field :quantity_change, :integer
    field :reason, :string
    field :note, :string

    belongs_to :product, MyStore.Catalog.Product
    belongs_to :order, MyStore.Orders.Order

    timestamps(type: :utc_datetime)
  end

  def reasons, do: @reasons
  def adjustment_reasons, do: @adjustment_reasons

  def reason_label("import"), do: "Nhập kho"
  def reason_label("export"), do: "Xuất kho"
  def reason_label("correction"), do: "Điều chỉnh kiểm kê"
  def reason_label("order_placed"), do: "Bán hàng"
  def reason_label("order_cancelled"), do: "Hoàn kho do huỷ đơn"
  def reason_label(reason), do: reason

  def changeset(movement, attrs) do
    movement
    |> cast(attrs, [:product_id, :order_id, :quantity_change, :reason, :note])
    |> validate_required([:product_id, :quantity_change, :reason], message: "không được để trống")
    |> validate_inclusion(:reason, @reasons, message: "không hợp lệ")
    |> validate_length(:note, max: 500, message: "quá dài")
  end
end
