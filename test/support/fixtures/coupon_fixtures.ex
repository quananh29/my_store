defmodule MyStore.CouponFixtures do
  @moduledoc """
  Helpers for creating coupons in tests.
  """

  alias MyStore.Coupons

  def valid_coupon_attributes(attrs \\ %{}) do
    suffix = System.unique_integer([:positive])

    Map.merge(
      %{
        "code" => "SALE#{suffix}",
        "discount_type" => "fixed",
        "value" => "50000",
        "min_order_amount" => "0",
        "max_uses" => "10",
        "expires_at" => Date.to_iso8601(Date.add(Date.utc_today(), 30)),
        "active" => "true"
      },
      attrs
    )
  end

  def coupon_fixture(attrs \\ %{}) do
    {:ok, coupon} =
      Coupons.create_coupon(valid_coupon_attributes(attrs))

    coupon
  end
end
