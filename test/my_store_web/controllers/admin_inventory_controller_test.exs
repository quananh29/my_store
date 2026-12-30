defmodule MyStoreWeb.AdminInventoryControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.{Catalog, Inventory, Repo}
  alias MyStore.Inventory.StockMovement

  setup :register_and_log_in_admin

  defp authed_conn(user) do
    build_conn() |> init_test_session(%{user_id: user.id})
  end

  describe "authorization" do
    test "redirects guests and blocks customers", %{user: _admin} do
      product = product_fixture(%{stock_quantity: 10})

      guest_conn = get(build_conn(), ~p"/admin/inventory")
      assert redirected_to(guest_conn) == ~p"/users/log-in"

      customer = user_fixture()
      customer_conn = build_conn() |> init_test_session(%{user_id: customer.id})
      conn = get(customer_conn, ~p"/admin/inventory")
      assert redirected_to(conn) == ~p"/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không có quyền"

      adjust_conn =
        post(customer_conn, ~p"/admin/inventory/#{product.id}/adjust", %{
          "adjustment" => %{"reason" => "import", "quantity" => "5"}
        })

      assert redirected_to(adjust_conn) == ~p"/"
      assert Catalog.get_product!(product.id).stock_quantity == 10
    end
  end

  describe "GET /admin/inventory" do
    test "shows summary, products with low-stock indicators, filters and recent movements", %{
      conn: conn
    } do
      normal =
        product_fixture(%{product_name: "Normal Stock", sku: "NRM-100", stock_quantity: 20})

      low = product_fixture(%{product_name: "Low Stock", sku: "LOW-100", stock_quantity: 3})
      out = product_fixture(%{product_name: "Out Of Stock", sku: "OUT-100", stock_quantity: 0})

      assert {:ok, _} =
               Inventory.adjust_stock(low, %{
                 "reason" => "import",
                 "quantity" => "2",
                 "note" => "Nhập bổ sung"
               })

      response = conn |> get(~p"/admin/inventory") |> html_response(200)

      assert response =~ "Quản lý kho"
      assert response =~ "Tổng sản phẩm"
      assert response =~ "Tổng tồn kho"
      assert response =~ "Sắp hết hàng"
      assert response =~ "Hết hàng"
      assert response =~ normal.product_name
      assert response =~ low.product_name
      assert response =~ out.product_name
      assert response =~ "SKU: NRM-100"
      assert response =~ "Nhập kho"
      assert response =~ "Nhập bổ sung"
      assert response =~ "+2"
      assert response =~ ~p"/admin/inventory/#{low.id}"
      assert response =~ ~p"/admin/orders"
      assert response =~ ~p"/admin/products"
    end

    test "filters by search and stock level", %{user: user} do
      low = product_fixture(%{product_name: "Filter Low", sku: "FLT-LOW", stock_quantity: 2})
      out = product_fixture(%{product_name: "Filter Out", sku: "FLT-OUT", stock_quantity: 0})

      normal =
        product_fixture(%{product_name: "Filter Normal", sku: "FLT-NRM", stock_quantity: 50})

      low_response =
        authed_conn(user) |> get(~p"/admin/inventory?stock=low") |> html_response(200)

      assert low_response =~ low.product_name
      refute low_response =~ out.product_name
      refute low_response =~ normal.product_name

      out_response =
        authed_conn(user) |> get(~p"/admin/inventory?stock=out") |> html_response(200)

      assert out_response =~ out.product_name
      refute out_response =~ low.product_name

      search_response =
        authed_conn(user) |> get(~p"/admin/inventory?q=flt-nrm") |> html_response(200)

      assert search_response =~ normal.product_name
      refute search_response =~ low.product_name
      refute search_response =~ out.product_name
    end

    test "shows empty state when filters match nothing", %{conn: conn} do
      product_fixture(%{product_name: "Existing Phone", sku: "EXS-1"})

      response = conn |> get(~p"/admin/inventory?q=does-not-exist") |> html_response(200)
      assert response =~ "Không tìm thấy sản phẩm phù hợp"
      assert response =~ ~p"/admin/inventory"
    end

    test "shows low-stock badge in admin product list", %{conn: conn} do
      product_fixture(%{product_name: "Low List Phone", stock_quantity: 4})
      product_fixture(%{product_name: "Out List Phone", stock_quantity: 0})

      response = conn |> get(~p"/admin/products") |> html_response(200)
      assert response =~ "Sắp hết hàng"
      assert response =~ "Hết hàng"
    end
  end

  describe "GET /admin/inventory/:product_id" do
    test "renders stock adjustment form and product movement history", %{conn: conn} do
      product =
        product_fixture(%{product_name: "Adjustable Phone", sku: "ADJ-1", stock_quantity: 12})

      assert {:ok, _} =
               Inventory.adjust_stock(product, %{
                 "reason" => "import",
                 "quantity" => "3",
                 "note" => "Nhập ban đầu"
               })

      response = conn |> get(~p"/admin/inventory/#{product.id}") |> html_response(200)

      assert response =~ "Điều chỉnh tồn kho"
      assert response =~ product.product_name
      assert response =~ "ADJ-1"
      assert response =~ "12"
      assert response =~ "Tạo phiếu điều chỉnh"
      assert response =~ ~s(data-astryx-island="stock-adjustment-form")
      assert response =~ "adjustment[reason]"
      assert response =~ "adjustment[quantity]"
      assert response =~ "adjustment[note]"
      assert response =~ "Nhập ban đầu"
      assert response =~ ~p"/admin/inventory/#{product.id}/adjust"
      assert response =~ ~p"/admin/inventory"
    end

    test "returns 404 for missing product", %{conn: conn} do
      assert_error_sent 404, fn ->
        get(conn, ~p"/admin/inventory/999999")
      end
    end
  end

  describe "POST /admin/inventory/:product_id/adjust" do
    test "imports stock, records movement and redirects to product inventory", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 10})

      conn =
        post(conn, ~p"/admin/inventory/#{product.id}/adjust", %{
          "adjustment" => %{
            "reason" => "import",
            "quantity" => "7",
            "note" => "Nhập hàng tháng 12"
          }
        })

      assert redirected_to(conn) == ~p"/admin/inventory/#{product.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "nhập kho"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "+7"
      assert Catalog.get_product!(product.id).stock_quantity == 17

      movement = Repo.one(StockMovement)
      assert movement.product_id == product.id
      assert movement.reason == "import"
      assert movement.quantity_change == 7
      assert movement.note == "Nhập hàng tháng 12"
    end

    test "exports stock when enough stock is available", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 10})

      conn =
        post(conn, ~p"/admin/inventory/#{product.id}/adjust", %{
          "adjustment" => %{"reason" => "export", "quantity" => "4", "note" => "Xuất kho"}
        })

      assert redirected_to(conn) == ~p"/admin/inventory/#{product.id}"
      assert Catalog.get_product!(product.id).stock_quantity == 6
      assert Repo.one(StockMovement).quantity_change == -4
    end

    test "rejects exporting more than current stock", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 3})

      conn =
        post(conn, ~p"/admin/inventory/#{product.id}/adjust", %{
          "adjustment" => %{"reason" => "export", "quantity" => "10"}
        })

      assert redirected_to(conn) == ~p"/admin/inventory/#{product.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Không đủ tồn kho để xuất"
      assert Catalog.get_product!(product.id).stock_quantity == 3
      assert Repo.aggregate(StockMovement, :count) == 0
    end

    test "correction sets stock to the actual count", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 10})

      conn =
        post(conn, ~p"/admin/inventory/#{product.id}/adjust", %{
          "adjustment" => %{
            "reason" => "correction",
            "quantity" => "25",
            "note" => "Kiểm kê thực tế"
          }
        })

      assert redirected_to(conn) == ~p"/admin/inventory/#{product.id}"
      assert Catalog.get_product!(product.id).stock_quantity == 25
      assert Repo.one(StockMovement).quantity_change == 15
    end

    test "renders errors for invalid adjustment data", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 10})

      conn =
        post(conn, ~p"/admin/inventory/#{product.id}/adjust", %{
          "adjustment" => %{"reason" => "import", "quantity" => "0", "note" => ""}
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể điều chỉnh tồn kho"
      assert response =~ "phải lớn hơn 0"
      assert response =~ ~s(data-astryx-island="stock-adjustment-form")
      assert Catalog.get_product!(product.id).stock_quantity == 10
      assert Repo.aggregate(StockMovement, :count) == 0
    end

    test "renders errors for blank quantity", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 10})

      conn =
        post(conn, ~p"/admin/inventory/#{product.id}/adjust", %{
          "adjustment" => %{"reason" => "import", "quantity" => ""}
        })

      response = html_response(conn, 200)
      assert response =~ "không được để trống"
      assert Catalog.get_product!(product.id).stock_quantity == 10
    end

    test "redirects with an error when adjustment params are missing", %{conn: conn} do
      product = product_fixture(%{stock_quantity: 10})

      conn = post(conn, ~p"/admin/inventory/#{product.id}/adjust", %{})

      assert redirected_to(conn) == ~p"/admin/inventory/#{product.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Dữ liệu điều chỉnh không hợp lệ"
      assert Catalog.get_product!(product.id).stock_quantity == 10
    end

    test "returns 404 when adjusting a missing product", %{conn: conn} do
      assert_error_sent 404, fn ->
        post(conn, ~p"/admin/inventory/999999/adjust", %{
          "adjustment" => %{"reason" => "import", "quantity" => "1"}
        })
      end
    end
  end
end
