defmodule MyStoreWeb.CheckoutControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Accounts
  alias MyStore.Catalog
  alias MyStore.Orders
  alias MyStore.Orders.Order
  alias MyStore.Repo

  defp valid_order_params(overrides \\ %{}) do
    Map.merge(
      %{
        "customer_name" => "Nguyễn Văn A",
        "customer_email" => "customer@example.com",
        "customer_phone" => "0901234567",
        "shipping_address" => "123 Đường Lê Lợi, Quận 1, TP.HCM",
        "note" => "Giao giờ hành chính",
        "payment_method" => "cod"
      },
      overrides
    )
  end

  describe "GET /checkout" do
    test "redirects to cart when the cart is empty", %{conn: conn} do
      conn = get(conn, ~p"/checkout")

      assert redirected_to(conn) == ~p"/cart"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Giỏ hàng đang trống"
    end

    test "renders checkout form and order summary", %{conn: conn} do
      product = product_fixture(%{product_name: "Checkout Phone", price: "1000000"})
      cart = %{to_string(product.id) => 2}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> get(~p"/checkout")

      response = html_response(conn, 200)

      assert response =~ "Thanh toán"
      assert response =~ "Thông tin nhận hàng"
      assert response =~ "Checkout Phone"
      assert response =~ "2.000.000₫"
      assert response =~ "order[customer_name]"
      assert response =~ "order[shipping_address]"
      assert response =~ "Thanh toán khi nhận hàng (COD)"
      assert response =~ ~p"/checkout"
    end

    test "redirects to cart when an item is not available", %{conn: conn} do
      product = product_fixture(%{stock_status: 1})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> get(~p"/checkout")

      assert redirected_to(conn) == ~p"/cart"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không khả dụng"
    end

    test "shows saved addresses, default prefill and delivery options for logged-in users", %{
      conn: conn
    } do
      user = user_fixture()

      address =
        address_fixture(user, %{
          "recipient_name" => "Nguyễn Văn B",
          "phone" => "0912345678",
          "address" => "456 Đường Nguyễn Huệ, Quận 1, TP.HCM"
        })

      product = product_fixture(%{product_name: "Saved Address Phone", price: "1000000"})
      cart = %{to_string(product.id) => 2}

      conn =
        conn
        |> init_test_session(%{user_id: user.id, cart: cart})
        |> get(~p"/checkout")

      response = html_response(conn, 200)

      assert response =~ "Chọn địa chỉ đã lưu"
      assert response =~ ~s(name="saved_address_id")
      assert response =~ "Nguyễn Văn B"
      assert response =~ "456 Đường Nguyễn Huệ, Quận 1, TP.HCM"
      assert response =~ "(Mặc định)"
      assert response =~ ~r/<option[^>]*value="#{address.id}"[^>]*selected/
      assert response =~ "Phương thức giao hàng"
      assert response =~ ~s(name="order[shipping_method]")
      assert response =~ "Giao hàng tiêu chuẩn"
      assert response =~ "Giao hàng nhanh"
      assert response =~ "30.000₫"
      assert response =~ "2.030.000₫"
      assert response =~ ~s(data-checkout-form="true")
      assert response =~ address.address
    end

    test "prefills customer fields for authenticated users", %{conn: conn} do
      user = user_fixture()

      {:ok, user} =
        Accounts.update_user_settings(user, %{
          "name" => "Nguyễn Văn B",
          "phone" => "0912345678"
        })

      product = product_fixture()
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{user_id: user.id, cart: cart})
        |> get(~p"/checkout")

      response = html_response(conn, 200)
      assert response =~ "Nguyễn Văn B"
      assert response =~ user.email
      assert response =~ "0912345678"
    end
  end

  describe "POST /checkout" do
    test "places an order, clears the cart and decrements stock", %{conn: conn} do
      product =
        product_fixture(%{product_name: "Checkout Phone", price: "1000000", stock_quantity: 5})

      cart = %{to_string(product.id) => 2}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{"order" => valid_order_params()})

      order = Repo.one(Order)
      assert redirected_to(conn) == ~p"/orders/#{order.order_code}"
      assert get_session(conn, :cart) == %{}
      assert get_session(conn, :order_codes) == [order.order_code]
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đặt hàng thành công"

      assert order.order_code
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ order.order_code
      assert order.user_id == nil

      assert Decimal.equal?(order.shipping_fee, Decimal.new("30000"))
      assert Decimal.equal?(order.total, Decimal.new("2030000"))
      assert Catalog.get_product!(product.id).stock_quantity == 3

      fetched = Orders.get_order!(order.id)
      assert [item] = fetched.items
      assert item.product_name == "Checkout Phone"
      assert item.quantity == 2
      assert Decimal.equal?(item.subtotal, Decimal.new("2000000.00"))

      confirmation_conn = get(conn, ~p"/orders/#{order.order_code}")
      confirmation_response = html_response(confirmation_conn, 200)
      assert confirmation_response =~ "Đặt hàng thành công!"
      assert confirmation_response =~ order.order_code
      assert confirmation_response =~ "Checkout Phone"
      assert confirmation_response =~ "Nguyễn Văn A"

      cart_conn = get(confirmation_conn, ~p"/cart")
      assert html_response(cart_conn, 200) =~ "Giỏ hàng đang trống"
    end

    test "places an order using a selected saved address snapshot", %{conn: conn} do
      user = user_fixture()

      address =
        address_fixture(user, %{
          "recipient_name" => "Trần Thị B",
          "phone" => "0987654321",
          "address" => "789 Đường Hai Bà Trưng, Quận 3, TP.HCM"
        })

      product = product_fixture(%{price: "1000000", stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      params =
        valid_order_params(%{
          "customer_name" => "Tên Khác",
          "customer_phone" => "0900000000",
          "shipping_address" => "Địa chỉ khác"
        })

      conn =
        conn
        |> init_test_session(%{user_id: user.id, cart: cart})
        |> post(~p"/checkout", %{
          "order" => params,
          "saved_address_id" => to_string(address.id)
        })

      order = Repo.one(Order)
      assert redirected_to(conn) == ~p"/orders/#{order.order_code}"
      assert order.user_id == user.id
      assert order.customer_name == "Trần Thị B"
      assert order.customer_phone == "0987654321"
      assert order.shipping_address == "789 Đường Hai Bà Trưng, Quận 3, TP.HCM"
      assert order.shipping_method == "standard"
      assert Decimal.equal?(order.shipping_fee, Decimal.new("30000"))
      assert Decimal.equal?(order.total, Decimal.new("1030000"))
    end

    test "places an order with express delivery and stores the fee in the total", %{conn: conn} do
      product = product_fixture(%{price: "1000000", stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{
          "order" => valid_order_params(%{"shipping_method" => "express"})
        })

      order = Repo.one(Order)
      assert redirected_to(conn) == ~p"/orders/#{order.order_code}"
      assert order.shipping_method == "express"
      assert Decimal.equal?(order.shipping_fee, Decimal.new("60000"))
      assert Decimal.equal?(order.total, Decimal.new("1060000"))
    end

    test "rejects a saved address belonging to another customer", %{conn: conn} do
      owner = user_fixture()
      customer = user_fixture()
      foreign_address = address_fixture(owner, %{"recipient_name" => "Không Được Dùng"})
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{user_id: customer.id, cart: cart})
        |> post(~p"/checkout", %{
          "order" => valid_order_params(),
          "saved_address_id" => to_string(foreign_address.id)
        })

      assert redirected_to(conn) == ~p"/checkout"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Địa chỉ đã chọn không hợp lệ"
      assert Repo.aggregate(Order, :count) == 0
      assert get_session(conn, :cart) == cart
    end

    test "rejects saved addresses for guests", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{
          "order" => valid_order_params(),
          "saved_address_id" => "1"
        })

      assert redirected_to(conn) == ~p"/checkout"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Địa chỉ đã chọn không hợp lệ"
      assert Repo.aggregate(Order, :count) == 0
    end

    test "renders errors for unsupported delivery methods", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{
          "order" => valid_order_params(%{"shipping_method" => "drone"})
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể đặt hàng"
      assert response =~ "không được hỗ trợ"
      assert response =~ "Giao hàng tiêu chuẩn"
      assert Repo.aggregate(Order, :count) == 0
      assert get_session(conn, :cart) == cart
    end

    test "associates the order with the logged-in user", %{conn: conn} do
      user = user_fixture()
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{user_id: user.id, cart: cart})
        |> post(~p"/checkout", %{"order" => valid_order_params()})

      order = Repo.one(Order)
      assert redirected_to(conn) == ~p"/orders/#{order.order_code}"
      assert order.user_id == user.id
      assert get_session(conn, :cart) == %{}
    end

    test "renders errors for invalid customer information and keeps the cart", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      params =
        valid_order_params(%{
          "customer_name" => "",
          "customer_email" => "bad-email",
          "customer_phone" => "abc",
          "shipping_address" => "abc"
        })

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{"order" => params})

      response = html_response(conn, 200)
      assert response =~ "Không thể đặt hàng"
      assert response =~ "không được để trống"
      assert response =~ "không đúng định dạng"
      assert response =~ "không hợp lệ"

      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Không thể đặt hàng"
      assert Repo.aggregate(Order, :count) == 0
      assert get_session(conn, :cart) == cart
      assert Catalog.get_product!(product.id).stock_quantity == 5
    end

    test "rejects unsupported payment methods", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{"order" => valid_order_params(%{"payment_method" => "voucher"})})

      response = html_response(conn, 200)
      assert response =~ "không được hỗ trợ"
      assert Repo.aggregate(Order, :count) == 0
    end

    test "redirects to cart when the cart is empty", %{conn: conn} do
      conn = post(conn, ~p"/checkout", %{"order" => valid_order_params()})

      assert redirected_to(conn) == ~p"/cart"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Giỏ hàng đang trống"
      assert Repo.aggregate(Order, :count) == 0
    end

    test "redirects to cart when stock is insufficient", %{conn: conn} do
      product = product_fixture(%{product_name: "Low stock Phone", stock_quantity: 1})
      cart = %{to_string(product.id) => 2}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{"order" => valid_order_params()})

      assert redirected_to(conn) == ~p"/cart"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không đủ tồn kho"
      assert Repo.aggregate(Order, :count) == 0
      assert Catalog.get_product!(product.id).stock_quantity == 1
      assert get_session(conn, :cart) == cart
    end

    test "redirects to cart when a product becomes unavailable", %{conn: conn} do
      product = product_fixture(%{product_name: "Unavailable Phone", stock_status: 1})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{"order" => valid_order_params()})

      assert redirected_to(conn) == ~p"/cart"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không còn hàng"
      assert Repo.aggregate(Order, :count) == 0
      assert get_session(conn, :cart) == cart
    end

    test "redirects with an error when order params are missing", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/checkout", %{})

      assert redirected_to(conn) == ~p"/checkout"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Dữ liệu đặt hàng không hợp lệ"
      assert Repo.aggregate(Order, :count) == 0
    end
  end
end
