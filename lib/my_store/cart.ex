defmodule MyStore.Cart do
  @moduledoc """
  Shopping cart domain logic.

  The cart is stored in the session as a map of product ids (strings) to
  quantities. Product details and prices are always loaded fresh from the
  database when rendering the cart.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Catalog.Product

  @max_quantity 99

  def max_quantity, do: @max_quantity

  @doc """
  Adds a product to the cart. Accumulates quantity when the product is
  already in the cart.
  """
  def add_item(cart, %Product{} = product, quantity \\ 1) do
    cart = normalize_cart(cart)

    with {:ok, quantity} <- cast_quantity(quantity) do
      product_id = to_string(product.id)
      new_quantity = Map.get(cart, product_id, 0) + quantity

      cond do
        new_quantity > @max_quantity ->
          {:error, :max_quantity_exceeded}

        product.stock_status != 0 or product.stock_quantity <= 0 ->
          {:error, :out_of_stock}

        product.stock_quantity < new_quantity ->
          {:error, :insufficient_stock}

        true ->
          {:ok, Map.put(cart, product_id, new_quantity)}
      end
    end
  end

  @doc """
  Sets the quantity for an existing cart item.
  """
  def update_item(cart, product_id, quantity) do
    cart = normalize_cart(cart)
    product_id = to_string(product_id)

    with {:ok, quantity} <- cast_quantity(quantity) do
      if Map.has_key?(cart, product_id) do
        {:ok, Map.put(cart, product_id, quantity)}
      else
        {:error, :not_found}
      end
    end
  end

  def remove_item(cart, product_id) do
    cart |> normalize_cart() |> Map.delete(to_string(product_id))
  end

  def clear(_cart), do: %{}

  def total_item_count(cart) do
    cart
    |> normalize_cart()
    |> Enum.reduce(0, fn {_product_id, quantity}, total -> total + quantity end)
  end

  def normalize_cart(cart) when is_map(cart) do
    Enum.reduce(cart, %{}, fn
      {product_id, quantity}, acc
      when is_integer(quantity) and quantity > 0 and quantity <= @max_quantity ->
        Map.put(acc, to_string(product_id), quantity)

      _other, acc ->
        acc
    end)
  end

  def normalize_cart(_cart), do: %{}

  @doc """
  Loads fresh product data for the cart and computes totals.

  Returns a map with:
    * `:items` - list of `%{product, quantity, unit_price, subtotal, available?}`
    * `:total_quantity` - total number of units
    * `:subtotal` - `Decimal` sum of line subtotals
    * `:unavailable_count` - number of items whose product is not in stock
  """
  def details(cart) do
    cart = normalize_cart(cart)
    product_ids = parse_product_ids(Map.keys(cart))

    products_by_id =
      Repo.all(from p in Product, where: p.id in ^product_ids)
      |> Map.new(fn product -> {to_string(product.id), product} end)

    items =
      cart
      |> Enum.map(fn {product_id, quantity} ->
        case Map.get(products_by_id, product_id) do
          nil ->
            nil

          product ->
            unit_price = product.price

            %{
              product: product,
              quantity: quantity,
              unit_price: unit_price,
              subtotal: Decimal.mult(unit_price, Decimal.new(quantity)),
              available?: product.stock_status == 0 and product.stock_quantity >= quantity
            }
        end
      end)
      |> Enum.reject(&is_nil/1)
      |> Enum.sort_by(& &1.product.id)

    total_quantity = Enum.reduce(items, 0, fn item, total -> total + item.quantity end)

    subtotal =
      Enum.reduce(items, Decimal.new(0), fn item, total ->
        Decimal.add(total, item.subtotal)
      end)

    %{
      items: items,
      total_quantity: total_quantity,
      subtotal: subtotal,
      unavailable_count: Enum.count(items, &(not &1.available?))
    }
  end

  defp cast_quantity(quantity) when is_integer(quantity) do
    if quantity >= 1 and quantity <= @max_quantity do
      {:ok, quantity}
    else
      {:error, :invalid_quantity}
    end
  end

  defp cast_quantity(quantity) when is_binary(quantity) do
    case Integer.parse(String.trim(quantity)) do
      {integer, ""} -> cast_quantity(integer)
      _ -> {:error, :invalid_quantity}
    end
  end

  defp cast_quantity(_quantity), do: {:error, :invalid_quantity}

  defp parse_product_ids(ids) do
    ids
    |> Enum.map(fn id ->
      case Integer.parse(id) do
        {integer, ""} -> integer
        _ -> nil
      end
    end)
    |> Enum.reject(&is_nil/1)
  end
end
