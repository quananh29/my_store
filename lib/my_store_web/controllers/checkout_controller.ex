defmodule MyStoreWeb.CheckoutController do
  use MyStoreWeb, :controller

  alias MyStore.Addresses
  alias MyStore.Cart
  alias MyStore.Coupons
  alias MyStore.Orders
  alias MyStore.Orders.{Delivery, Order}
  alias MyStoreWeb.{CartSession, CouponSession, OrderSession}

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
        addresses = user_addresses(user)
        default_address = default_address(addresses)
        coupon = CouponSession.resolve(conn, cart.subtotal)

        changeset =
          Orders.change_order(%Order{}, prefill_attrs(user, addresses), user_id: user && user.id)

        render(conn, :new,
          page_title: "Thanh toán",
          form: to_form(changeset, as: "order"),
          cart: cart,
          current_user: user,
          addresses: addresses,
          saved_address_id: (default_address && to_string(default_address.id)) || "",
          delivery_methods: Delivery.methods(),
          selected_shipping_method: default_method_id(changeset),
          shipping_fee: Delivery.fee(default_method_id(changeset)),
          coupon: coupon,
          discount_amount: coupon.discount,
          order_total: total_with_fee(cart, default_method_id(changeset), coupon.discount)
        )
    end
  end

  def create(conn, %{"order" => order_params} = params) do
    cart = Cart.normalize_cart(conn.assigns.cart)
    user = conn.assigns[:current_user]
    saved_address_id = params["saved_address_id"]
    coupon_code = CouponSession.coupon_code(conn)

    with {:ok, attrs} <- apply_saved_address(order_params, saved_address_id, user) do
      case Orders.place_order(cart, attrs,
             user_id: user && user.id,
             coupon_code: coupon_code
           ) do
        {:ok, order} ->
          conn
          |> CartSession.put_cart(%{})
          |> CouponSession.clear_coupon()
          |> OrderSession.remember_order(order)
          |> put_flash(:info, "Đặt hàng thành công! Mã đơn hàng: #{order.order_code}")
          |> redirect(to: ~p"/orders/#{order.order_code}")

        {:error, :empty_cart} ->
          conn
          |> put_flash(:error, "Giỏ hàng đang trống.")
          |> redirect(to: ~p"/cart")

        {:error, {:invalid_order, %Ecto.Changeset{} = changeset}} ->
          render_checkout_error(conn, cart, user, changeset, saved_address_id)

        {:error, {:invalid_cart, reason}} ->
          conn
          |> put_flash(:error, invalid_cart_message(reason))
          |> redirect(to: ~p"/cart")

        {:error, {:invalid_coupon, reason}} ->
          conn
          |> put_flash(:error, "Không thể áp dụng mã giảm giá: #{Coupons.error_message(reason)}")
          |> redirect(to: ~p"/checkout")

        {:error, _reason} ->
          conn
          |> put_flash(:error, "Không thể đặt hàng. Vui lòng thử lại.")
          |> redirect(to: ~p"/checkout")
      end
    else
      {:error, :invalid_address} ->
        conn
        |> put_flash(:error, "Địa chỉ đã chọn không hợp lệ. Vui lòng kiểm tra lại.")
        |> redirect(to: ~p"/checkout")
    end
  end

  def create(conn, _params) do
    conn
    |> put_flash(:error, "Dữ liệu đặt hàng không hợp lệ.")
    |> redirect(to: ~p"/checkout")
  end

  defp render_checkout_error(conn, cart, user, changeset, saved_address_id) do
    addresses = user_addresses(user)
    selected_method = default_method_id(changeset)
    details = Cart.details(cart)
    coupon = CouponSession.resolve(conn, details.subtotal)

    conn
    |> put_flash(:error, "Không thể đặt hàng. Vui lòng kiểm tra lại thông tin.")
    |> render(:new,
      page_title: "Thanh toán",
      form: to_form(changeset, as: "order"),
      cart: details,
      current_user: user,
      addresses: addresses,
      saved_address_id: saved_address_id || "",
      delivery_methods: Delivery.methods(),
      selected_shipping_method: selected_method,
      shipping_fee: Delivery.fee(selected_method),
      coupon: coupon,
      discount_amount: coupon.discount,
      order_total: total_with_fee(details, selected_method, coupon.discount)
    )
  end

  defp apply_saved_address(order_params, saved_address_id, user)
       when saved_address_id in [nil, ""] do
    _ = user
    {:ok, order_params}
  end

  defp apply_saved_address(order_params, saved_address_id, %{id: user_id}) do
    case Addresses.get_user_address(user_id, saved_address_id) do
      nil ->
        {:error, :invalid_address}

      address ->
        attrs =
          Map.merge(order_params, %{
            "customer_name" => address.recipient_name,
            "customer_phone" => address.phone,
            "shipping_address" => address.address
          })

        {:ok, attrs}
    end
  end

  defp apply_saved_address(_order_params, _saved_address_id, _user),
    do: {:error, :invalid_address}

  defp prefill_attrs(nil, _addresses), do: %{}

  defp prefill_attrs(user, addresses) do
    base = %{
      "customer_name" => user.name,
      "customer_email" => user.email,
      "customer_phone" => user.phone
    }

    case default_address(addresses) do
      nil ->
        base

      address ->
        Map.merge(base, %{
          "customer_name" => address.recipient_name,
          "customer_phone" => address.phone,
          "shipping_address" => address.address
        })
    end
  end

  defp user_addresses(nil), do: []
  defp user_addresses(user), do: Addresses.list_addresses(user.id)

  defp default_address(addresses) do
    Enum.find(addresses, & &1.is_default) || List.first(addresses)
  end

  defp default_method_id(changeset) do
    Ecto.Changeset.get_field(changeset, :shipping_method) || Delivery.default_id()
  end

  defp total_with_fee(cart, method_id, discount) do
    cart.subtotal
    |> Decimal.sub(discount)
    |> Decimal.add(Delivery.fee(method_id))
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
