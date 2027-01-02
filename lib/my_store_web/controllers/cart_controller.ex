defmodule MyStoreWeb.CartController do
  use MyStoreWeb, :controller

  alias MyStore.Cart
  alias MyStore.Catalog
  alias MyStore.Coupons
  alias MyStoreWeb.{CartSession, CouponSession}

  def show(conn, _params) do
    details = Cart.details(conn.assigns.cart)
    coupon = CouponSession.resolve(conn, details.subtotal)

    render(conn, :show, page_title: "Giỏ hàng", cart: details, coupon: coupon)
  end

  def add(conn, %{"product_id" => product_id} = params) do
    product = Catalog.get_product_by_id!(product_id)
    quantity = Map.get(params, "quantity", 1)
    return_to = safe_return_to(params["return_to"], ~p"/cart")

    case Cart.add_item(conn.assigns.cart, product, quantity) do
      {:ok, cart} ->
        conn
        |> CartSession.put_cart(cart)
        |> put_flash(:info, "Đã thêm “#{product.product_name}” vào giỏ hàng.")
        |> redirect(to: return_to)

      {:error, reason} ->
        conn
        |> put_flash(:error, error_message(reason))
        |> redirect(to: return_to)
    end
  end

  def add(conn, _params) do
    conn
    |> put_flash(:error, "Sản phẩm không hợp lệ.")
    |> redirect(to: ~p"/cart")
  end

  def update(conn, %{"product_id" => product_id, "quantity" => quantity}) do
    case Cart.update_item(conn.assigns.cart, product_id, quantity) do
      {:ok, cart} ->
        conn
        |> CartSession.put_cart(cart)
        |> put_flash(:info, "Đã cập nhật số lượng sản phẩm.")
        |> redirect(to: ~p"/cart")

      {:error, reason} ->
        conn
        |> put_flash(:error, error_message(reason))
        |> redirect(to: ~p"/cart")
    end
  end

  def update(conn, _params) do
    conn
    |> put_flash(:error, error_message(:invalid_quantity))
    |> redirect(to: ~p"/cart")
  end

  def remove(conn, %{"product_id" => product_id}) do
    cart = Cart.remove_item(conn.assigns.cart, product_id)

    conn
    |> CartSession.put_cart(cart)
    |> put_flash(:info, "Đã xoá sản phẩm khỏi giỏ hàng.")
    |> redirect(to: ~p"/cart")
  end

  def clear(conn, _params) do
    conn
    |> CartSession.put_cart(%{})
    |> put_flash(:info, "Đã xoá toàn bộ giỏ hàng.")
    |> redirect(to: ~p"/cart")
  end

  def apply_coupon(conn, %{"code" => code} = params) do
    return_to = safe_return_to(params["return_to"], ~p"/cart")
    details = Cart.details(conn.assigns.cart)

    if details.items == [] do
      conn
      |> put_flash(:error, "Giỏ hàng đang trống.")
      |> redirect(to: return_to)
    else
      case Coupons.validate(code, details.subtotal) do
        {:ok, %{coupon: coupon}} ->
          conn
          |> CouponSession.put_coupon(coupon.code)
          |> put_flash(:info, "Đã áp dụng mã giảm giá #{coupon.code}.")
          |> redirect(to: return_to)

        {:error, reason} ->
          conn
          |> put_flash(:error, Coupons.error_message(reason))
          |> redirect(to: return_to)
      end
    end
  end

  def apply_coupon(conn, _params) do
    conn
    |> put_flash(:error, Coupons.error_message(:blank))
    |> redirect(to: ~p"/cart")
  end

  def remove_coupon(conn, params) do
    return_to = safe_return_to(params["return_to"], ~p"/cart")

    conn
    |> CouponSession.clear_coupon()
    |> put_flash(:info, "Đã bỏ mã giảm giá.")
    |> redirect(to: return_to)
  end

  defp safe_return_to("/" <> _ = path, default) do
    if String.starts_with?(path, "//") or String.contains?(path, "\\") do
      default
    else
      path
    end
  end

  defp safe_return_to(_path, default), do: default

  defp error_message(:out_of_stock), do: "Sản phẩm đã hết hàng."
  defp error_message(:insufficient_stock), do: "Số lượng vượt quá tồn kho hiện có."
  defp error_message(:max_quantity_exceeded), do: "Số lượng tối đa cho mỗi sản phẩm là 99."
  defp error_message(:invalid_quantity), do: "Số lượng không hợp lệ."
  defp error_message(:not_found), do: "Sản phẩm không có trong giỏ hàng."
  defp error_message(_reason), do: "Không thể cập nhật giỏ hàng."
end
