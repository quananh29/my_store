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
end
