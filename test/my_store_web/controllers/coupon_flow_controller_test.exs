defmodule MyStoreWeb.CouponFlowControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Coupons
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

  describe "applying and removing coupons on the cart" do
    test "applies a valid coupon to the session and shows discount in cart", %{conn: conn} do
      product = product_fixture(%{price: "1000000", stock_quantity: 5})

      coupon =
        coupon_fixture(%{"code" => "SAVE100", "discount_type" => "fixed", "value" => "100000"})

      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/cart/coupon", %{"code" => " save100 ", "return_to" => "/cart"})

      assert redirected_to(conn) == ~p"/cart"
      assert get_session(conn, :coupon_code) == "SAVE100"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã áp dụng mã giảm giá SAVE100"

      cart_conn =
        build_conn()
        |> init_test_session(%{cart: cart, coupon_code: coupon.code})
        |> get(~p"/cart")

      response = html_response(cart_conn, 200)
      assert response =~ "Mã giảm giá"
      assert response =~ "SAVE100"
      assert response =~ "-100.000₫"
      assert response =~ "900.000₫"
      assert response =~ "Bỏ mã"
      assert response =~ "Giảm giá (SAVE100)"
      refute response =~ "Mã giảm giá không tồn tại"
    end

    test "returns to checkout when applying from checkout", %{conn: conn} do
      product = product_fixture(%{price: "500000"})

      coupon =
        coupon_fixture(%{"code" => "TENOFF", "discount_type" => "percent", "value" => "10"})

      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart})
        |> post(~p"/cart/coupon", %{"code" => coupon.code, "return_to" => "/checkout"})

      assert redirected_to(conn) == ~p"/checkout"
      assert get_session(conn, :coupon_code) == "TENOFF"
    end

    test "rejects invalid coupon codes with clear messages without storing them", %{conn: _conn} do
      product = product_fixture(%{price: "100000", stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      expired =
        coupon_fixture(%{
          "code" => "OLD10",
          "expires_at" => Date.to_iso8601(Date.add(Date.utc_today(), -1))
        })

      inactive = coupon_fixture(%{"code" => "OFF10", "active" => "false"})

      exhausted = coupon_fixture(%{"code" => "USED10", "max_uses" => "1"})
      exhausted = exhausted |> Ecto.Changeset.change(used_count: 1) |> Repo.update!()

      minimum = coupon_fixture(%{"code" => "MIN500K", "min_order_amount" => "500000"})

      cases = [
        {"", "Vui lòng nhập mã giảm giá."},
        {"MISSING", "Mã giảm giá không tồn tại."},
        {expired.code, "Mã giảm giá đã hết hạn."},
        {inactive.code, "Mã giảm giá đã ngừng hoạt động."},
        {exhausted.code, "Mã giảm giá đã hết lượt sử dụng."},
        {minimum.code, "Đơn hàng tối thiểu 500.000₫ để áp dụng mã giảm giá."}
      ]

      for {code, expected_message} <- cases do
        conn =
          build_conn()
          |> init_test_session(%{cart: cart})
          |> post(~p"/cart/coupon", %{"code" => code, "return_to" => "/cart"})

        assert redirected_to(conn) == ~p"/cart"
        assert Phoenix.Flash.get(conn.assigns.flash, :error) == expected_message
        assert get_session(conn, :coupon_code) == nil
      end
    end

    test "rejects applying a coupon to an empty cart", %{conn: conn} do
      coupon = coupon_fixture()

      conn = conn |> post(~p"/cart/coupon", %{"code" => coupon.code})

      assert redirected_to(conn) == ~p"/cart"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Giỏ hàng đang trống"
      assert get_session(conn, :coupon_code) == nil
    end

    test "handles missing code params and unsafe return_to values", %{conn: _conn} do
      product = product_fixture()
      cart = %{to_string(product.id) => 1}

      missing_conn =
        build_conn()
        |> init_test_session(%{cart: cart})
        |> post(~p"/cart/coupon", %{})

      assert redirected_to(missing_conn) == ~p"/cart"
      assert Phoenix.Flash.get(missing_conn.assigns.flash, :error) =~ "Vui lòng nhập mã giảm giá"

      coupon = coupon_fixture()

      unsafe_conn =
        build_conn()
        |> init_test_session(%{cart: cart})
        |> post(~p"/cart/coupon", %{"code" => coupon.code, "return_to" => "//evil.example"})

      assert redirected_to(unsafe_conn) == ~p"/cart"
      assert get_session(unsafe_conn, :coupon_code) == coupon.code
    end

    test "removes the applied coupon from the session and redirects back", %{conn: _conn} do
      product = product_fixture(%{price: "1000000"})
      coupon = coupon_fixture(%{"value" => "100000"})
      cart = %{to_string(product.id) => 1}

      conn =
        build_conn()
        |> init_test_session(%{cart: cart, coupon_code: coupon.code})
        |> delete(~p"/cart/coupon", %{"return_to" => "/checkout"})

      assert redirected_to(conn) == ~p"/checkout"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã bỏ mã giảm giá"
      assert get_session(conn, :coupon_code) == nil

      cart_conn =
        build_conn()
        |> init_test_session(%{cart: cart})
        |> get(~p"/cart")

      response = html_response(cart_conn, 200)
      refute response =~ "Giảm giá ("
      assert response =~ "1.000.000₫"
    end
  end

  describe "checkout with coupons" do
    test "shows discount and total including shipping for a valid session coupon", %{conn: conn} do
      product = product_fixture(%{price: "1000000", stock_quantity: 5})
      coupon = coupon_fixture(%{"code" => "SAVE100", "value" => "100000"})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart, coupon_code: coupon.code})
        |> get(~p"/checkout")

      response = html_response(conn, 200)
      assert response =~ "SAVE100"
      assert response =~ "Giảm giá (SAVE100)"
      assert response =~ "-100.000₫"
      assert response =~ "930.000₫"
      assert response =~ ~r/data-discount="100000(\.0+)?"/
      assert response =~ ~p"/cart/coupon"
      assert response =~ ~s(value="/checkout")
    end

    test "shows coupon errors on checkout without applying the discount", %{conn: conn} do
      product = product_fixture(%{price: "1000000", stock_quantity: 5})

      expired =
        coupon_fixture(%{
          "code" => "EXPIRED10",
          "expires_at" => Date.to_iso8601(Date.add(Date.utc_today(), -1))
        })

      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart, coupon_code: expired.code})
        |> get(~p"/checkout")

      response = html_response(conn, 200)
      assert response =~ "Mã giảm giá đã hết hạn."
      assert response =~ "EXPIRED10"
      refute response =~ "Giảm giá (EXPIRED10)"
      assert response =~ "1.030.000₫"
      assert response =~ "Bỏ mã"
    end

    test "places an order with the session coupon, increments usage and clears the coupon", %{
      conn: conn
    } do
      product = product_fixture(%{price: "1000000", stock_quantity: 5})
      coupon = coupon_fixture(%{"code" => "SAVE100", "value" => "100000"})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart, coupon_code: coupon.code})
        |> post(~p"/checkout", %{"order" => valid_order_params()})

      order = Repo.one(Order)
      assert redirected_to(conn) == ~p"/orders/#{order.order_code}"
      assert get_session(conn, :coupon_code) == nil
      assert get_session(conn, :cart) == %{}

      assert order.coupon_code == "SAVE100"
      assert Decimal.equal?(order.subtotal, Decimal.new("1000000"))
      assert Decimal.equal?(order.discount_amount, Decimal.new("100000"))
      assert Decimal.equal?(order.shipping_fee, Decimal.new("30000"))
      assert Decimal.equal?(order.total, Decimal.new("930000"))
      assert Repo.get!(Coupons.Coupon, coupon.id).used_count == 1

      confirmation = conn |> get(~p"/orders/#{order.order_code}") |> html_response(200)
      assert confirmation =~ "Giảm giá (SAVE100)"
      assert confirmation =~ "-100.000₫"
      assert confirmation =~ "930.000₫"
    end

    test "rejects checkout when the session coupon is expired or exhausted", %{conn: _conn} do
      product = product_fixture(%{price: "1000000", stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      expired =
        coupon_fixture(%{
          "code" => "EXPIRED10",
          "expires_at" => Date.to_iso8601(Date.add(Date.utc_today(), -1))
        })

      expired_conn =
        build_conn()
        |> init_test_session(%{cart: cart, coupon_code: expired.code})
        |> post(~p"/checkout", %{"order" => valid_order_params()})

      assert redirected_to(expired_conn) == ~p"/checkout"

      assert Phoenix.Flash.get(expired_conn.assigns.flash, :error) ==
               "Không thể áp dụng mã giảm giá: Mã giảm giá đã hết hạn."

      assert get_session(expired_conn, :cart) == cart

      exhausted = coupon_fixture(%{"code" => "USED10", "max_uses" => "1"})
      exhausted = exhausted |> Ecto.Changeset.change(used_count: 1) |> Repo.update!()

      exhausted_conn =
        build_conn()
        |> init_test_session(%{cart: cart, coupon_code: exhausted.code})
        |> post(~p"/checkout", %{"order" => valid_order_params()})

      assert redirected_to(exhausted_conn) == ~p"/checkout"

      assert Phoenix.Flash.get(exhausted_conn.assigns.flash, :error) ==
               "Không thể áp dụng mã giảm giá: Mã giảm giá đã hết lượt sử dụng."

      assert Repo.aggregate(Order, :count) == 0
      assert Repo.get!(Coupons.Coupon, expired.id).used_count == 0
      assert Repo.get!(Coupons.Coupon, exhausted.id).used_count == 1
    end

    test "rejects checkout when the coupon minimum is no longer met", %{conn: conn} do
      product = product_fixture(%{price: "100000", stock_quantity: 5})
      coupon = coupon_fixture(%{"code" => "MIN500K", "min_order_amount" => "500000"})
      cart = %{to_string(product.id) => 1}

      conn =
        conn
        |> init_test_session(%{cart: cart, coupon_code: coupon.code})
        |> post(~p"/checkout", %{"order" => valid_order_params()})

      assert redirected_to(conn) == ~p"/checkout"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Đơn hàng tối thiểu 500.000₫"
      assert Repo.aggregate(Order, :count) == 0
    end

    test "order detail pages show coupon snapshot for customers and admins", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture(%{price: "1000000", stock_quantity: 5})
      coupon = coupon_fixture(%{"code" => "SAVE100", "value" => "100000"})

      {:ok, order} =
        Orders.place_order(%{to_string(product.id) => 1}, valid_order_params(),
          user_id: user.id,
          coupon_code: coupon.code
        )

      account_conn = build_conn() |> init_test_session(%{user_id: user.id})

      account_response =
        account_conn |> get(~p"/account/orders/#{order.order_code}") |> html_response(200)

      assert account_response =~ "Giảm giá (SAVE100)"
      assert account_response =~ "-100.000₫"
      assert account_response =~ "930.000₫"

      admin = admin_user_fixture()
      admin_conn = build_conn() |> init_test_session(%{user_id: admin.id})
      admin_response = admin_conn |> get(~p"/admin/orders/#{order.id}") |> html_response(200)

      assert admin_response =~ "Giảm giá (SAVE100)"
      assert admin_response =~ "-100.000₫"
      assert admin_response =~ "930.000₫"
    end
  end
end
