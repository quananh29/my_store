defmodule MyStoreWeb.AdminAuthorizationTest do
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

  defp place_order(product) do
    {:ok, order} = Orders.place_order(%{to_string(product.id) => 1}, @order_attrs)
    order
  end

  describe "guest access to admin area" do
    test "redirects unauthenticated users to log in", %{conn: _conn} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product)

      for path <- [~p"/admin/products", ~p"/admin/orders", ~p"/admin/orders/#{order.id}"] do
        conn = get(build_conn(), path)
        assert redirected_to(conn) == ~p"/users/log-in"
      end
    end
  end

  describe "customer access to admin area" do
    setup :register_and_log_in_user

    test "redirects customer away from admin product pages with an error", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product)

      list_conn = get(conn, ~p"/admin/products")
      assert redirected_to(list_conn) == ~p"/"
      assert Phoenix.Flash.get(list_conn.assigns.flash, :error) =~ "không có quyền"

      new_conn = get(conn, ~p"/admin/products/new")
      assert redirected_to(new_conn) == ~p"/"

      create_conn =
        post(conn, ~p"/admin/products", %{
          "product" => %{
            "product_name" => "Unauthorized Product",
            "category" => "1",
            "brand" => "1",
            "price" => "1000000",
            "old_price" => "1000000",
            "stock_status" => "0",
            "stock_quantity" => "5",
            "ram" => "8"
          }
        })

      assert redirected_to(create_conn) == ~p"/"

      refute Enum.any?(
               MyStore.Catalog.list_products(),
               &(&1.product_name == "Unauthorized Product")
             )

      orders_conn = get(conn, ~p"/admin/orders")
      assert redirected_to(orders_conn) == ~p"/"
      assert Phoenix.Flash.get(orders_conn.assigns.flash, :error) =~ "không có quyền"

      show_conn = get(conn, ~p"/admin/orders/#{order.id}")
      assert redirected_to(show_conn) == ~p"/"

      update_conn =
        put(conn, ~p"/admin/orders/#{order.id}", %{"order" => %{"status" => "confirmed"}})

      assert redirected_to(update_conn) == ~p"/"
      assert Orders.get_order!(order.id).status == "pending"
    end

    test "still allows account settings and order history pages", %{conn: conn} do
      assert conn |> get(~p"/users/settings") |> html_response(200) =~ "Cài đặt tài khoản"
      assert conn |> get(~p"/account/orders") |> html_response(200) =~ "Đơn hàng của tôi"
    end
  end

  describe "admin access to admin area" do
    setup :register_and_log_in_admin

    test "allows admins to access product and order management pages", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product)

      assert conn |> get(~p"/admin/products") |> html_response(200) =~ "Quản lý sản phẩm"
      assert conn |> get(~p"/admin/orders") |> html_response(200) =~ "Quản lý đơn hàng"

      assert conn |> get(~p"/admin/orders/#{order.id}") |> html_response(200) =~
               order.order_code
    end
  end
end
