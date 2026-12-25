defmodule MyStore.CartTest do
  use MyStore.DataCase

  alias MyStore.Cart
  alias MyStore.Catalog

  test "add_item/3 adds a product to an empty cart" do
    product = product_fixture()
    assert {:ok, cart} = Cart.add_item(%{}, product)
    assert cart == %{to_string(product.id) => 1}
    assert Cart.total_item_count(cart) == 1
  end

  test "add_item/3 accumulates quantities for the same product" do
    product = product_fixture()
    assert {:ok, cart} = Cart.add_item(%{}, product, 2)
    assert {:ok, cart} = Cart.add_item(cart, product, "3")
    assert cart == %{to_string(product.id) => 5}
    assert Cart.total_item_count(cart) == 5
  end

  test "add_item/3 rejects out-of-stock products" do
    product = product_fixture(%{stock_status: 1})
    assert {:error, :out_of_stock} = Cart.add_item(%{}, product)

    zero_stock = product_fixture(%{stock_quantity: 0})
    assert {:error, :out_of_stock} = Cart.add_item(%{}, zero_stock)
  end

  test "add_item/3 rejects quantities above available stock_quantity" do
    product = product_fixture(%{stock_quantity: 2})

    assert {:error, :insufficient_stock} = Cart.add_item(%{}, product, 3)

    id = to_string(product.id)
    assert {:error, :insufficient_stock} = Cart.add_item(%{id => 2}, product, 1)
    assert {:ok, %{^id => 2}} = Cart.add_item(%{}, product, 2)
  end

  test "add_item/3 validates quantity" do
    product = product_fixture()

    assert {:error, :invalid_quantity} = Cart.add_item(%{}, product, 0)
    assert {:error, :invalid_quantity} = Cart.add_item(%{}, product, -1)
    assert {:error, :invalid_quantity} = Cart.add_item(%{}, product, "abc")
    assert {:error, :invalid_quantity} = Cart.add_item(%{}, product, 100)
    assert {:error, :invalid_quantity} = Cart.add_item(%{}, product, nil)
  end

  test "add_item/3 enforces the maximum quantity per product" do
    product = product_fixture()
    id = to_string(product.id)

    assert {:ok, cart} = Cart.add_item(%{id => 60}, product, 39)
    assert cart[id] == 99
    assert {:error, :max_quantity_exceeded} = Cart.add_item(cart, product, 1)
  end

  test "update_item/3 updates an existing cart item" do
    product = product_fixture()
    id = to_string(product.id)
    cart = %{id => 1}

    assert {:ok, updated} = Cart.update_item(cart, product.id, "4")
    assert updated[id] == 4
  end

  test "update_item/3 validates quantity and membership" do
    product = product_fixture()
    id = to_string(product.id)
    cart = %{id => 1}

    assert {:error, :invalid_quantity} = Cart.update_item(cart, product.id, 0)
    assert {:error, :invalid_quantity} = Cart.update_item(cart, product.id, 100)
    assert {:error, :invalid_quantity} = Cart.update_item(cart, product.id, "bad")
    assert {:error, :not_found} = Cart.update_item(cart, product.id + 999, 2)
  end

  test "remove_item/2 removes an item and ignores unknown products" do
    product = product_fixture()
    id = to_string(product.id)
    cart = %{id => 2}

    assert Cart.remove_item(cart, product.id) == %{}
    assert Cart.remove_item(cart, product.id + 999) == cart
  end

  test "clear/1 empties the cart" do
    product = product_fixture()
    cart = %{to_string(product.id) => 2}
    assert Cart.clear(cart) == %{}
    assert Cart.total_item_count(%{}) == 0
  end

  test "normalize_cart/1 drops invalid entries and stringifies keys" do
    assert Cart.normalize_cart(%{1 => 2, "2" => 1, "bad" => 0, "zero" => 0, "over" => 100}) ==
             %{"1" => 2, "2" => 1}

    assert Cart.normalize_cart(nil) == %{}
    assert Cart.normalize_cart(%{"x" => "2"}) == %{}
  end

  test "details/1 loads products, computes line subtotals and total" do
    product = product_fixture(%{product_name: "Cart Phone", price: "1000000"})
    cart = %{to_string(product.id) => 2}

    details = Cart.details(cart)

    assert details.total_quantity == 2
    assert details.unavailable_count == 0
    assert Decimal.equal?(details.subtotal, Decimal.new("2000000"))
    assert [%{product: loaded, quantity: 2, available?: true, subtotal: subtotal}] = details.items
    assert loaded.id == product.id
    assert loaded.product_name == "Cart Phone"
    assert Decimal.equal?(subtotal, Decimal.new("2000000"))
  end

  test "details/1 marks unavailable products and skips deleted products" do
    available = product_fixture(%{product_name: "Available", price: "500000"})
    unavailable = product_fixture(%{product_name: "Unavailable", stock_status: 1})
    deleted = product_fixture(%{product_name: "Deleted"})

    cart = %{
      to_string(available.id) => 1,
      to_string(unavailable.id) => 2,
      to_string(deleted.id) => 1,
      "999999" => 5
    }

    assert {:ok, _product} = Catalog.delete_product(deleted)

    details = Cart.details(cart)
    assert details.total_quantity == 3
    assert details.unavailable_count == 1

    assert Enum.map(details.items, & &1.product.id) == [available.id, unavailable.id]
    assert Decimal.equal?(details.subtotal, Decimal.new("2500000"))
  end

  test "details/1 marks items unavailable when quantity exceeds stock_quantity" do
    product = product_fixture(%{price: "500000", stock_quantity: 2})
    details = Cart.details(%{to_string(product.id) => 3})

    assert details.unavailable_count == 1
    assert [%{available?: false, quantity: 3}] = details.items
  end
end
