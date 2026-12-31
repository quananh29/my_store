defmodule MyStoreWeb.OrderControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Orders

  @order_attrs %{
    "customer_name" => "Nguyễn Văn A",
    "customer_email" => "customer@example.com",
    "customer_phone" => "0901234567",
    "shipping_address" => "123 Đường Lê Lợi, Quận 1, TP.HCM",
    "note" => "Giao giờ hành chính",
    "payment_method" => "cod"
  }

  defp place_order(attrs \\ %{}) do
    product =
      product_fixture(%{
        product_name: "Confirmed Phone",
        price: "1000000",
        old_price: "1200000",
        stock_quantity: 5
      })

    {:ok, order} =
      Orders.place_order(%{to_string(product.id) => 2}, Map.merge(@order_attrs, attrs))

    {order, product}
  end

  describe "GET /orders/:order_code for guest orders" do
    test "shows confirmation for a recent order code in the session", %{conn: conn} do
      {order, _product} = place_order()

      conn =
        conn
        |> init_test_session(%{order_codes: [order.order_code]})
        |> get(~p"/orders/#{order.order_code}")

      response = html_response(conn, 200)

      assert response =~ "Đặt hàng thành công!"
      assert response =~ order.order_code
      assert response =~ "Chờ xác nhận"
      assert response =~ "Confirmed Phone"
      assert response =~ "Nguyễn Văn A"
      assert response =~ "customer@example.com"
      assert response =~ "0901234567"
      assert response =~ "123 Đường Lê Lợi, Quận 1, TP.HCM"
      assert response =~ "Giao giờ hành chính"
      assert response =~ "Thanh toán khi nhận hàng (COD)"
      assert response =~ "2.000.000₫"
      assert response =~ "30.000₫"
      assert response =~ "2.030.000₫"
      assert response =~ "Giao hàng tiêu chuẩn"
      assert response =~ "Giỏ hàng của bạn đã được xoá"
      assert response =~ ~p"/catalog"
      assert response =~ ~p"/cart"
    end

    test "accepts a lowercase order code in the URL", %{conn: conn} do
      {order, _product} = place_order()

      conn =
        conn
        |> init_test_session(%{order_codes: [order.order_code]})
        |> get(~p"/orders/#{String.downcase(order.order_code)}")

      response = html_response(conn, 200)
      assert response =~ "Đặt hàng thành công!"
      assert response =~ order.order_code
    end

    test "returns a friendly 404 when the order code is not in the session", %{conn: conn} do
      {order, _product} = place_order()

      conn = get(conn, ~p"/orders/#{order.order_code}")
      response = html_response(conn, 404)

      assert response =~ "Không tìm thấy đơn hàng"
      assert response =~ "không có quyền xem đơn hàng này"
      refute response =~ order.order_code
      refute response =~ "Nguyễn Văn A"
    end

    test "returns a friendly 404 for an unknown order code", %{conn: conn} do
      conn = get(conn, ~p"/orders/MS000000-FFFFFF")
      response = html_response(conn, 404)

      assert response =~ "Không tìm thấy đơn hàng"
      assert response =~ ~p"/catalog"
      assert response =~ ~p"/"
    end
  end

  describe "GET /orders/:order_code for authenticated orders" do
    test "shows confirmation for the customer who owns the order", %{conn: conn} do
      user = user_fixture()
      product = product_fixture(%{product_name: "Member Phone", stock_quantity: 5})

      {:ok, order} =
        Orders.place_order(%{to_string(product.id) => 1}, @order_attrs, user_id: user.id)

      conn =
        conn
        |> init_test_session(%{user_id: user.id})
        |> get(~p"/orders/#{order.order_code}")

      response = html_response(conn, 200)
      assert response =~ "Đặt hàng thành công!"
      assert response =~ order.order_code
      assert response =~ "Member Phone"
    end

    test "hides the order from a different logged-in customer", %{conn: conn} do
      owner = user_fixture()
      other_user = user_fixture()
      product = product_fixture(%{stock_quantity: 5})

      {:ok, order} =
        Orders.place_order(%{to_string(product.id) => 1}, @order_attrs, user_id: owner.id)

      conn =
        conn
        |> init_test_session(%{user_id: other_user.id})
        |> get(~p"/orders/#{order.order_code}")

      response = html_response(conn, 404)
      assert response =~ "Không tìm thấy đơn hàng"
      refute response =~ order.order_code
    end

    test "returns friendly 404 for a guest order when not tracked in session", %{conn: conn} do
      {order, _product} = place_order()
      user = user_fixture()

      conn =
        conn
        |> init_test_session(%{user_id: user.id})
        |> get(~p"/orders/#{order.order_code}")

      assert html_response(conn, 404) =~ "Không tìm thấy đơn hàng"
    end
  end
end
