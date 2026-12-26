defmodule MyStoreWeb.CheckoutController do
  use MyStoreWeb, :controller

  alias MyStore.Cart
  alias MyStore.Orders
  alias MyStore.Orders.Order
  alias MyStoreWeb.{CartSession, OrderSession}

  def new(conn, _params) do
    cart = Cart.details(conn.assigns.cart)

    cond do
      cart.items == [] ->
        conn
        |> put_flash(:error, "Giỏ hàng đang trống.")
        |> redirect(to: ~p"/cart")

      cart.unavailable_count > 0 ->
        conn
        |> put_flash(:error, "Giỏ hàng có sản phẩm không khả dụng. Vui lòng kiểm tra lại.")
        |> redirect(to: ~p"/cart")

      true ->
        user = conn.assigns[:current_user]
        changeset = Orders.change_order(%Order{}, prefill_attrs(user), user_id: user && user.id)

        render(conn, :new,
          page_title: "Thanh toán",
          form: to_form(changeset, as: "order"),
          cart: cart,
          current_user: user
        )
    end
  end

  def create(conn, %{"order" => order_params}) do
    cart = Cart.normalize_cart(conn.assigns.cart)
    user = conn.assigns[:current_user]

    case Orders.place_order(cart, order_params, user_id: user && user.id) do
      {:ok, order} ->
        conn
        |> CartSession.put_cart(%{})
        |> OrderSession.remember_order(order)
        |> put_flash(:info, "Đặt hàng thành công! Mã đơn hàng: #{order.order_code}")
        |> redirect(to: ~p"/orders/#{order.order_code}")

      {:error, :empty_cart} ->
        conn
        |> put_flash(:error, "Giỏ hàng đang trống.")
        |> redirect(to: ~p"/cart")

      {:error, {:invalid_order, %Ecto.Changeset{} = changeset}} ->
        conn
        |> put_flash(:error, "Không thể đặt hàng. Vui lòng kiểm tra lại thông tin.")
        |> render(:new,
          page_title: "Thanh toán",
          form: to_form(changeset, as: "order"),
          cart: Cart.details(cart),
          current_user: user
        )

      {:error, {:invalid_cart, reason}} ->
        conn
        |> put_flash(:error, invalid_cart_message(reason))
        |> redirect(to: ~p"/cart")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Không thể đặt hàng. Vui lòng thử lại.")
        |> redirect(to: ~p"/checkout")
    end
  end

  def create(conn, _params) do
    conn
    |> put_flash(:error, "Dữ liệu đặt hàng không hợp lệ.")
    |> redirect(to: ~p"/checkout")
  end

  defp prefill_attrs(nil), do: %{}

  defp prefill_attrs(user) do
    %{
      "customer_name" => user.name,
      "customer_email" => user.email,
      "customer_phone" => user.phone
    }
  end

  defp invalid_cart_message(:product_not_found) do
    "Một sản phẩm trong giỏ hàng không còn tồn tại. Vui lòng kiểm tra lại."
  end

  defp invalid_cart_message({:unavailable_product, name}) do
    "Sản phẩm “#{name}” hiện không còn hàng."
  end

  defp invalid_cart_message({:insufficient_stock, name, available}) do
    "Sản phẩm “#{name}” không đủ tồn kho (còn #{available})."
  end

  defp invalid_cart_message(_reason) do
    "Giỏ hàng không hợp lệ. Vui lòng kiểm tra lại."
  end
end
