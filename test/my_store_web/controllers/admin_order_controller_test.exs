defmodule MyStoreWeb.AdminOrderControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Catalog
  alias MyStore.Orders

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

  defp place_order(product, quantity \\ 1, attrs \\ @order_attrs, opts \\ []) do
    {:ok, order} = Orders.place_order(%{to_string(product.id) => quantity}, attrs, opts)
    order
  end

  defp update_order_status(order, status) do
    {:ok, updated} = Orders.update_order_status(order, status)
    updated
  end

  defp card_count(response) do
    Regex.scan(~r/class="order-code-link"/, response) |> length()
  end

  describe "authorization" do
    test "redirects unauthenticated users from the order list, detail and update", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product)

      list_conn = get(build_conn(), ~p"/admin/orders")
      assert redirected_to(list_conn) == ~p"/users/log-in"

      show_conn = get(build_conn(), ~p"/admin/orders/#{order.id}")
      assert redirected_to(show_conn) == ~p"/users/log-in"

      update_conn =
        put(build_conn(), ~p"/admin/orders/#{order.id}", %{"order" => %{"status" => "confirmed"}})

      assert redirected_to(update_conn) == ~p"/users/log-in"
      assert Orders.get_order!(order.id).status == "pending"
      assert conn
    end
  end

  describe "GET /admin/orders" do
    setup :register_and_log_in_admin

    test "lists all orders with customer, total, status and navigation links", %{
      user: user
    } do
      first =
        product_fixture(%{product_name: "Admin List Phone", price: "1000000", stock_quantity: 5})

      second =
        product_fixture(%{product_name: "Admin List Cable", price: "200000", stock_quantity: 5})

      order_a =
        place_order(first, 2, %{
          @order_attrs
          | "customer_name" => "Alice Nguyen",
            "customer_email" => "alice@example.com",
            "customer_phone" => "0901111111"
        })

      order_b =
        place_order(second, 1, %{
          @order_attrs
          | "customer_name" => "Bob Tran",
            "customer_email" => "bob@example.com",
            "customer_phone" => "0902222222"
        })

      update_order_status(order_b, "confirmed")

      response = authed_conn(user) |> get(~p"/admin/orders") |> html_response(200)

      assert response =~ "Quản lý đơn hàng"
      assert response =~ "Tổng đơn hàng"
      assert response =~ order_a.order_code
      assert response =~ order_b.order_code
      assert response =~ "Alice Nguyen"
      assert response =~ "Bob Tran"
      assert response =~ "alice@example.com"
      assert response =~ "0902222222"
      assert response =~ "2.030.000₫"
      assert response =~ "230.000₫"
      assert response =~ "Chờ xác nhận"
      assert response =~ "Đã xác nhận"
      assert response =~ ~p"/admin/orders/#{order_a.id}"
      assert response =~ ~p"/admin/orders/#{order_b.id}"
      assert response =~ ~p"/admin/products"
      assert response =~ "Sản phẩm"
      assert response =~ "Hiển thị 2 đơn hàng"
      assert response =~ "admin-tab"
    end

    test "searches by order code and customer", %{user: user} do
      product = product_fixture(%{stock_quantity: 10})

      alice =
        place_order(product, 1, %{
          @order_attrs
          | "customer_name" => "Alice Nguyen",
            "customer_email" => "alice@example.com",
            "customer_phone" => "0901111111"
        })

      bob =
        place_order(product, 1, %{
          @order_attrs
          | "customer_name" => "Bob Tran",
            "customer_email" => "bob@example.com",
            "customer_phone" => "0902222222"
        })

      code_fragment = alice.order_code |> String.slice(-6, 6) |> String.downcase()

      response =
        authed_conn(user)
        |> get(~p"/admin/orders?q=#{code_fragment}")
        |> html_response(200)

      assert response =~ alice.order_code
      refute response =~ bob.order_code
      assert response =~ code_fragment

      response =
        authed_conn(user)
        |> get(~p"/admin/orders?q=bob")
        |> html_response(200)

      assert response =~ bob.order_code
      refute response =~ alice.order_code
    end

    test "filters by status and shows empty state when nothing matches", %{user: user} do
      product = product_fixture(%{stock_quantity: 10})
      pending = place_order(product, 1, %{@order_attrs | "customer_name" => "Pending Customer"})

      confirmed =
        place_order(product, 1, %{@order_attrs | "customer_name" => "Confirmed Customer"})

      update_order_status(confirmed, "confirmed")

      response =
        authed_conn(user)
        |> get(~p"/admin/orders?status=confirmed")
        |> html_response(200)

      assert response =~ confirmed.order_code
      assert response =~ "Confirmed Customer"
      refute response =~ pending.order_code
      assert response =~ "status=confirmed"

      empty_response =
        authed_conn(user)
        |> get(~p"/admin/orders?q=does-not-exist")
        |> html_response(200)

      assert empty_response =~ "Không tìm thấy đơn hàng"
      assert empty_response =~ "Xem tất cả đơn hàng"
    end

    test "shows the empty state when there are no orders at all", %{user: user} do
      response = authed_conn(user) |> get(~p"/admin/orders") |> html_response(200)
      assert response =~ "Không tìm thấy đơn hàng"
      assert response =~ "Đơn hàng mới của khách sẽ xuất hiện tại đây"
    end

    test "paginates ten orders per page and preserves filters in pagination links", %{
      user: user
    } do
      product = product_fixture(%{stock_quantity: 40})

      order_codes =
        for index <- 1..12 do
          order =
            place_order(product, 1, %{
              @order_attrs
              | "customer_name" => "Paged Customer #{index}"
            })

          if index <= 11, do: update_order_status(order, "confirmed")
          order.order_code
        end

      pending_page =
        authed_conn(user)
        |> get(~p"/admin/orders?status=pending")
        |> html_response(200)

      assert card_count(pending_page) == 1
      assert pending_page =~ List.last(order_codes)

      confirmed_first =
        authed_conn(user)
        |> get(~p"/admin/orders?status=confirmed")
        |> html_response(200)

      assert card_count(confirmed_first) == 10
      assert confirmed_first =~ "status=confirmed"
      assert confirmed_first =~ "page=2"

      confirmed_second =
        authed_conn(user)
        |> get(~p"/admin/orders?status=confirmed&page=2")
        |> html_response(200)

      assert card_count(confirmed_second) == 1
    end
  end

  describe "GET /admin/orders/:id" do
    setup :register_and_log_in_admin

    test "shows order items, totals, customer/shipping info and status update form", %{
      user: user
    } do
      first =
        product_fixture(%{product_name: "Detail Phone", price: "1000000", stock_quantity: 5})

      second =
        product_fixture(%{product_name: "Detail Cable", price: "200000", stock_quantity: 5})

      {:ok, order} =
        Orders.place_order(
          %{to_string(first.id) => 2, to_string(second.id) => 1},
          @order_attrs
        )

      response = authed_conn(user) |> get(~p"/admin/orders/#{order.id}") |> html_response(200)

      assert response =~ order.order_code
      assert response =~ "Trạng thái hiện tại"
      assert response =~ "Chờ xác nhận"
      assert response =~ "Nguyễn Văn A"
      assert response =~ "customer@example.com"
      assert response =~ "0901234567"
      assert response =~ "123 Đường Lê Lợi, Quận 1, TP.HCM"
      assert response =~ "Giao giờ hành chính"
      assert response =~ "Khách vãng lai"
      assert response =~ "Detail Phone"
      assert response =~ "Detail Cable"
      assert response =~ "2.000.000₫"
      assert response =~ "200.000₫"
      assert response =~ "30.000₫"
      assert response =~ "2.230.000₫"
      assert response =~ "Giao hàng tiêu chuẩn"
      assert response =~ "Thanh toán khi nhận hàng (COD)"
      assert response =~ "Cập nhật trạng thái"
      assert response =~ ~s(value="confirmed")
      assert response =~ ~s(value="cancelled")
      assert response =~ ~p"/admin/orders"
      assert response =~ ~p"/admin/products"
    end

    test "shows account info for registered customers", %{user: user} do
      owner = user_fixture()
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product, 1, @order_attrs, user_id: owner.id)

      response = authed_conn(user) |> get(~p"/admin/orders/#{order.id}") |> html_response(200)
      assert response =~ "Tài khoản ##{owner.id}"
      assert response =~ "Khách hàng"
    end

    test "hides the status form for terminal orders", %{user: user} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product, 1)
      update_order_status(order, "confirmed")
      update_order_status(Orders.get_order!(order.id), "shipping")
      update_order_status(Orders.get_order!(order.id), "completed")

      response = authed_conn(user) |> get(~p"/admin/orders/#{order.id}") |> html_response(200)
      assert response =~ "Hoàn thành"
      assert response =~ "không thể thay đổi thêm"
      refute response =~ "Cập nhật trạng thái"
    end

    test "returns 404 for a missing order", %{user: user} do
      assert_error_sent 404, fn ->
        get(authed_conn(user), ~p"/admin/orders/999999")
      end
    end
  end

  describe "PUT /admin/orders/:id" do
    setup :register_and_log_in_admin

    test "updates status along the workflow", %{user: user} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product, 2)

      conn =
        put(authed_conn(user), ~p"/admin/orders/#{order.id}", %{
          "order" => %{"status" => "confirmed"}
        })

      assert redirected_to(conn) == ~p"/admin/orders/#{order.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã xác nhận"
      assert Orders.get_order!(order.id).status == "confirmed"
      assert Catalog.get_product!(product.id).stock_quantity == 3

      follow_up =
        put(authed_conn(user), ~p"/admin/orders/#{order.id}", %{
          "order" => %{"status" => "shipping"}
        })

      assert redirected_to(follow_up) == ~p"/admin/orders/#{order.id}"
      assert Phoenix.Flash.get(follow_up.assigns.flash, :info) =~ "Đang giao hàng"
      assert Orders.get_order!(order.id).status == "shipping"
    end

    test "cancelling an order restores stock", %{user: user} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product, 2)
      assert Catalog.get_product!(product.id).stock_quantity == 3

      conn =
        put(authed_conn(user), ~p"/admin/orders/#{order.id}", %{
          "order" => %{"status" => "cancelled"}
        })

      assert redirected_to(conn) == ~p"/admin/orders/#{order.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã huỷ"
      assert Orders.get_order!(order.id).status == "cancelled"
      assert Catalog.get_product!(product.id).stock_quantity == 5
    end

    test "rejects invalid transitions and leaves the order and stock unchanged", %{
      user: user
    } do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product, 2)

      conn =
        put(authed_conn(user), ~p"/admin/orders/#{order.id}", %{
          "order" => %{"status" => "completed"}
        })

      assert redirected_to(conn) == ~p"/admin/orders/#{order.id}"

      message = Phoenix.Flash.get(conn.assigns.flash, :error)
      assert message =~ "Không thể chuyển đơn hàng"
      assert message =~ "Chờ xác nhận"
      assert message =~ "Hoàn thành"
      assert Orders.get_order!(order.id).status == "pending"
      assert Catalog.get_product!(product.id).stock_quantity == 3
    end

    test "renders an error for an invalid status value", %{user: user} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product, 1)

      conn =
        put(authed_conn(user), ~p"/admin/orders/#{order.id}", %{
          "order" => %{"status" => "refunded"}
        })

      response = html_response(conn, 200)
      assert response =~ "Trạng thái đơn hàng không hợp lệ"
      assert response =~ order.order_code
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không hợp lệ"
      assert Orders.get_order!(order.id).status == "pending"
    end

    test "redirects with an error when the status param is missing", %{user: user} do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order(product, 1)

      conn = put(authed_conn(user), ~p"/admin/orders/#{order.id}", %{"order" => %{}})

      assert redirected_to(conn) == ~p"/admin/orders/#{order.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Vui lòng chọn trạng thái"
      assert Orders.get_order!(order.id).status == "pending"
    end

    test "returns 404 when updating a missing order", %{user: user} do
      assert_error_sent 404, fn ->
        put(authed_conn(user), ~p"/admin/orders/999999", %{
          "order" => %{"status" => "confirmed"}
        })
      end
    end
  end
end
