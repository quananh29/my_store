defmodule MyStore.OrdersTest do
  use MyStore.DataCase

  alias MyStore.Catalog
  alias MyStore.Inventory.StockMovement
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

  defp place_order_with(product, quantity, attrs \\ @valid_attrs, opts \\ []) do
    assert {:ok, order} =
             Orders.place_order(%{to_string(product.id) => quantity}, attrs, opts)

    order
  end

  describe "place_order/3" do
    test "creates an order with item snapshots, totals and decrements stock" do
      first = product_fixture(%{product_name: "Phone A", price: "1000000", stock_quantity: 5})
      second = product_fixture(%{product_name: "Cable B", price: "200000", stock_quantity: 3})

      cart = %{to_string(first.id) => 2, to_string(second.id) => 1}

      assert {:ok, %Order{} = order} = Orders.place_order(cart, @valid_attrs)

      assert order.status == "pending"
      assert order.payment_method == "cod"
      assert order.shipping_method == "standard"
      assert order.customer_name == "Nguyễn Văn A"
      assert order.user_id == nil
      assert Regex.match?(~r/^MS\d{6}-[0-9A-F]{6}$/, order.order_code)
      assert Decimal.equal?(order.subtotal, Decimal.new("2200000"))
      assert Decimal.equal?(order.shipping_fee, Decimal.new("30000"))
      assert Decimal.equal?(order.total, Decimal.new("2230000"))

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

    test "stores express delivery method, flat fee and snapshot fields on the order" do
      product = product_fixture(%{price: "1000000", stock_quantity: 5})
      attrs = Map.put(@valid_attrs, "shipping_method", "express")

      assert {:ok, order} = Orders.place_order(%{to_string(product.id) => 1}, attrs)

      assert order.shipping_method == "express"
      assert order.customer_name == "Nguyễn Văn A"
      assert order.shipping_address == "123 Đường Lê Lợi, Quận 1, TP.HCM"
      assert Decimal.equal?(order.subtotal, Decimal.new("1000000"))
      assert Decimal.equal?(order.shipping_fee, Decimal.new("60000"))
      assert Decimal.equal?(order.total, Decimal.new("1060000"))
    end

    test "rejects unsupported delivery methods" do
      product = product_fixture(%{stock_quantity: 5})
      attrs = Map.put(@valid_attrs, "shipping_method", "drone")

      assert {:error, {:invalid_order, changeset}} =
               Orders.place_order(%{to_string(product.id) => 1}, attrs)

      assert "không được hỗ trợ" in errors_on(changeset).shipping_method
      assert Repo.aggregate(Order, :count) == 0
      assert Catalog.get_product!(product.id).stock_quantity == 5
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
      assert Order.shipping_method_label("standard") == "Giao hàng tiêu chuẩn"
      assert Order.shipping_method_label("express") == "Giao hàng nhanh"
      assert Order.shipping_method_label("other") == "other"
    end
  end

  describe "admin order listing" do
    test "list_orders/1 returns orders newest first with preloaded items and pagination info" do
      product = product_fixture(%{price: "1000000", stock_quantity: 10})

      first =
        place_order_with(product, 1, Map.put(@valid_attrs, "customer_name", "Alice Nguyen"))

      second =
        place_order_with(product, 2, Map.put(@valid_attrs, "customer_name", "Bob Tran"))

      result = Orders.list_orders(%{})

      assert result.total == 2
      assert result.page == 1
      assert result.per_page == 10
      assert result.total_pages == 1
      assert result.filters == %{"q" => "", "status" => ""}
      assert Enum.map(result.orders, & &1.id) == [second.id, first.id]
      assert Enum.all?(result.orders, fn order -> is_list(order.items) end)
    end

    test "list_orders/1 searches by order code, customer name, email and phone case-insensitively" do
      product = product_fixture(%{stock_quantity: 20})

      alice =
        place_order_with(product, 1, %{
          @valid_attrs
          | "customer_name" => "Alice Nguyen",
            "customer_email" => "alice@example.com",
            "customer_phone" => "0901111111"
        })

      bob =
        place_order_with(product, 1, %{
          @valid_attrs
          | "customer_name" => "Bob Tran",
            "customer_email" => "bob@example.com",
            "customer_phone" => "0902222222"
        })

      code_fragment = alice.order_code |> String.slice(-6, 6) |> String.downcase()
      assert Enum.map(Orders.list_orders(%{"q" => code_fragment}).orders, & &1.id) == [alice.id]

      assert Enum.map(Orders.list_orders(%{"q" => "ALICE"}).orders, & &1.id) == [alice.id]
      assert Enum.map(Orders.list_orders(%{"q" => "bob@example"}).orders, & &1.id) == [bob.id]
      assert Enum.map(Orders.list_orders(%{"q" => "0902222"}).orders, & &1.id) == [bob.id]
      assert Orders.list_orders(%{"q" => "%"}).orders == []
      assert Orders.list_orders(%{"q" => "   bob   "}).filters["q"] == "bob"
    end

    test "list_orders/1 filters by status and ignores invalid status filters" do
      product = product_fixture(%{stock_quantity: 20})
      pending = place_order_with(product, 1)
      confirmed = place_order_with(product, 1)
      assert {:ok, _} = Orders.update_order_status(confirmed, "confirmed")

      confirmed_result = Orders.list_orders(%{"status" => "confirmed"})
      assert confirmed_result.filters["status"] == "confirmed"
      assert Enum.map(confirmed_result.orders, & &1.id) == [confirmed.id]

      pending_result = Orders.list_orders(%{"status" => "PENDING"})
      assert pending_result.filters["status"] == "pending"
      assert Enum.map(pending_result.orders, & &1.id) == [pending.id]

      all_result = Orders.list_orders(%{"status" => "not-a-status"})
      assert all_result.filters["status"] == ""
      assert all_result.total == 2
    end

    test "list_orders/1 paginates ten per page and clamps out-of-range pages" do
      product = product_fixture(%{stock_quantity: 50})

      for _ <- 1..11 do
        place_order_with(product, 1)
      end

      first_page = Orders.list_orders(%{})
      assert length(first_page.orders) == 10
      assert first_page.total == 11
      assert first_page.total_pages == 2
      assert first_page.page == 1

      second_page = Orders.list_orders(%{"page" => "2"})
      assert length(second_page.orders) == 1
      assert second_page.page == 2

      clamped = Orders.list_orders(%{"page" => "99"})
      assert clamped.page == 2
      assert length(clamped.orders) == 1

      invalid_page = Orders.list_orders(%{"page" => "abc"})
      assert invalid_page.page == 1
    end

    test "status_counts/0 and total_order_count/0 aggregate orders by status" do
      product = product_fixture(%{stock_quantity: 20})
      first = place_order_with(product, 1)
      second = place_order_with(product, 1)
      _third = place_order_with(product, 1)
      _fourth = place_order_with(product, 1)

      assert {:ok, _} = Orders.update_order_status(first, "confirmed")
      assert {:ok, _} = Orders.update_order_status(second, "cancelled")

      assert Orders.status_counts() == %{"pending" => 2, "confirmed" => 1, "cancelled" => 1}
      assert Orders.total_order_count() == 4
    end
  end

  describe "order status rules and updates" do
    test "status options and allowed transitions" do
      assert Order.status_options() == [
               {"Chờ xác nhận", "pending"},
               {"Đã xác nhận", "confirmed"},
               {"Đang giao hàng", "shipping"},
               {"Hoàn thành", "completed"},
               {"Đã huỷ", "cancelled"}
             ]

      assert Order.allowed_next_statuses("pending") == ["confirmed", "cancelled"]
      assert Order.allowed_next_statuses("confirmed") == ["shipping", "cancelled"]
      assert Order.allowed_next_statuses("shipping") == ["completed", "cancelled"]
      assert Order.allowed_next_statuses("completed") == []
      assert Order.allowed_next_statuses("cancelled") == []
      assert Order.allowed_next_statuses("unknown") == []

      assert Order.selectable_statuses("pending") == ["pending", "confirmed", "cancelled"]
      assert Order.selectable_statuses("completed") == ["completed"]
      assert Order.selectable_statuses("cancelled") == ["cancelled"]

      assert Order.transition_allowed?("pending", "confirmed")
      assert Order.transition_allowed?("pending", "pending")
      refute Order.transition_allowed?("pending", "completed")
      refute Order.transition_allowed?("completed", "cancelled")
      refute Order.transition_allowed?("cancelled", "pending")
      refute Order.transition_allowed?("unknown", "pending")
    end

    test "status_changeset/2 validates presence and inclusion" do
      order = %Order{status: "pending"}

      valid = Order.status_changeset(order, %{"status" => "confirmed"})
      assert valid.valid?
      assert Ecto.Changeset.get_change(valid, :status) == "confirmed"

      blank = Order.status_changeset(order, %{"status" => ""})
      blank_messages = blank.errors |> Keyword.get_values(:status) |> Enum.map(&elem(&1, 0))
      assert "không được để trống" in blank_messages
      assert "không hợp lệ" in blank_messages

      invalid = Order.status_changeset(order, %{"status" => "refunded"})
      assert {"không hợp lệ", _} = invalid.errors[:status]

      assert %Ecto.Changeset{} = Orders.change_order_status(order)
      assert Orders.change_order_status(order, %{"status" => "confirmed"}).valid?
    end

    test "update_order_status/2 follows the workflow from pending to completed" do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order_with(product, 2)
      assert Catalog.get_product!(product.id).stock_quantity == 3

      assert {:ok, confirmed} = Orders.update_order_status(order, "confirmed")
      assert confirmed.status == "confirmed"
      assert length(confirmed.items) == 1
      assert Catalog.get_product!(product.id).stock_quantity == 3

      assert {:ok, shipping} = Orders.update_order_status(confirmed, " shipping ")
      assert shipping.status == "shipping"

      assert {:ok, completed} = Orders.update_order_status(shipping, "completed")
      assert completed.status == "completed"

      assert {:error, {:invalid_transition, "completed", "cancelled"}} =
               Orders.update_order_status(completed, "cancelled")

      assert Orders.get_order!(order.id).status == "completed"
      assert Catalog.get_product!(product.id).stock_quantity == 3
    end

    test "update_order_status/2 rejects skipping steps and invalid statuses" do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order_with(product, 1)

      assert {:error, {:invalid_transition, "pending", "completed"}} =
               Orders.update_order_status(order, "completed")

      assert {:error, {:invalid_status, changeset}} =
               Orders.update_order_status(order, "refunded")

      assert changeset.action == :update
      assert {"không hợp lệ", _} = changeset.errors[:status]

      assert {:error, {:invalid_status, _changeset}} =
               Orders.update_order_status(order, "")

      assert Orders.get_order!(order.id).status == "pending"
      assert Catalog.get_product!(product.id).stock_quantity == 4
    end

    test "cancelling an order restores stock for all items and is idempotent" do
      first_product = product_fixture(%{product_name: "Restore A", stock_quantity: 5})
      second_product = product_fixture(%{product_name: "Restore B", stock_quantity: 4})

      assert {:ok, order} =
               Orders.place_order(
                 %{
                   to_string(first_product.id) => 2,
                   to_string(second_product.id) => 3
                 },
                 @valid_attrs
               )

      assert Catalog.get_product!(first_product.id).stock_quantity == 3
      assert Catalog.get_product!(second_product.id).stock_quantity == 1

      assert {:ok, cancelled} = Orders.update_order_status(order, "cancelled")
      assert cancelled.status == "cancelled"
      assert Catalog.get_product!(first_product.id).stock_quantity == 5
      assert Catalog.get_product!(second_product.id).stock_quantity == 4

      assert {:ok, cancelled_again} = Orders.update_order_status(cancelled, "cancelled")
      assert cancelled_again.status == "cancelled"
      assert Catalog.get_product!(first_product.id).stock_quantity == 5
      assert Catalog.get_product!(second_product.id).stock_quantity == 4

      assert {:error, {:invalid_transition, "cancelled", "confirmed"}} =
               Orders.update_order_status(cancelled, "confirmed")
    end

    test "cancelling from shipping restores stock and skips deleted products" do
      remaining = product_fixture(%{product_name: "Still exists", stock_quantity: 5})
      deleted = product_fixture(%{product_name: "Deleted later", stock_quantity: 3})

      assert {:ok, order} =
               Orders.place_order(
                 %{to_string(remaining.id) => 2, to_string(deleted.id) => 1},
                 @valid_attrs
               )

      assert {:ok, _} = Orders.update_order_status(order, "confirmed")
      assert {:ok, _} = Orders.update_order_status(order, "shipping")
      assert {:ok, _} = Catalog.delete_product(Catalog.get_product!(deleted.id))

      assert {:ok, cancelled} = Orders.update_order_status(order, "cancelled")
      assert cancelled.status == "cancelled"
      assert Catalog.get_product!(remaining.id).stock_quantity == 5

      deleted_item = Enum.find(cancelled.items, &(&1.product_name == "Deleted later"))
      assert deleted_item
      assert deleted_item.product_id == nil
    end

    test "updating to the same status is a no-op without duplicating stock restore" do
      product = product_fixture(%{stock_quantity: 5})
      order = place_order_with(product, 2)
      assert {:ok, same} = Orders.update_order_status(order, "pending")
      assert same.status == "pending"
      assert Catalog.get_product!(product.id).stock_quantity == 3
    end
  end

  describe "stock movements" do
    test "placing an order records a stock movement per item" do
      first = product_fixture(%{product_name: "Movement Phone", stock_quantity: 10})
      second = product_fixture(%{product_name: "Movement Cable", stock_quantity: 10})

      assert {:ok, order} =
               Orders.place_order(
                 %{to_string(first.id) => 2, to_string(second.id) => 1},
                 @valid_attrs
               )

      movements = Repo.all(from m in StockMovement, order_by: m.id)
      assert length(movements) == 2

      first_movement = Enum.find(movements, &(&1.product_id == first.id))
      assert first_movement.order_id == order.id
      assert first_movement.reason == "order_placed"
      assert first_movement.quantity_change == -2
      assert first_movement.note =~ order.order_code

      second_movement = Enum.find(movements, &(&1.product_id == second.id))
      assert second_movement.order_id == order.id
      assert second_movement.quantity_change == -1
    end

    test "cancelling an order records a restore movement once" do
      product = product_fixture(%{product_name: "Restore Movement", stock_quantity: 10})
      order = place_order_with(product, 3)

      assert {:ok, cancelled} = Orders.update_order_status(order, "cancelled")

      movements =
        Repo.all(from m in StockMovement, where: m.product_id == ^product.id, order_by: m.id)

      assert length(movements) == 2

      restore = Enum.find(movements, &(&1.reason == "order_cancelled"))
      assert restore.order_id == order.id
      assert restore.quantity_change == 3
      assert restore.note =~ order.order_code

      assert {:ok, _same} = Orders.update_order_status(cancelled, "cancelled")

      assert Repo.aggregate(from(m in StockMovement, where: m.product_id == ^product.id), :count) ==
               2
    end

    test "failed order placement records no movement" do
      product = product_fixture(%{stock_quantity: 1})

      assert {:error, {:invalid_cart, {:insufficient_stock, _, 1}}} =
               Orders.place_order(%{to_string(product.id) => 2}, @valid_attrs)

      assert Repo.aggregate(StockMovement, :count) == 0
      assert Catalog.get_product!(product.id).stock_quantity == 1
    end
  end

  describe "customer order history" do
    test "list_user_orders/1 returns only that user's orders newest first with items" do
      alice = user_fixture()
      bob = user_fixture()
      product = product_fixture(%{stock_quantity: 10})

      alice_first =
        place_order_with(product, 1, %{@valid_attrs | "customer_name" => "Alice Order 1"},
          user_id: alice.id
        )

      alice_second =
        place_order_with(product, 1, %{@valid_attrs | "customer_name" => "Alice Order 2"},
          user_id: alice.id
        )

      _bob_order = place_order_with(product, 1, @valid_attrs, user_id: bob.id)
      _guest_order = place_order_with(product, 1, @valid_attrs)

      orders = Orders.list_user_orders(alice.id)
      assert Enum.map(orders, & &1.id) == [alice_second.id, alice_first.id]
      assert Enum.all?(orders, fn order -> order.user_id == alice.id and is_list(order.items) end)
      assert Orders.list_user_orders(999_999) == []
      assert Orders.list_user_orders(nil) == []
    end

    test "get_user_order_by_code/2 returns only the user's own order" do
      alice = user_fixture()
      bob = user_fixture()
      product = product_fixture(%{stock_quantity: 10})

      alice_order = place_order_with(product, 1, @valid_attrs, user_id: alice.id)
      bob_order = place_order_with(product, 1, @valid_attrs, user_id: bob.id)
      guest_order = place_order_with(product, 1, @valid_attrs)

      found = Orders.get_user_order_by_code(alice.id, String.downcase(alice_order.order_code))
      assert found.id == alice_order.id
      assert length(found.items) == 1

      assert Orders.get_user_order_by_code(alice.id, "  #{alice_order.order_code}  ").id ==
               alice_order.id

      assert Orders.get_user_order_by_code(alice.id, bob_order.order_code) == nil
      assert Orders.get_user_order_by_code(alice.id, guest_order.order_code) == nil
      assert Orders.get_user_order_by_code(bob.id, guest_order.order_code) == nil
      assert Orders.get_user_order_by_code(alice.id, "MISSING") == nil
      assert Orders.get_user_order_by_code(nil, alice_order.order_code) == nil
      assert Orders.get_user_order_by_code(alice.id, nil) == nil
    end
  end
end
