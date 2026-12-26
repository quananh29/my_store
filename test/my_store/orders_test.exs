defmodule MyStore.OrdersTest do
  use MyStore.DataCase

  alias MyStore.Catalog
  alias MyStore.Orders
  alias MyStore.Orders.{Order, OrderItem}
  alias MyStore.Repo

  @valid_attrs %{
    "customer_name" => "Nguyễn Văn A",
    "customer_email" => "customer@example.com",
    "customer_phone" => "0901234567",
    "shipping_address" => "123 Đường Lê Lợi, Quận 1, TP.HCM",
    "note" => "Giao giờ hành chính",
    "payment_method" => "cod"
  }

  describe "place_order/3" do
    test "creates an order with item snapshots, totals and decrements stock" do
      first = product_fixture(%{product_name: "Phone A", price: "1000000", stock_quantity: 5})
      second = product_fixture(%{product_name: "Cable B", price: "200000", stock_quantity: 3})

      cart = %{to_string(first.id) => 2, to_string(second.id) => 1}

      assert {:ok, %Order{} = order} = Orders.place_order(cart, @valid_attrs)

      assert order.status == "pending"
      assert order.payment_method == "cod"
      assert order.customer_name == "Nguyễn Văn A"
      assert order.user_id == nil
      assert Regex.match?(~r/^MS\d{6}-[0-9A-F]{6}$/, order.order_code)
      assert Decimal.equal?(order.subtotal, Decimal.new("2200000"))
      assert Decimal.equal?(order.shipping_fee, Decimal.new("0"))
      assert Decimal.equal?(order.total, Decimal.new("2200000"))

      assert length(order.items) == 2

      first_item = Enum.find(order.items, &(&1.product_id == first.id))
      assert first_item.product_name == "Phone A"
      assert first_item.quantity == 2
      assert Decimal.equal?(first_item.unit_price, Decimal.new("1000000.00"))
      assert Decimal.equal?(first_item.subtotal, Decimal.new("2000000.00"))

      second_item = Enum.find(order.items, &(&1.product_id == second.id))
      assert second_item.product_name == "Cable B"
      assert second_item.quantity == 1
      assert Decimal.equal?(second_item.subtotal, Decimal.new("200000"))

      assert Catalog.get_product!(first.id).stock_quantity == 3
      assert Catalog.get_product!(second.id).stock_quantity == 2
      assert Repo.aggregate(Order, :count) == 1
      assert Repo.aggregate(OrderItem, :count) == 2
    end

    test "associates the order with a logged-in user" do
      user = user_fixture()
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      assert {:ok, order} = Orders.place_order(cart, @valid_attrs, user_id: user.id)
      assert order.user_id == user.id
    end

    test "normalizes the customer email" do
      product = product_fixture(%{stock_quantity: 5})
      attrs = Map.put(@valid_attrs, "customer_email", "  Customer@Example.COM ")

      assert {:ok, order} = Orders.place_order(%{to_string(product.id) => 1}, attrs)
      assert order.customer_email == "customer@example.com"
    end

    test "keeps item snapshots even if the product changes later" do
      product = product_fixture(%{product_name: "Original Name", price: "1000000"})
      assert {:ok, order} = Orders.place_order(%{to_string(product.id) => 1}, @valid_attrs)

      current = Catalog.get_product!(product.id)

      assert {:ok, _} =
               Catalog.update_product(current, %{
                 product_name: "Renamed Product",
                 price: "5000000"
               })

      reloaded = Orders.get_order!(order.id)
      assert [item] = reloaded.items
      assert item.product_name == "Original Name"
      assert Decimal.equal?(item.unit_price, Decimal.new("1000000.00"))
    end

    test "returns empty_cart for an empty cart" do
      assert {:error, :empty_cart} = Orders.place_order(%{}, @valid_attrs)
      assert Repo.aggregate(Order, :count) == 0
    end

    test "returns validation errors for invalid customer information" do
      product = product_fixture(%{stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      attrs = %{
        "customer_name" => "",
        "customer_email" => "not-an-email",
        "customer_phone" => "abc",
        "shipping_address" => "abc",
        "payment_method" => "voucher"
      }

      assert {:error, {:invalid_order, changeset}} = Orders.place_order(cart, attrs)
      errors = errors_on(changeset)

      assert "không được để trống" in errors.customer_name
      assert "không đúng định dạng" in errors.customer_email
      assert "không hợp lệ" in errors.customer_phone
      assert "quá ngắn" in errors.customer_phone
      assert "quá ngắn" in errors.shipping_address
      assert "không được hỗ trợ" in errors.payment_method

      assert Repo.aggregate(Order, :count) == 0
      assert Catalog.get_product!(product.id).stock_quantity == 5
    end

    test "rejects unavailable products and keeps stock unchanged" do
      product =
        product_fixture(%{
          product_name: "Sold out Phone",
          stock_status: 1,
          stock_quantity: 3
        })

      assert {:error, {:invalid_cart, {:unavailable_product, "Sold out Phone"}}} =
               Orders.place_order(%{to_string(product.id) => 1}, @valid_attrs)

      assert Repo.aggregate(Order, :count) == 0
      assert Catalog.get_product!(product.id).stock_quantity == 3
    end

    test "rejects quantities above stock_quantity" do
      product = product_fixture(%{product_name: "Low stock Phone", stock_quantity: 2})

      assert {:error, {:invalid_cart, {:insufficient_stock, "Low stock Phone", 2}}} =
               Orders.place_order(%{to_string(product.id) => 3}, @valid_attrs)

      assert Repo.aggregate(Order, :count) == 0
      assert Catalog.get_product!(product.id).stock_quantity == 2
    end

    test "rejects missing products in the cart" do
      assert {:error, {:invalid_cart, :product_not_found}} =
               Orders.place_order(%{"999999" => 1}, @valid_attrs)

      assert Repo.aggregate(Order, :count) == 0
    end

    test "rolls back the whole order if one item is out of stock" do
      available = product_fixture(%{stock_quantity: 5})
      low_stock = product_fixture(%{product_name: "Last item", stock_quantity: 1})

      cart = %{to_string(available.id) => 2, to_string(low_stock.id) => 2}

      assert {:error, {:invalid_cart, {:insufficient_stock, "Last item", 1}}} =
               Orders.place_order(cart, @valid_attrs)

      assert Repo.aggregate(Order, :count) == 0
      assert Repo.aggregate(OrderItem, :count) == 0
      assert Catalog.get_product!(available.id).stock_quantity == 5
      assert Catalog.get_product!(low_stock.id).stock_quantity == 1
    end
  end

  describe "querying orders" do
    test "get_order!/1 preloads items and get_order_by_code/1 finds by code" do
      product = product_fixture(%{stock_quantity: 5})
      assert {:ok, order} = Orders.place_order(%{to_string(product.id) => 1}, @valid_attrs)

      fetched = Orders.get_order!(order.id)
      assert fetched.id == order.id
      assert length(fetched.items) == 1

      by_code = Orders.get_order_by_code("  #{order.order_code}  ")
      assert by_code.id == order.id
      assert length(by_code.items) == 1
      assert Orders.get_order_by_code(String.downcase(order.order_code)).id == order.id

      assert Orders.get_order_by_code("MISSING") == nil
      assert Orders.get_order_by_code(nil) == nil
    end

    test "change_order/2 returns a checkout changeset and status labels exist" do
      changeset = Orders.change_order(%Order{})
      assert %Ecto.Changeset{} = changeset
      assert changeset.errors[:customer_name]

      assert Order.status_label("pending") == "Chờ xác nhận"
      assert Order.status_label("confirmed") == "Đã xác nhận"
      assert Order.status_label("shipping") == "Đang giao hàng"
      assert Order.status_label("completed") == "Hoàn thành"
      assert Order.status_label("cancelled") == "Đã huỷ"
      assert Order.status_label("other") == "other"
      assert Order.payment_method_label("cod") == "Thanh toán khi nhận hàng (COD)"
      assert Order.payment_method_label("other") == "other"
    end
  end
end
