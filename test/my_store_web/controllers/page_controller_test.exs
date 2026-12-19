defmodule MyStoreWeb.PageControllerTest do
  use MyStoreWeb.ConnCase

  test "GET / redirects to log in when not authenticated", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert redirected_to(conn) == ~p"/users/log-in"
  end

  test "GET / renders the storefront when authenticated", %{conn: conn} do
    product = product_fixture(%{product_name: "iPhone 15 Pro Max 256GB"})
    %{conn: conn} = register_and_log_in_user(%{conn: conn})

    conn = get(conn, ~p"/")
    response = html_response(conn, 200)

    assert response =~ "Điện thoại nổi bật nhất"
    assert response =~ "Nhà thông minh"
    assert response =~ "Phụ kiện nổi bật"
    assert response =~ "Sản phẩm trong cửa hàng"
    assert response =~ product.product_name
    assert response =~ "Quản lý sản phẩm"
  end

  test "GET / shows an empty storefront section when there are no products", %{conn: conn} do
    %{conn: conn} = register_and_log_in_user(%{conn: conn})
    conn = get(conn, ~p"/")
    response = html_response(conn, 200)
    refute response =~ "Sản phẩm trong cửa hàng"
  end
end
