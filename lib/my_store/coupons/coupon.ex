defmodule MyStore.Coupons.Coupon do
  use Ecto.Schema
  import Ecto.Changeset

  @discount_types ~w(fixed percent)

  schema "coupons" do
    field :code, :string
    field :discount_type, :string, default: "fixed"
    field :value, :decimal, default: 0
    field :min_order_amount, :decimal, default: 0
    field :max_uses, :integer
    field :used_count, :integer, default: 0
    field :expires_at, :date
    field :active, :boolean, default: true

    timestamps(type: :utc_datetime)
  end

  def discount_types, do: @discount_types

  def discount_type_options do
    [{"Giảm số tiền cố định", "fixed"}, {"Giảm theo phần trăm", "percent"}]
  end

  def discount_type_label("fixed"), do: "Số tiền cố định"
  def discount_type_label("percent"), do: "Phần trăm"
  def discount_type_label(other), do: other

  def normalize_code(code) when is_binary(code) do
    code |> String.trim() |> String.upcase()
  end

  def normalize_code(_code), do: ""

  def changeset(coupon, attrs \\ %{}) do
    coupon
    |> cast(attrs, [
      :code,
      :discount_type,
      :value,
      :min_order_amount,
      :max_uses,
      :expires_at,
      :active
    ])
    |> update_change(:code, &normalize_code/1)
    |> validate_required(
      [:code, :discount_type, :value, :min_order_amount],
      message: "không được để trống"
    )
    |> validate_length(:code, min: 3, message: "quá ngắn")
    |> validate_length(:code, max: 30, message: "quá dài")
    |> validate_format(:code, ~r/^[A-Z0-9_-]+$/,
      message: "chỉ gồm chữ, số, gạch ngang hoặc gạch dưới"
    )
    |> validate_inclusion(:discount_type, @discount_types, message: "không hợp lệ")
    |> validate_number(:value, greater_than: 0, message: "phải lớn hơn 0")
    |> validate_percent_value()
    |> validate_number(:min_order_amount,
      greater_than_or_equal_to: 0,
      message: "phải lớn hơn hoặc bằng 0"
    )
    |> validate_number(:max_uses, greater_than: 0, message: "phải lớn hơn 0")
    |> validate_max_uses_against_used_count()
    |> unique_constraint(:code, message: "đã tồn tại")
  end

  defp validate_percent_value(changeset) do
    if get_field(changeset, :discount_type) == "percent" do
      validate_number(changeset, :value,
        less_than_or_equal_to: 100,
        message: "phần trăm không được vượt quá 100"
      )
    else
      changeset
    end
  end

  defp validate_max_uses_against_used_count(changeset) do
    max_uses = get_field(changeset, :max_uses)
    used_count = get_field(changeset, :used_count) || 0

    if is_integer(max_uses) and max_uses < used_count do
      add_error(changeset, :max_uses, "không được nhỏ hơn số lượt đã sử dụng")
    else
      changeset
    end
  end
end
