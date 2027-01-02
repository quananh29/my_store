defmodule MyStoreWeb.CouponSession do
  @moduledoc """
  Stores the applied coupon code in the browser session and resolves it
  against the current cart subtotal.
  """

  import Plug.Conn

  alias MyStore.Coupons
  alias MyStore.Coupons.Coupon

  def coupon_code(conn) do
    case get_session(conn, :coupon_code) do
      code when is_binary(code) ->
        normalized = Coupon.normalize_code(code)
        if normalized == "", do: nil, else: normalized

      _other ->
        nil
    end
  end

  def put_coupon(conn, code) do
    put_session(conn, :coupon_code, Coupon.normalize_code(code))
  end

  def clear_coupon(conn), do: delete_session(conn, :coupon_code)

  @doc """
  Resolves the session coupon for a subtotal.

  Returns a map with `:code`, `:coupon`, `:discount`, `:total` and `:error`.
  Invalid coupons keep `:code` and set `:error` to a user-facing message while
  leaving the discount at zero.
  """
  def resolve(conn, subtotal) do
    code = coupon_code(conn)

    if is_nil(code) do
      %{
        code: nil,
        coupon: nil,
        discount: Decimal.new(0),
        total: subtotal,
        error: nil
      }
    else
      case Coupons.validate(code, subtotal) do
        {:ok, %{coupon: coupon, code: coupon_code, discount: discount}} ->
          %{
            code: coupon_code,
            coupon: coupon,
            discount: discount,
            total: Decimal.sub(subtotal, discount),
            error: nil
          }

        {:error, reason} ->
          %{
            code: code,
            coupon: nil,
            discount: Decimal.new(0),
            total: subtotal,
            error: Coupons.error_message(reason)
          }
      end
    end
  end
end
