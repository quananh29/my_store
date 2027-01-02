defmodule MyStoreWeb.AdminCouponControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Coupons
  alias MyStore.Repo

  setup :register_and_log_in_admin

  defp authed_conn(user) do
    build_conn() |> init_test_session(%{user_id: user.id})
  end

  describe "authorization" do
    test "redirects guests and blocks customers" do
      coupon = coupon_fixture()

      guest_conn = get(build_conn(), ~p"/admin/coupons")
      assert redirected_to(guest_conn) == ~p"/users/log-in"

      customer = user_fixture()
      customer_conn = authed_conn(customer)

      conn = get(customer_conn, ~p"/admin/coupons")
      assert redirected_to(conn) == ~p"/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không có quyền"

      create_conn =
        post(customer_conn, ~p"/admin/coupons", %{
          "coupon" => valid_coupon_attributes()
        })

      assert redirected_to(create_conn) == ~p"/"
      delete_conn = delete(customer_conn, ~p"/admin/coupons/#{coupon.id}")
      assert redirected_to(delete_conn) == ~p"/"
      assert Coupons.get_coupon(coupon.id)
    end
  end

  describe "GET /admin/coupons" do
    test "shows empty state", %{conn: conn} do
      response = conn |> get(~p"/admin/coupons") |> html_response(200)

      assert response =~ "Quản lý mã giảm giá"
      assert response =~ "Chưa có mã giảm giá nào"
      assert response =~ ~p"/admin/coupons/new"
    end

    test "lists coupons with values, usage, expiry and statuses", %{conn: conn} do
      active =
        coupon_fixture(%{
          "code" => "ACTIVE10",
          "discount_type" => "percent",
          "value" => "10",
          "min_order_amount" => "200000",
          "max_uses" => "5",
          "expires_at" => "2027-12-31"
        })

      inactive = coupon_fixture(%{"code" => "OFF10", "active" => "false"})

      expired =
        coupon_fixture(%{
          "code" => "OLD10",
          "expires_at" => Date.to_iso8601(Date.add(Date.utc_today(), -1))
        })

      exhausted = coupon_fixture(%{"code" => "USED10", "max_uses" => "1"})

      exhausted =
        exhausted |> Ecto.Changeset.change(used_count: 1) |> Repo.update!()

      response = conn |> get(~p"/admin/coupons") |> html_response(200)

      assert response =~ "Quản lý mã giảm giá"
      assert response =~ active.code
      assert response =~ inactive.code
      assert response =~ expired.code
      assert response =~ exhausted.code
      assert response =~ "Phần trăm"
      assert response =~ "10%"
      assert response =~ "50.000₫"
      assert response =~ "200.000₫"
      assert response =~ "0 / 5"
      assert response =~ "1 / 1"
      assert response =~ "31/12/2027"
      assert response =~ "Đang hoạt động"
      assert response =~ "Ngừng hoạt động"
      assert response =~ "Hết hạn"
      assert response =~ "Hết lượt"
      assert response =~ ~p"/admin/coupons/#{active.id}/edit"
      assert response =~ ~p"/admin/coupons/#{active.id}"
      assert response =~ ~p"/admin/orders"
      assert response =~ ~p"/admin/products"
    end
  end

  describe "GET /admin/coupons/new" do
    test "renders coupon form", %{conn: conn} do
      response = conn |> get(~p"/admin/coupons/new") |> html_response(200)

      assert response =~ "Thêm mã giảm giá"
      assert response =~ ~s(name="coupon[code]")
      assert response =~ ~s(name="coupon[discount_type]")
      assert response =~ ~s(name="coupon[value]")
      assert response =~ ~s(name="coupon[min_order_amount]")
      assert response =~ ~s(name="coupon[max_uses]")
      assert response =~ ~s(name="coupon[expires_at]")
      assert response =~ ~s(name="coupon[active]")
      assert response =~ ~p"/admin/coupons"
    end
  end

  describe "POST /admin/coupons" do
    test "creates a coupon and redirects", %{conn: conn} do
      conn =
        conn
        |> post(~p"/admin/coupons", %{
          "coupon" =>
            valid_coupon_attributes(%{
              "code" => "  save10 ",
              "discount_type" => "percent",
              "value" => "10",
              "min_order_amount" => "100000",
              "max_uses" => "20",
              "expires_at" => "2027-12-31"
            })
        })

      assert redirected_to(conn) == ~p"/admin/coupons"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã thêm mã giảm giá SAVE10"

      coupon = Coupons.get_coupon_by_code("SAVE10")
      assert coupon
      assert coupon.discount_type == "percent"
      assert Decimal.equal?(coupon.value, Decimal.new("10"))
      assert coupon.max_uses == 20
    end

    test "renders validation errors without saving", %{conn: conn} do
      conn =
        conn
        |> post(~p"/admin/coupons", %{
          "coupon" => %{
            "code" => "",
            "discount_type" => "percent",
            "value" => "150",
            "min_order_amount" => "-5"
          }
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể tạo mã giảm giá"
      assert response =~ "không được để trống"
      assert response =~ "phần trăm không được vượt quá 100"
      assert response =~ "phải lớn hơn hoặc bằng 0"
      assert Coupons.list_coupons() == []
    end

    test "redirects with an error when params are missing", %{conn: conn} do
      conn = conn |> post(~p"/admin/coupons", %{})

      assert redirected_to(conn) == ~p"/admin/coupons/new"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Dữ liệu mã giảm giá không hợp lệ"
    end
  end

  describe "GET /admin/coupons/:id/edit" do
    test "renders edit form with current values", %{conn: conn} do
      coupon =
        coupon_fixture(%{
          "code" => "EDIT10",
          "discount_type" => "percent",
          "value" => "15",
          "max_uses" => "3"
        })

      response = conn |> get(~p"/admin/coupons/#{coupon.id}/edit") |> html_response(200)

      assert response =~ "Sửa mã giảm giá"
      assert response =~ "EDIT10"
      assert response =~ ~p"/admin/coupons/#{coupon.id}"
      assert response =~ ~s(name="coupon[code]")
      assert response =~ "Đã dùng 0 lượt"
    end

    test "returns 404 for missing or malformed id", %{conn: conn} do
      assert_error_sent 404, fn -> get(conn, ~p"/admin/coupons/999999/edit") end
      assert_error_sent 404, fn -> get(conn, ~p"/admin/coupons/bad/edit") end
    end
  end

  describe "PUT /admin/coupons/:id" do
    test "updates a coupon and redirects", %{conn: conn} do
      coupon = coupon_fixture(%{"code" => "OLD10"})

      conn =
        conn
        |> put(~p"/admin/coupons/#{coupon.id}", %{
          "coupon" => %{
            "code" => "new20",
            "discount_type" => "fixed",
            "value" => "75000",
            "min_order_amount" => "150000",
            "max_uses" => "",
            "expires_at" => "",
            "active" => "true"
          }
        })

      assert redirected_to(conn) == ~p"/admin/coupons"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã cập nhật mã giảm giá NEW20"

      updated = Coupons.get_coupon!(coupon.id)
      assert updated.code == "NEW20"
      assert Decimal.equal?(updated.value, Decimal.new("75000"))
      assert updated.max_uses == nil
      assert updated.expires_at == nil
    end

    test "renders validation errors without updating", %{conn: conn} do
      coupon = coupon_fixture(%{"code" => "KEEP10"})

      conn =
        conn
        |> put(~p"/admin/coupons/#{coupon.id}", %{
          "coupon" => %{"code" => "x", "discount_type" => "bogus", "value" => "0"}
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể cập nhật mã giảm giá"
      assert response =~ "quá ngắn"
      assert response =~ "không hợp lệ"
      assert Coupons.get_coupon!(coupon.id).code == "KEEP10"
    end

    test "redirects with an error when params are missing", %{conn: conn} do
      coupon = coupon_fixture()

      conn = conn |> put(~p"/admin/coupons/#{coupon.id}", %{})

      assert redirected_to(conn) == ~p"/admin/coupons/#{coupon.id}/edit"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Dữ liệu mã giảm giá không hợp lệ"
    end

    test "returns 404 for missing id", %{conn: conn} do
      assert_error_sent 404, fn ->
        put(conn, ~p"/admin/coupons/999999", %{"coupon" => valid_coupon_attributes()})
      end
    end
  end

  describe "DELETE /admin/coupons/:id" do
    test "deletes a coupon", %{conn: conn} do
      coupon = coupon_fixture()

      conn = conn |> delete(~p"/admin/coupons/#{coupon.id}")

      assert redirected_to(conn) == ~p"/admin/coupons"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã xoá mã giảm giá"
      assert Coupons.get_coupon(coupon.id) == nil
    end

    test "returns 404 for missing coupon", %{conn: conn} do
      assert_error_sent 404, fn -> delete(conn, ~p"/admin/coupons/999999") end
    end
  end
end
