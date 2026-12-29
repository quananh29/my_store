defmodule MyStoreWeb.CatalogControllerTest do
  use MyStoreWeb.ConnCase

  describe "GET /catalog" do
    test "renders the public catalog for guests", %{conn: conn} do
      product =
        product_fixture(%{
          product_name: "iPhone 15 Pro Max 256GB",
          price: "29990000",
          old_price: "32990000"
        })

      conn = get(conn, ~p"/catalog")
      response = html_response(conn, 200)

      assert response =~ "Sản phẩm"
      assert response =~ "Tìm thấy"
      assert response =~ product.product_name
      assert response =~ ~p"/products/#{product.id}"
      assert response =~ "29.990.000₫"
      assert response =~ "Danh mục"
    end

    test "filters by search query", %{conn: conn} do
      phone = product_fixture(%{product_name: "iPhone 15 Pro Max"})
      tablet = product_fixture(%{product_name: "Samsung Galaxy Tab S9", category: 2, brand: 2})

      conn = get(conn, ~p"/catalog?q=iphone")
      response = html_response(conn, 200)

      assert response =~ phone.product_name
      refute response =~ tablet.product_name
      assert response =~ "cho từ khoá “iphone”"
    end

    test "filters by category", %{conn: conn} do
      phone = product_fixture(%{product_name: "Điện thoại A", category: 1})
      accessory = product_fixture(%{product_name: "Phụ kiện B", category: 3})

      conn = get(conn, ~p"/catalog?category=3")
      response = html_response(conn, 200)

      refute response =~ phone.product_name
      assert response =~ accessory.product_name
    end

    test "filters by brand and price range", %{conn: conn} do
      cheap_apple =
        product_fixture(%{
          product_name: "Apple giá rẻ",
          brand: 1,
          price: "500000",
          old_price: "600000"
        })

      mid_samsung =
        product_fixture(%{
          product_name: "Samsung tầm trung",
          brand: 2,
          price: "1500000",
          old_price: "1700000"
        })

      conn =
        get(conn, ~p"/catalog?brand=2&min_price=1000000&max_price=2000000")

      response = html_response(conn, 200)

      refute response =~ cheap_apple.product_name
      assert response =~ mid_samsung.product_name
    end

    test "shows an empty state when nothing matches", %{conn: conn} do
      product_fixture(%{product_name: "iPhone 15"})

      conn = get(conn, ~p"/catalog?q=khong-co-san-pham-nay")
      response = html_response(conn, 200)

      assert response =~ "Không tìm thấy sản phẩm phù hợp"
      refute response =~ "iPhone 15"
    end

    test "paginates products nine per page", %{conn: conn} do
      for index <- 1..10 do
        product_fixture(%{
          product_name: "Sản phẩm #{String.pad_leading(to_string(index), 2, "0")}"
        })
      end

      page_one = get(conn, ~p"/catalog")
      page_one_response = html_response(page_one, 200)
      assert card_count(page_one_response) == 9
      assert page_one_response =~ "page=2"
      refute page_one_response =~ "Sản phẩm 01"

      page_two = get(conn, ~p"/catalog?page=2")
      page_two_response = html_response(page_two, 200)
      assert card_count(page_two_response) == 1
      assert page_two_response =~ "Sản phẩm 01"
    end

    test "preserves filters in pagination links", %{conn: conn} do
      for index <- 1..10 do
        product_fixture(%{
          product_name: "Samsung #{String.pad_leading(to_string(index), 2, "0")}",
          brand: 2
        })
      end

      conn = get(conn, ~p"/catalog?brand=2&sort=price_asc")
      response = html_response(conn, 200)
      assert response =~ "brand=2"
      assert response =~ "sort=price_asc"
      assert response =~ "page=2"
    end
  end

  describe "GET /products/:id" do
    test "renders the public product detail page", %{conn: conn} do
      product =
        product_fixture(%{
          product_name: "iPhone 15 Pro Max 256GB",
          sku: "APL-IP15PM-256",
          description: "Mô tả chi tiết iPhone 15 Pro Max với camera tele 5x.",
          warranty_months: 24,
          category: 1,
          brand: 1,
          price: "8000000",
          old_price: "10000000",
          screen_size: ~s(6.7"),
          refresh_rate: "120Hz",
          ram: 8,
          storage: 256,
          stock_status: 0
        })

      related = product_fixture(%{product_name: "iPhone 15 Plus", category: 1})
      unrelated = product_fixture(%{product_name: "Tai nghe Bluetooth", category: 3})

      conn = get(conn, ~p"/products/#{product.id}")
      response = html_response(conn, 200)

      assert response =~ product.product_name
      assert response =~ "Thông số sản phẩm"
      assert response =~ "Mã sản phẩm: APL-IP15PM-256"
      assert response =~ "SKU"
      assert response =~ "Bảo hành"
      assert response =~ "24 tháng"
      assert response =~ "Mô tả sản phẩm"
      assert response =~ "Mô tả chi tiết iPhone 15 Pro Max với camera tele 5x."
      assert response =~ "8.000.000₫"
      assert response =~ "10.000.000₫"
      assert response =~ "-20%"
      assert response =~ "Tiết kiệm 20%"
      assert response =~ "6.7"
      assert response =~ "120Hz"
      assert response =~ "8 GB"
      assert response =~ "256 GB"
      assert response =~ "Còn hàng"
      assert response =~ "Hỗ trợ trả góp 0%"
      assert response =~ "Thêm vào giỏ hàng"
      assert response =~ ~p"/cart/items"
      assert response =~ "Sản phẩm cùng danh mục"
      assert response =~ related.product_name
      refute response =~ unrelated.product_name
    end

    test "shows out of stock status without add-to-cart action", %{conn: conn} do
      product = product_fixture(%{product_name: "Hết hàng", stock_status: 1})
      conn = get(conn, ~p"/products/#{product.id}")
      response = html_response(conn, 200)
      assert response =~ "Hết hàng"
      refute response =~ "Thêm vào giỏ hàng"
    end

    test "returns 404 for a missing product", %{conn: conn} do
      assert_error_sent 404, fn -> get(conn, ~p"/products/999999") end
    end

    test "returns 404 for a malformed product id", %{conn: conn} do
      assert_error_sent 404, fn -> get(conn, ~p"/products/not-a-number") end
    end
  end

  defp card_count(response) do
    Regex.scan(~r/class="tmpl-item-product"/, response) |> length()
  end
end
