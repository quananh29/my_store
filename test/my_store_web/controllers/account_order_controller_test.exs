defmodule MyStoreWeb.AccountOrderControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Orders
  alias MyStore.Repo

  @order_attrs %{
    "customer_name" => "Nguyễn Văn A",
    "customer_email" => "customer@example.com",
    "customer_phone" => "0901234567",
    "shipping_address" => "123 Đường Lê Lợi, Quận 1, TP.HCM",
    "note" => "Giao giờ hành chính",
    "payment_method" => "cod"
  }

  defp authed_conn(user) do
    build_conn() |> init_test_session(%{user_id: user.id})
  end

  defp place_order(product, quantity, attrs, opts \\ []) do
    {:ok, order} = Orders.place_order(%{to_string(product.id) => quantity}, attrs, opts)
    order
  end

  describe "authentication" do
    test "redirects guests to log in", %{conn: _conn} do
      product = product_fixture(%{stock_quantity: 5})
      {:ok, order} = Orders.place_order(%{to_string(product.id) => 1}, @order_attrs)

      list_conn = get(build_conn(), ~p"/account/orders")
      assert redirected_to(list_conn) == ~p"/users/log-in"

      show_conn = get(build_conn(), ~p"/account/orders/#{order.order_code}")
      assert redirected_to(show_conn) == ~p"/users/log-in"
    end
  end

  describe "GET /account/orders" do
    test "lists only the current customer's orders", %{conn: _conn} do
      alice = user_fixture()
      bob = user_fixture()

      product =
        product_fixture(%{product_name: "History Phone", price: "1000000", stock_quantity: 10})

      alice_order_one =
        place_order(product, 1, %{@order_attrs | "customer_name" => "Alice One"},
          user_id: alice.id
        )

      alice_order_two =
        place_order(product, 2, %{@order_attrs | "customer_name" => "Alice Two"},
          user_id: alice.id
        )

      bob_order = place_order(product, 1, @order_attrs, user_id: bob.id)
      guest_order = place_order(product, 1, @order_attrs)
      {:ok, _} = Orders.update_order_status(alice_order_two, "confirmed")

      response = authed_conn(alice) |> get(~p"/account/orders") |> html_response(200)

      assert response =~ "Đơn hàng của tôi"
      assert response =~ alice_order_one.order_code
      assert response =~ alice_order_two.order_code
      assert response =~ "1.030.000₫"
      assert response =~ "2.030.000₫"
      assert response =~ "2 sản phẩm"
      assert response =~ "Chờ xác nhận"
      assert response =~ "Đã xác nhận"
      assert response =~ "History Phone"
      assert response =~ ~p"/account/orders/#{alice_order_one.order_code}"
      assert response =~ ~p"/account/orders/#{alice_order_two.order_code}"
      assert response =~ "Xem chi tiết"

      refute response =~ bob_order.order_code
      refute response =~ guest_order.order_code
    end

    test "shows an empty state when the customer has no orders", %{conn: _conn} do
      user = user_fixture()
      response = authed_conn(user) |> get(~p"/account/orders") |> html_response(200)

      assert response =~ "Bạn chưa có đơn hàng nào"
      assert response =~ ~p"/catalog"
    end

    test "shows orders after a logged-in checkout", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture(%{product_name: "Checkout History Phone", stock_quantity: 5})

      checkout_params = %{
        "order" => %{
          "customer_name" => "Nguyễn Văn A",
          "customer_email" => user.email,
          "customer_phone" => "0901234567",
          "shipping_address" => "123 Đường Lê Lợi, Quận 1, TP.HCM",
          "note" => "",
          "payment_method" => "cod"
        }
      }

      checkout_conn =
        build_conn()
        |> init_test_session(%{user_id: user.id, cart: %{to_string(product.id) => 1}})
        |> post(~p"/checkout", checkout_params)

      order = Repo.one(MyStore.Orders.Order)
      assert redirected_to(checkout_conn) == ~p"/orders/#{order.order_code}"

      list_response = authed_conn(user) |> get(~p"/account/orders") |> html_response(200)
      assert list_response =~ order.order_code
      assert list_response =~ "Checkout History Phone"

      show_response =
        authed_conn(user)
        |> get(~p"/account/orders/#{order.order_code}")
        |> html_response(200)

      assert show_response =~ order.order_code
      assert show_response =~ "Checkout History Phone"
    end
  end

  describe "GET /account/orders/:order_code" do
    test "shows full order details for the owning customer", %{conn: _conn} do
      user = user_fixture()

      product =
        product_fixture(%{product_name: "Member Phone", price: "1000000", stock_quantity: 5})

      order =
        place_order(product, 2, %{@order_attrs | "customer_name" => "Nguyễn Văn A"},
          user_id: user.id
        )

      response =
        authed_conn(user)
        |> get(~p"/account/orders/#{order.order_code}")
        |> html_response(200)

      assert response =~ order.order_code
      assert response =~ "Chờ xác nhận"
      assert response =~ "Nguyễn Văn A"
      assert response =~ "customer@example.com"
      assert response =~ "0901234567"
      assert response =~ "123 Đường Lê Lợi, Quận 1, TP.HCM"
      assert response =~ "Giao giờ hành chính"
      assert response =~ "Member Phone"
      assert response =~ "1.000.000₫"
      assert response =~ "2.000.000₫"
      assert response =~ "30.000₫"
      assert response =~ "2.030.000₫"
      assert response =~ "Giao hàng tiêu chuẩn"
      assert response =~ "Thanh toán khi nhận hàng (COD)"
      assert response =~ ~p"/account/orders"
      assert response =~ ~p"/catalog"
    end

    test "accepts lowercase order codes", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product, 1, @order_attrs, user_id: user.id)

      response =
        authed_conn(user)
        |> get(~p"/account/orders/#{String.downcase(order.order_code)}")
        |> html_response(200)

      assert response =~ order.order_code
    end

    test "returns a friendly 404 for another customer's order", %{conn: _conn} do
      alice = user_fixture()
      bob = user_fixture()
      product = product_fixture(%{stock_quantity: 5})
      bob_order = place_order(product, 1, @order_attrs, user_id: bob.id)

      response =
        authed_conn(alice)
        |> get(~p"/account/orders/#{bob_order.order_code}")
        |> html_response(404)

      assert response =~ "Không tìm thấy đơn hàng"
      assert response =~ "không thuộc tài khoản của bạn"
      refute response =~ bob_order.order_code
    end

    test "returns a friendly 404 for guest orders and unknown codes", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture(%{stock_quantity: 5})
      guest_order = place_order(product, 1, @order_attrs)

      guest_response =
        authed_conn(user)
        |> get(~p"/account/orders/#{guest_order.order_code}")
        |> html_response(404)

      assert guest_response =~ "Không tìm thấy đơn hàng"
      refute guest_response =~ guest_order.order_code

      unknown_response =
        authed_conn(user)
        |> get(~p"/account/orders/MS000000-FFFFFF")
        |> html_response(404)

      assert unknown_response =~ "Không tìm thấy đơn hàng"
      assert unknown_response =~ ~p"/account/orders"
    end
  end
end
