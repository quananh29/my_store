defmodule MyStore.InventoryTest do
  use MyStore.DataCase

  alias MyStore.Catalog
  alias MyStore.Inventory
  alias MyStore.Inventory.StockMovement

  describe "stock adjustments" do
    test "import increases stock and records a movement" do
      product = product_fixture(%{stock_quantity: 10})

      assert {:ok, %{product: updated, movement: movement}} =
               Inventory.adjust_stock(product, %{
                 "reason" => "import",
                 "quantity" => "5",
                 "note" => "  Nhập lô hàng mới  "
               })

      assert updated.stock_quantity == 15
      assert Catalog.get_product!(product.id).stock_quantity == 15
      assert movement.reason == "import"
      assert movement.quantity_change == 5
      assert movement.product_id == product.id
      assert movement.note == "Nhập lô hàng mới"
    end

    test "export decreases stock and records a negative movement" do
      product = product_fixture(%{stock_quantity: 10})

      assert {:ok, %{product: updated, movement: movement}} =
               Inventory.adjust_stock(product, %{
                 "reason" => "export",
                 "quantity" => "4",
                 "note" => "Xuất hàng lỗi"
               })

      assert updated.stock_quantity == 6
      assert movement.reason == "export"
      assert movement.quantity_change == -4
      assert movement.note == "Xuất hàng lỗi"
    end

    test "export cannot reduce stock below zero" do
      product = product_fixture(%{stock_quantity: 3})

      assert {:error, {:insufficient_stock, 3}} =
               Inventory.adjust_stock(product, %{"reason" => "export", "quantity" => "5"})

      assert Catalog.get_product!(product.id).stock_quantity == 3
      assert Repo.aggregate(StockMovement, :count) == 0
    end

    test "correction sets absolute stock quantity and records the delta" do
      product = product_fixture(%{stock_quantity: 10})

      assert {:ok, %{product: corrected_down, movement: down_movement}} =
               Inventory.adjust_stock(product, %{
                 "reason" => "correction",
                 "quantity" => "7",
                 "note" => "Kiểm kê thiếu 3"
               })

      assert corrected_down.stock_quantity == 7
      assert down_movement.quantity_change == -3

      assert {:ok, %{product: corrected_up, movement: up_movement}} =
               Inventory.adjust_stock(corrected_down, %{
                 "reason" => "correction",
                 "quantity" => "12",
                 "note" => ""
               })

      assert corrected_up.stock_quantity == 12
      assert up_movement.quantity_change == 5
      assert up_movement.note == nil
    end

    test "correction can set stock to zero" do
      product = product_fixture(%{stock_quantity: 4})

      assert {:ok, %{product: updated, movement: movement}} =
               Inventory.adjust_stock(product, %{"reason" => "correction", "quantity" => "0"})

      assert updated.stock_quantity == 0
      assert movement.quantity_change == -4
    end

    test "validates adjustment data" do
      product = product_fixture(%{stock_quantity: 10})

      assert {:error, {:invalid_adjustment, blank}} =
               Inventory.adjust_stock(product, %{"reason" => "import", "quantity" => ""})

      assert "không được để trống" in errors_on(blank).quantity

      assert {:error, {:invalid_adjustment, zero}} =
               Inventory.adjust_stock(product, %{"reason" => "import", "quantity" => "0"})

      assert "phải lớn hơn 0" in errors_on(zero).quantity

      assert {:error, {:invalid_adjustment, negative}} =
               Inventory.adjust_stock(product, %{"reason" => "correction", "quantity" => "-2"})

      assert "phải lớn hơn hoặc bằng 0" in errors_on(negative).quantity

      assert {:error, {:invalid_adjustment, bad_reason}} =
               Inventory.adjust_stock(product, %{"reason" => "stolen", "quantity" => "1"})

      assert "không hợp lệ" in errors_on(bad_reason).reason

      assert {:error, {:invalid_adjustment, long_note}} =
               Inventory.adjust_stock(product, %{
                 "reason" => "import",
                 "quantity" => "1",
                 "note" => String.duplicate("x", 501)
               })

      assert "quá dài" in errors_on(long_note).note

      assert Catalog.get_product!(product.id).stock_quantity == 10
      assert Repo.aggregate(StockMovement, :count) == 0
    end

    test "change_adjustment/1 builds a changeset for the form" do
      changeset = Inventory.change_adjustment(%{})
      assert %Ecto.Changeset{} = changeset
      assert changeset.valid? == false
    end
  end

  describe "inventory browsing and summaries" do
    test "low stock and out of stock helpers use the threshold" do
      assert Inventory.low_stock_threshold() == 5
      assert Inventory.low_stock?(5)
      assert Inventory.low_stock?(1)
      refute Inventory.low_stock?(0)
      refute Inventory.low_stock?(6)
      refute Inventory.low_stock?(nil)

      assert Inventory.out_of_stock?(0)
      assert Inventory.out_of_stock?(-1)
      refute Inventory.out_of_stock?(1)
      refute Inventory.out_of_stock?(nil)

      assert Inventory.stock_alert_label(0) == "Hết hàng"
      assert Inventory.stock_alert_label(3) == "Sắp hết hàng"
      assert Inventory.stock_alert_label(10) == nil
      assert Inventory.stock_alert_label(nil) == nil
    end

    test "list_inventory/1 searches, filters and sorts by stock quantity" do
      low = product_fixture(%{product_name: "Low Stock Phone", sku: "LOW-1", stock_quantity: 3})
      out = product_fixture(%{product_name: "Out Stock Phone", sku: "OUT-1", stock_quantity: 0})
      normal = product_fixture(%{product_name: "Normal Phone", sku: "NRM-1", stock_quantity: 20})

      all = Inventory.list_inventory(%{})
      assert Enum.map(all.products, & &1.id) == [out.id, low.id, normal.id]
      assert all.filters == %{"q" => "", "stock" => ""}

      low_result = Inventory.list_inventory(%{"stock" => "low"})
      assert Enum.map(low_result.products, & &1.id) == [low.id]

      out_result = Inventory.list_inventory(%{"stock" => "out"})
      assert Enum.map(out_result.products, & &1.id) == [out.id]

      search_name = Inventory.list_inventory(%{"q" => "normal"})
      assert Enum.map(search_name.products, & &1.id) == [normal.id]

      search_sku = Inventory.list_inventory(%{"q" => "low-1"})
      assert Enum.map(search_sku.products, & &1.id) == [low.id]

      wildcard = Inventory.list_inventory(%{"q" => "%"})
      assert wildcard.products == []

      invalid_filter = Inventory.list_inventory(%{"stock" => "unknown"})
      assert invalid_filter.filters["stock"] == ""
      assert length(invalid_filter.products) == 3
    end

    test "summary/0 aggregates totals, low stock and out of stock counts" do
      product_fixture(%{stock_quantity: 0})
      product_fixture(%{stock_quantity: 2})
      product_fixture(%{stock_quantity: 5})
      product_fixture(%{stock_quantity: 10})

      assert Inventory.summary() == %{
               total_products: 4,
               total_units: 17,
               low_stock_count: 2,
               out_of_stock_count: 1
             }
    end

    test "recent_movements/1 and movements_for_product/2 preload related records" do
      first = product_fixture(%{product_name: "Movement A", stock_quantity: 10})
      second = product_fixture(%{product_name: "Movement B", stock_quantity: 10})

      assert {:ok, %{movement: first_movement}} =
               Inventory.adjust_stock(first, %{"reason" => "import", "quantity" => "2"})

      assert {:ok, %{movement: second_movement}} =
               Inventory.adjust_stock(second, %{"reason" => "export", "quantity" => "1"})

      assert {:ok, %{movement: latest}} =
               Inventory.adjust_stock(first, %{"reason" => "correction", "quantity" => "20"})

      recent = Inventory.recent_movements(2)
      assert Enum.map(recent, & &1.id) == [latest.id, second_movement.id]
      assert Enum.all?(recent, &(&1.product != nil))

      first_history = Inventory.movements_for_product(first.id)
      assert Enum.map(first_history, & &1.id) == [latest.id, first_movement.id]
      assert Inventory.movements_for_product("bad") == []
    end
  end
end
