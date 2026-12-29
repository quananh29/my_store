defmodule MyStore.CatalogTest do
  use MyStore.DataCase

  alias MyStore.Catalog

  describe "products" do
    alias MyStore.Catalog.Product

    test "list_products/0 returns all products" do
      product = product_fixture()
      assert Enum.map(Catalog.list_products(), & &1.id) == [product.id]
    end

    test "list_recent_products/1 respects the limit and order" do
      first = product_fixture(%{product_name: "Sản phẩm 1"})
      second = product_fixture(%{product_name: "Sản phẩm 2"})

      assert Catalog.list_recent_products(1) |> Enum.map(& &1.id) == [second.id]
      assert Catalog.list_recent_products() |> Enum.map(& &1.id) == [second.id, first.id]
    end

    test "get_product!/1 returns the product with given id" do
      product = product_fixture()
      loaded = Catalog.get_product!(product.id)
      assert loaded.id == product.id
      assert loaded.product_name == product.product_name
      assert Decimal.equal?(loaded.price, product.price)
    end

    test "create_product/1 with valid data creates a product" do
      attrs =
        valid_product_attributes(%{
          product_name: "Sản phẩm mới",
          price: "1234000",
          old_price: "2000000",
          stock_status: 2,
          new_status: 1,
          installment: false
        })

      assert {:ok, %Product{} = product} = Catalog.create_product(attrs)
      assert product.product_name == "Sản phẩm mới"
      assert Decimal.equal?(product.price, Decimal.new("1234000"))
      assert Decimal.equal?(product.old_price, Decimal.new("2000000"))
      assert product.stock_status == 2
      assert product.new_status == 1
      assert product.installment == false
      assert product.ram == 8
      assert product.storage == 256
      assert product.sku == attrs.sku
      assert product.description == "Mô tả sản phẩm mẫu"
      assert product.warranty_months == 12
    end

    test "create_product/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} =
               Catalog.create_product(%{
                 product_name: "",
                 category: 0,
                 brand: 0,
                 price: "-10",
                 old_price: "-5",
                 stock_status: -1,
                 new_status: -1,
                 ram: 0,
                 storage: 0
               })
    end

    test "create_product/1 enforces unique product_name" do
      product = product_fixture(%{product_name: "Trùng tên"})

      assert {:error, changeset} =
               Catalog.create_product(
                 valid_product_attributes(%{product_name: product.product_name})
               )

      assert %{product_name: ["đã tồn tại"]} = errors_on(changeset)
    end

    test "create_product/1 normalizes SKU and enforces uniqueness" do
      attrs =
        valid_product_attributes(%{
          product_name: "SKU Phone",
          sku: "  apl-ip15-256  "
        })

      assert {:ok, %Product{} = product} = Catalog.create_product(attrs)
      assert product.sku == "APL-IP15-256"

      duplicate_attrs =
        valid_product_attributes(%{
          product_name: "Other SKU Phone",
          sku: "APL-IP15-256"
        })

      assert {:error, changeset} = Catalog.create_product(duplicate_attrs)
      assert %{sku: ["đã tồn tại"]} = errors_on(changeset)
    end

    test "create_product/1 validates SKU, warranty and description" do
      attrs =
        valid_product_attributes(%{
          product_name: "Bad Details Phone",
          sku: "bad sku!",
          warranty_months: -1,
          description: String.duplicate("x", 5001)
        })

      assert {:error, changeset} = Catalog.create_product(attrs)
      errors = errors_on(changeset)

      assert "chỉ gồm chữ, số, gạch ngang hoặc gạch dưới" in errors.sku
      assert "phải lớn hơn hoặc bằng 0" in errors.warranty_months
      assert "quá dài" in errors.description

      short_attrs = valid_product_attributes(%{product_name: "Short SKU", sku: "ab"})
      assert {:error, short_changeset} = Catalog.create_product(short_attrs)
      assert "quá ngắn" in errors_on(short_changeset).sku

      blank_sku_attrs = valid_product_attributes(%{product_name: "Blank SKU", sku: ""})

      assert {:error, blank_changeset} = Catalog.create_product(blank_sku_attrs)
      assert "không được để trống" in errors_on(blank_changeset).sku
    end

    test "update_product/2 with valid data updates the product" do
      product = product_fixture()

      assert {:ok, %Product{} = product} =
               Catalog.update_product(product, %{
                 product_name: "Tên đã đổi",
                 price: "500000",
                 stock_status: 1
               })

      assert product.product_name == "Tên đã đổi"
      assert Decimal.equal?(product.price, Decimal.new("500000"))
      assert product.stock_status == 1
    end

    test "update_product/2 with invalid data returns error changeset" do
      product = product_fixture()

      assert {:error, %Ecto.Changeset{}} =
               Catalog.update_product(product, %{product_name: "", price: "-1"})

      loaded = Catalog.get_product!(product.id)
      assert loaded.product_name == product.product_name
      assert Decimal.equal?(loaded.price, product.price)
    end

    test "delete_product/1 deletes the product" do
      product = product_fixture()
      assert {:ok, %Product{}} = Catalog.delete_product(product)
      assert_raise Ecto.NoResultsError, fn -> Catalog.get_product!(product.id) end
    end

    test "change_product/2 returns a changeset" do
      product = product_fixture()
      assert %Ecto.Changeset{} = Catalog.change_product(product)
    end

    test "label helpers fall back to the raw value" do
      assert Product.category_label(1) == "Điện thoại"
      assert Product.category_label(99) == "99"
      assert Product.brand_label(2) == "Samsung"
      assert Product.stock_status_label(0) == "Còn hàng"
      assert Product.new_status_label(1) == "Mới"
      assert Product.category_label(nil) == ""
    end
  end

  describe "storefront browsing" do
    test "search_products/1 filters by case-insensitive name search" do
      phone = product_fixture(%{product_name: "iPhone 15 Pro Max"})
      _tablet = product_fixture(%{product_name: "Samsung Galaxy Tab S9"})

      result = Catalog.search_products(%{"q" => "IPHONE"})
      assert [%{id: id}] = result.products
      assert id == phone.id
      assert result.total == 1
    end

    test "search_products/1 matches SKU" do
      product = product_fixture(%{product_name: "SKU Search Phone", sku: "APL-IP15-256"})
      _other = product_fixture(%{product_name: "Other Search Phone", sku: "SS-S24-512"})

      result = Catalog.search_products(%{"q" => "ip15-256"})
      assert Enum.map(result.products, & &1.id) == [product.id]
    end

    test "search_products/1 escapes SQL LIKE wildcards" do
      product_fixture(%{product_name: "iPhone 15"})
      result = Catalog.search_products(%{"q" => "%"})
      assert result.products == []
      assert result.total == 0
    end

    test "search_products/1 filters by category, brand and price range" do
      cheap_phone =
        product_fixture(%{
          product_name: "Phone cheap",
          category: 1,
          brand: 1,
          price: "500000",
          old_price: "700000"
        })

      mid_phone =
        product_fixture(%{
          product_name: "Phone mid",
          category: 1,
          brand: 2,
          price: "1500000",
          old_price: "2000000"
        })

      premium_accessory =
        product_fixture(%{
          product_name: "Accessory premium",
          category: 3,
          brand: 2,
          price: "1500000",
          old_price: "2000000"
        })

      result =
        Catalog.search_products(%{
          "category" => "1",
          "brand" => "2",
          "min_price" => "1000000",
          "max_price" => "1600000"
        })

      assert Enum.map(result.products, & &1.id) == [mid_phone.id]
      refute Enum.any?(result.products, &(&1.id == cheap_phone.id))
      refute Enum.any?(result.products, &(&1.id == premium_accessory.id))
    end

    test "search_products/1 sorts by price and name" do
      expensive = product_fixture(%{product_name: "Zeta phone", price: "9000000"})
      cheap = product_fixture(%{product_name: "Alpha phone", price: "1000000"})
      middle = product_fixture(%{product_name: "Mid phone", price: "4000000"})

      assert Enum.map(Catalog.search_products(%{"sort" => "price_asc"}).products, & &1.id) == [
               cheap.id,
               middle.id,
               expensive.id
             ]

      assert Enum.map(Catalog.search_products(%{"sort" => "price_desc"}).products, & &1.id) == [
               expensive.id,
               middle.id,
               cheap.id
             ]

      assert Enum.map(Catalog.search_products(%{"sort" => "name_asc"}).products, & &1.id) == [
               cheap.id,
               middle.id,
               expensive.id
             ]
    end

    test "search_products/1 paginates and clamps out-of-range pages" do
      ids =
        for index <- 1..10 do
          product_fixture(%{product_name: "Paginated #{index}"}).id
        end

      first_page = Catalog.search_products(%{})
      assert length(first_page.products) == 9
      assert first_page.total == 10
      assert first_page.total_pages == 2
      assert first_page.page == 1

      second_page = Catalog.search_products(%{"page" => "2"})
      assert length(second_page.products) == 1
      assert second_page.page == 2
      assert List.last(second_page.products).id in ids

      clamped = Catalog.search_products(%{"page" => "99"})
      assert clamped.page == 2
      assert length(clamped.products) == 1
    end

    test "search_products/1 ignores invalid filters and falls back to defaults" do
      _product = product_fixture(%{product_name: "Fallback phone"})

      result =
        Catalog.search_products(%{
          "category" => "abc",
          "brand" => "-3",
          "min_price" => "-10",
          "max_price" => "not-a-number",
          "sort" => "drop table",
          "page" => "-2"
        })

      assert result.page == 1
      assert length(result.products) == 1
      assert result.filters["category"] == ""
      assert result.filters["brand"] == ""
      assert result.filters["min_price"] == ""
      assert result.filters["max_price"] == ""
      assert result.filters["sort"] == "newest"
    end

    test "discounted_products/1 returns only products with lower current price" do
      discounted = product_fixture(%{product_name: "Sale", price: "900000", old_price: "1000000"})

      _regular =
        product_fixture(%{product_name: "Regular", price: "1000000", old_price: "1000000"})

      assert Enum.map(Catalog.discounted_products(5), & &1.id) == [discounted.id]
    end

    test "related_products/2 returns products in the same category except itself" do
      phone = product_fixture(%{product_name: "Phone 1", category: 1})
      related = product_fixture(%{product_name: "Phone 2", category: 1})
      _tablet = product_fixture(%{product_name: "Tablet", category: 2})

      assert Enum.map(Catalog.related_products(phone, 4), & &1.id) == [related.id]
    end

    test "category_counts/0 and brand_counts/0 group products" do
      product_fixture(%{category: 1, brand: 1})
      product_fixture(%{category: 1, brand: 2})
      product_fixture(%{category: 3, brand: 1})

      assert Catalog.category_counts() == %{1 => 2, 3 => 1}
      assert Catalog.brand_counts() == %{1 => 2, 2 => 1}
    end

    test "get_product_by_id!/1 supports malformed ids" do
      product = product_fixture()
      assert Catalog.get_product_by_id!(Integer.to_string(product.id)).id == product.id

      assert_raise Ecto.NoResultsError, fn ->
        Catalog.get_product_by_id!("not-a-number")
      end
    end
  end
end
