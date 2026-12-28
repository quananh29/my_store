defmodule MyStoreWeb.PageControllerTest do
  use MyStoreWeb.ConnCase

  test "GET / renders the public storefront for guests", %{conn: conn} do
    product = product_fixture(%{product_name: "iPhone 15 Pro Max 256GB"})

    conn = get(conn, ~p"/")
    response = html_response(conn, 200)

    assert response =~ "Khám phá công nghệ mới tại MyStore"
    assert response =~ "Danh mục sản phẩm"
    assert response =~ "Sản phẩm mới nhất"
    assert response =~ "Đang giảm giá"
    assert response =~ "Thương hiệu nổi bật"
    assert response =~ "Điện thoại"
    assert response =~ "Apple"
    assert response =~ product.product_name
    assert response =~ ~p"/products/#{product.id}"
    assert response =~ "Thêm vào giỏ"
    assert response =~ ~p"/cart/items"
    assert response =~ "Đăng nhập"
  end

  test "GET / shows admin links for admin users", %{conn: conn} do
    %{conn: conn} = register_and_log_in_admin(%{conn: conn})
    conn = get(conn, ~p"/")
    response = html_response(conn, 200)
    assert response =~ "Quản trị"
    assert response =~ ~p"/admin/products"
    assert response =~ "Đơn hàng"
    assert response =~ ~p"/admin/orders"
    refute response =~ "Đơn hàng của tôi"
  end

  test "GET / shows customer order history link for customers without admin links", %{
    conn: conn
  } do
    %{conn: conn} = register_and_log_in_user(%{conn: conn})
    conn = get(conn, ~p"/")
    response = html_response(conn, 200)
    assert response =~ "Đơn hàng của tôi"
    assert response =~ ~p"/account/orders"
    refute response =~ "Quản trị"
    refute response =~ ~p"/admin/products"
    refute response =~ ~p"/admin/orders"
  end

  test "GET / shows an empty state when there are no products", %{conn: conn} do
    conn = get(conn, ~p"/")
    response = html_response(conn, 200)
    assert response =~ "Cửa hàng đang cập nhật sản phẩm"
    refute response =~ "product-placeholder"
    refute response =~ "Đang giảm giá"
  end

  test "GET / hides the discounted section when nothing is discounted", %{conn: conn} do
    product_fixture(%{product_name: "Không giảm giá", price: "1000000", old_price: "1000000"})
    conn = get(conn, ~p"/")
    response = html_response(conn, 200)
    assert response =~ "Không giảm giá"
    refute response =~ "Đang giảm giá"
  end
end
