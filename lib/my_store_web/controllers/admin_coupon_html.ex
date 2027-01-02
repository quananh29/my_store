defmodule MyStoreWeb.AdminCouponHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Coupons
  alias MyStore.Coupons.Coupon

  embed_templates "admin_coupon_html/*"

  def discount_value_label(%Coupon{discount_type: "percent", value: value}) do
    "#{format_decimal(value)}%"
  end

  def discount_value_label(%Coupon{value: value}), do: price(value)

  def coupon_status_label(%Coupon{} = coupon) do
    cond do
      not coupon.active -> "Ngừng hoạt động"
      Coupons.expired?(coupon, Date.utc_today()) -> "Hết hạn"
      Coupons.exhausted?(coupon) -> "Hết lượt"
      true -> "Đang hoạt động"
    end
  end

  def coupon_status_class(%Coupon{} = coupon) do
    cond do
      not coupon.active -> "badge-neutral"
      Coupons.expired?(coupon, Date.utc_today()) -> "badge-red"
      Coupons.exhausted?(coupon) -> "badge-amber"
      true -> "badge-green"
    end
  end

  def format_date(nil), do: "Không giới hạn"
  def format_date(%Date{} = date), do: Calendar.strftime(date, "%d/%m/%Y")

  def max_uses_label(nil), do: "∞"
  def max_uses_label(value), do: to_string(value)

  defp format_decimal(%Decimal{} = value) do
    value
    |> Decimal.normalize()
    |> Decimal.to_string(:normal)
  end
end
