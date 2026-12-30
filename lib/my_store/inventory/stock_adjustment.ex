defmodule MyStore.Inventory.StockAdjustment do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key false
  embedded_schema do
    field :reason, :string, default: "import"
    field :quantity, :integer
    field :note, :string
  end

  def reasons, do: MyStore.Inventory.StockMovement.adjustment_reasons()

  def changeset(attrs \\ %{}) do
    %__MODULE__{}
    |> cast(attrs, [:reason, :quantity, :note])
    |> validate_required([:reason, :quantity], message: "không được để trống")
    |> validate_inclusion(:reason, reasons(), message: "không hợp lệ")
    |> validate_number(:quantity,
      greater_than_or_equal_to: 0,
      message: "phải lớn hơn hoặc bằng 0"
    )
    |> validate_positive_for_movement()
    |> validate_length(:note, max: 500, message: "quá dài")
  end

  defp validate_positive_for_movement(changeset) do
    reason = get_field(changeset, :reason)
    quantity = get_field(changeset, :quantity)

    if reason in ["import", "export"] and is_integer(quantity) and quantity <= 0 do
      add_error(changeset, :quantity, "phải lớn hơn 0")
    else
      changeset
    end
  end
end
