defmodule MyStoreWeb.ProductControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Catalog
  alias MyStore.Catalog.Product

  setup :register_and_log_in_admin

  @create_attrs %{
    "product_name" => "iPhone 15 Pro Max 256GB",
    "sku" => "APL-IP15PM-256",
    "description" => "Mô tả iPhone 15 Pro Max",
    "warranty_months" => "12",
    "category" => "1",
    "brand" => "1",
    "price" => "29990000",
    "old_price" => "32990000",
    "stock_status" => "0",
    "stock_quantity" => "25",
    "new_status" => "1",
    "screen_size" => "6.7\"",
    "refresh_rate" => "120Hz",
    "ram" => "8",
    "storage" => "256",
    "installment" => "true"
  }
  @update_attrs %{
    "product_name" => "Samsung Galaxy S24 Ultra 512GB",
    "sku" => "SS-S24U-512",
    "description" => "Mô tả Samsung Galaxy S24 Ultra",
    "warranty_months" => "24",
    "category" => "1",
    "brand" => "2",
    "price" => "31990000",
    "old_price" => "36990000",
    "stock_status" => "2",
    "stock_quantity" => "40",
    "new_status" => "0",
    "screen_size" => "6.8\"",
    "refresh_rate" => "120Hz",
    "ram" => "12",
    "storage" => "512",
    "installment" => "false"
  }
  @invalid_attrs %{
    "product_name" => "",
    "sku" => "",
    "description" => String.duplicate("a", 5001),
    "warranty_months" => "-1",
    "category" => "0",
    "brand" => "0",
    "price" => "-1",
    "old_price" => "-1",
    "stock_status" => "-1",
    "stock_quantity" => "-1",
    "ram" => "0",
    "storage" => "-5"
  }

  describe "authentication" do
    test "redirects to log in when not authenticated", %{conn: _conn} do
      conn = get(build_conn(), ~p"/admin/products")
      assert redirected_to(conn) == ~p"/users/log-in"
    end

    test "redirects on create when not authenticated", %{conn: _conn} do
      conn = post(build_conn(), ~p"/admin/products", %{"product" => @create_attrs})
      assert redirected_to(conn) == ~p"/users/log-in"
      assert Catalog.list_products() == []
    end
  end

  describe "GET /products" do
    test "lists all products", %{conn: conn} do
      product = product_fixture(%{product_name: "Sản phẩm A"})
      conn = get(conn, ~p"/admin/products")
      response = html_response(conn, 200)
      assert response =~ "Quản lý sản phẩm"
      assert response =~ ~p"/admin/orders"
      assert response =~ "Đơn hàng"
      assert response =~ "Sản phẩm A"
      assert response =~ product.product_name
      assert response =~ "SKU: #{product.sku}"
      assert response =~ "1.000.000₫"
    end

    test "shows empty state when there are no products", %{conn: conn} do
      conn = get(conn, ~p"/admin/products")
      response = html_response(conn, 200)
      assert response =~ "Chưa có sản phẩm nào"
    end
  end

  describe "GET /products/new" do
    test "renders the form", %{conn: conn} do
      conn = get(conn, ~p"/admin/products/new")
      response = html_response(conn, 200)
      assert response =~ "Thêm sản phẩm"
      assert response =~ "Tên sản phẩm"
      assert response =~ "Danh mục"
      assert response =~ "SKU"
      assert response =~ "Bảo hành (tháng)"
      assert response =~ "Mô tả sản phẩm"
    end
  end

  describe "POST /products" do
    test "creates a product and redirects to show", %{conn: conn} do
      conn = post(conn, ~p"/admin/products", %{"product" => @create_attrs})
      assert %{id: id} = redirected_params(conn)
      assert redirected_to(conn) == ~p"/admin/products/#{id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã thêm sản phẩm"

      conn = get(conn, ~p"/admin/products/#{id}")
      response = html_response(conn, 200)
      assert response =~ "iPhone 15 Pro Max 256GB"
      assert response =~ "APL-IP15PM-256"
      assert response =~ "Mô tả iPhone 15 Pro Max"
      assert response =~ "12 tháng"
      assert response =~ "29.990.000₫"

      product = Catalog.get_product!(id)
      assert product.product_name == "iPhone 15 Pro Max 256GB"
      assert Decimal.equal?(product.price, Decimal.new("29990000"))
      assert product.new_status == 1
      assert product.stock_quantity == 25
      assert product.sku == "APL-IP15PM-256"
      assert product.description == "Mô tả iPhone 15 Pro Max"
      assert product.warranty_months == 12
      assert product.installment == true
    end

    test "renders errors for invalid data", %{conn: conn} do
      conn = post(conn, ~p"/admin/products", %{"product" => @invalid_attrs})
      response = html_response(conn, 200)
      assert response =~ "Không thể tạo sản phẩm"
      assert response =~ "không được để trống"
      assert response =~ "phải lớn hơn"
      assert Catalog.list_products() == []
    end

    test "renders errors for a duplicate product name", %{conn: conn} do
      product_fixture(%{product_name: "iPhone 15 Pro Max 256GB"})
      conn = post(conn, ~p"/admin/products", %{"product" => @create_attrs})
      response = html_response(conn, 200)
      assert response =~ "đã tồn tại"
    end

    test "renders errors for a duplicate SKU", %{conn: conn} do
      product_fixture(%{product_name: "Khác", sku: "APL-IP15PM-256"})
      conn = post(conn, ~p"/admin/products", %{"product" => @create_attrs})
      response = html_response(conn, 200)
      assert response =~ "đã tồn tại"
      refute Enum.any?(Catalog.list_products(), &(&1.product_name == "iPhone 15 Pro Max 256GB"))
    end
  end

  describe "GET /products/:id" do
    test "shows the product", %{conn: conn} do
      product = product_fixture(%{product_name: "Sản phẩm chi tiết"})
      conn = get(conn, ~p"/admin/products/#{product.id}")
      response = html_response(conn, 200)
      assert response =~ "Sản phẩm chi tiết"
      assert response =~ "Mã sản phẩm ##{product.id}"
      assert response =~ "Apple"
      assert response =~ "Còn hàng"
      assert response =~ "Số lượng tồn kho"
    end

    test "returns 404 when the product does not exist", %{conn: conn} do
      assert_error_sent 404, fn ->
        get(conn, ~p"/admin/products/999999")
      end
    end
  end

  describe "GET /products/:id/edit" do
    test "renders the edit form", %{conn: conn} do
      product = product_fixture(%{product_name: "Sản phẩm cần sửa"})
      conn = get(conn, ~p"/admin/products/#{product.id}/edit")
      response = html_response(conn, 200)
      assert response =~ "Sửa sản phẩm"
      assert response =~ "Sản phẩm cần sửa"
      assert response =~ "SKU"
      assert response =~ "Bảo hành (tháng)"
      assert response =~ "Mô tả sản phẩm"
    end
  end

  describe "PUT /products/:id" do
    test "updates the product", %{conn: conn} do
      product = product_fixture()
      conn = put(conn, ~p"/admin/products/#{product.id}", %{"product" => @update_attrs})
      assert redirected_to(conn) == ~p"/admin/products/#{product.id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã cập nhật sản phẩm"

      product = Catalog.get_product!(product.id)
      assert product.product_name == "Samsung Galaxy S24 Ultra 512GB"
      assert product.brand == 2
      assert product.installment == false
      assert product.stock_status == 2
      assert product.stock_quantity == 40
      assert product.sku == "SS-S24U-512"
      assert product.description == "Mô tả Samsung Galaxy S24 Ultra"
      assert product.warranty_months == 24
    end

    test "renders errors for invalid data", %{conn: conn} do
      product = product_fixture()
      conn = put(conn, ~p"/admin/products/#{product.id}", %{"product" => @invalid_attrs})
      response = html_response(conn, 200)
      assert response =~ "Không thể cập nhật sản phẩm"
      assert response =~ "không được để trống"
    end
  end

  describe "DELETE /products/:id" do
    test "deletes the product", %{conn: conn} do
      product = product_fixture()
      conn = delete(conn, ~p"/admin/products/#{product.id}")
      assert redirected_to(conn) == ~p"/admin/products"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã xoá sản phẩm"
      refute Catalog.get_product(product.id)
    end

    test "returns 404 for a missing product", %{conn: conn} do
      assert_error_sent 404, fn ->
        delete(conn, ~p"/admin/products/999999")
      end
    end
  end

  test "product schema defaults", %{conn: conn} do
    changeset = Product.changeset(%Product{}, %{})
    assert {"không được để trống", _} = changeset.errors[:product_name]
    assert %Product{}.category == 1
    assert %Product{}.ram == 2
    assert %Product{}.stock_quantity == 0
    assert %Product{}.warranty_months == 12
    assert %Product{}.installment == true
    assert get(conn, ~p"/admin/products/new").status == 200
  end
end
