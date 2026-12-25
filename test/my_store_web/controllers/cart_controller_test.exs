defmodule MyStoreWeb.CartControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Cart

  describe "GET /cart" do
    test "renders an empty cart", %{conn: conn} do
      conn = get(conn, ~p"/cart")
      response = html_response(conn, 200)

      assert response =~ "Giỏ hàng của bạn"
      assert response =~ "Giỏ hàng đang trống"
      assert response =~ ~p"/catalog"
    end

    test "renders cart items persisted from a previous request", %{conn: conn} do
      product =
        product_fixture(%{
          product_name: "iPhone Cart Test",
          price: "1000000",
          old_price: "1200000"
        })

      conn = post(conn, ~p"/cart/items", %{"product_id" => product.id, "quantity" => "2"})
      conn = get(conn, ~p"/cart")
      response = html_response(conn, 200)

      assert response =~ "iPhone Cart Test"
      assert response =~ "2.000.000₫"
      assert response =~ "Có <strong>2</strong> sản phẩm trong giỏ hàng"
      assert response =~ "Đã thêm"
    end

    test "shows unavailable warning when a cart item is out of stock", %{conn: conn} do
      product = product_fixture(%{product_name: "Out of stock item", stock_status: 1})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> get(~p"/cart")

      response = html_response(conn, 200)
      assert response =~ "không còn hàng"
      assert response =~ "Out of stock item"
    end
  end

  describe "POST /cart/items" do
    test "adds a product to the session cart and redirects to cart", %{conn: conn} do
      product = product_fixture(%{product_name: "Added Phone", price: "1000000"})

      conn = post(conn, ~p"/cart/items", %{"product_id" => product.id, "quantity" => "2"})

      assert redirected_to(conn) == ~p"/cart"
      assert get_session(conn, :cart) == %{to_string(product.id) => 2}
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã thêm"
    end

    test "accumulates quantity when adding the same product twice", %{conn: conn} do
      product = product_fixture()

      conn =
        conn
        |> post(~p"/cart/items", %{"product_id" => product.id, "quantity" => "1"})
        |> post(~p"/cart/items", %{"product_id" => product.id, "quantity" => "2"})

      assert get_session(conn, :cart) == %{to_string(product.id) => 3}
    end

    test "redirects back to an internal return_to path", %{conn: conn} do
      product = product_fixture()
      return_to = ~p"/products/#{product.id}"

      conn =
        post(conn, ~p"/cart/items", %{
          "product_id" => product.id,
          "quantity" => "1",
          "return_to" => return_to
        })

      assert redirected_to(conn) == return_to
    end

    test "ignores unsafe external return_to values", %{conn: _conn} do
      product = product_fixture()

      for unsafe <- ["https://example.com", "//evil.example", "/\\evil"] do
        conn =
          post(build_conn(), ~p"/cart/items", %{
            "product_id" => product.id,
            "quantity" => "1",
            "return_to" => unsafe
          })

        assert redirected_to(conn) == ~p"/cart"
      end
    end

    test "rejects out-of-stock products", %{conn: conn} do
      product = product_fixture(%{stock_status: 1})

      conn = post(conn, ~p"/cart/items", %{"product_id" => product.id, "quantity" => "1"})

      assert redirected_to(conn) == ~p"/cart"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "hết hàng"
      assert get_session(conn, :cart) in [nil, %{}]
    end

    test "rejects invalid quantities without changing the cart", %{conn: _conn} do
      product = product_fixture()

      for invalid <- ["0", "-2", "100", "abc", ""] do
        conn =
          post(build_conn(), ~p"/cart/items", %{
            "product_id" => product.id,
            "quantity" => invalid
          })

        assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Số lượng không hợp lệ"
        assert get_session(conn, :cart) in [nil, %{}]
      end
    end

    test "rejects quantities above the maximum per product", %{conn: conn} do
      product = product_fixture()
      cart = %{to_string(product.id) => 99}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/cart/items", %{"product_id" => product.id, "quantity" => "1"})

      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "tối đa"
      assert get_session(conn, :cart) == cart
    end

    test "returns a flash error when product_id is missing", %{conn: conn} do
      conn = post(conn, ~p"/cart/items", %{})

      assert redirected_to(conn) == ~p"/cart"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không hợp lệ"
    end

    test "returns 404 for a missing product", %{conn: _conn} do
      assert_error_sent 404, fn ->
        post(build_conn(), ~p"/cart/items", %{"product_id" => "999999"})
      end
    end
  end

  describe "GET /cart checkout action" do
    test "shows checkout link when all cart items are available", %{conn: conn} do
      product = product_fixture()

      conn =
        conn
        |> init_test_session(%{cart: %{to_string(product.id) => 1}})
        |> get(~p"/cart")

      response = html_response(conn, 200)
      assert response =~ "Tiến hành thanh toán"
      assert response =~ ~p"/checkout"
    end

    test "hides checkout link when cart has unavailable items", %{conn: conn} do
      product = product_fixture(%{stock_status: 1})

      conn =
        conn
        |> init_test_session(%{cart: %{to_string(product.id) => 1}})
        |> get(~p"/cart")

      response = html_response(conn, 200)
      refute response =~ "Tiến hành thanh toán"
      assert response =~ "Vui lòng xoá sản phẩm không khả dụng"
    end

    test "rejects adding a quantity above stock_quantity", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 2})

      conn = post(conn, ~p"/cart/items", %{"product_id" => product.id, "quantity" => "3"})

      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "vượt quá tồn kho"
      assert get_session(conn, :cart) in [nil, %{}]
    end
  end

  describe "PUT /cart/items/:product_id" do
    test "updates quantity for an item in the cart", %{conn: conn} do
      product = product_fixture()

      conn =
        conn
        |> init_test_session(%{cart: %{to_string(product.id) => 1}})
        |> put(~p"/cart/items/#{product.id}", %{"quantity" => "4"})

      assert redirected_to(conn) == ~p"/cart"
      assert get_session(conn, :cart) == %{to_string(product.id) => 4}
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã cập nhật"
    end

    test "rejects invalid quantity and keeps the old cart", %{conn: _conn} do
      product = product_fixture()
      cart = %{to_string(product.id) => 2}

      for invalid <- ["0", "100", "abc"] do
        conn =
          build_conn()
          |> init_test_session(%{cart: cart})
          |> put(~p"/cart/items/#{product.id}", %{"quantity" => invalid})

        assert redirected_to(conn) == ~p"/cart"
        assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Số lượng không hợp lệ"
        assert get_session(conn, :cart) == cart
      end
    end

    test "returns an error when the product is not in the cart", %{conn: conn} do
      product = product_fixture()

      conn =
        conn
        |> init_test_session(%{cart: %{}})
        |> put(~p"/cart/items/#{product.id}", %{"quantity" => "2"})

      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không có trong giỏ hàng"
      assert get_session(conn, :cart) == %{}
    end
  end

  describe "DELETE /cart/items/:product_id" do
    test "removes an item from the cart", %{conn: conn} do
      product = product_fixture(%{product_name: "To be removed"})

      conn =
        conn
        |> init_test_session(%{cart: %{to_string(product.id) => 2}})
        |> delete(~p"/cart/items/#{product.id}")

      assert redirected_to(conn) == ~p"/cart"
      assert get_session(conn, :cart) == %{}
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã xoá sản phẩm"
    end
  end

  describe "DELETE /cart" do
    test "clears the whole cart", %{conn: conn} do
      first = product_fixture()
      second = product_fixture()

      cart = %{to_string(first.id) => 1, to_string(second.id) => 2}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> delete(~p"/cart")

      assert redirected_to(conn) == ~p"/cart"
      assert get_session(conn, :cart) == %{}
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã xoá toàn bộ giỏ hàng"
    end
  end

  describe "header cart badge" do
    test "shows the total quantity across storefront pages", %{conn: conn} do
      first = product_fixture()
      second = product_fixture()

      conn =
        conn
        |> post(~p"/cart/items", %{"product_id" => first.id, "quantity" => "2"})
        |> post(~p"/cart/items", %{"product_id" => second.id, "quantity" => "3"})
        |> get(~p"/")

      response = html_response(conn, 200)
      assert response =~ "Giỏ hàng"
      assert Regex.match?(~r/cart-badge[^>]*>\s*5\s*</, response)
      assert Cart.total_item_count(%{to_string(first.id) => 2, to_string(second.id) => 3}) == 5
    end
  end
end
