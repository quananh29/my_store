defmodule MyStore.Orders do
  @moduledoc """
  The Orders context. Handles transactional checkout from a cart into an
  order with item snapshots, stock validation and stock decrement.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Cart
  alias MyStore.Catalog.Product
  alias MyStore.Orders.{Order, OrderItem}

  @doc """
  Returns a checkout changeset for the order form.
  """
  def change_order(%Order{} = order, attrs \\ %{}, opts \\ []) do
    Order.checkout_changeset(order, attrs, opts)
  end

  @doc """
  Creates an order from the session cart inside a transaction.

  Validates customer details and cart stock availability, snapshots product
  name/price into order items, totals the order and decrements product stock.

  Options:
    * `:user_id` - id of the logged-in customer, when present
  """
  def place_order(cart, attrs, opts \\ []) do
    cart = Cart.normalize_cart(cart)
    user_id = Keyword.get(opts, :user_id)
    order_changeset = Order.checkout_changeset(%Order{}, attrs, user_id: user_id)
    %{valid?: valid?} = order_changeset

    cond do
      map_size(cart) == 0 ->
        {:error, :empty_cart}

      not valid? ->
        {:error, {:invalid_order, %{order_changeset | action: :insert}}}

      true ->
        do_place_order(cart, order_changeset)
    end
  end

  def get_order!(id) do
    Order
    |> Repo.get!(id)
    |> Repo.preload(:items)
  end

  def get_order_by_code(code) when is_binary(code) do
    normalized_code = code |> String.trim() |> String.upcase()

    case Repo.get_by(Order, order_code: normalized_code) do
      nil -> nil
      order -> Repo.preload(order, :items)
    end
  end

  def get_order_by_code(_code), do: nil

  defp do_place_order(cart, order_changeset) do
    result =
      Ecto.Multi.new()
      |> Ecto.Multi.run(:cart_items, fn repo, _changes ->
        validate_cart(repo, cart)
      end)
      |> Ecto.Multi.insert(:order, fn %{cart_items: items} ->
        subtotal = calculate_subtotal(items)

        order_changeset
        |> Ecto.Changeset.put_change(:order_code, generate_order_code())
        |> Ecto.Changeset.put_change(:subtotal, subtotal)
        |> Ecto.Changeset.put_change(:shipping_fee, Decimal.new(0))
        |> Ecto.Changeset.put_change(:total, subtotal)
      end)
      |> Ecto.Multi.insert_all(:order_items, OrderItem, fn %{order: order, cart_items: items} ->
        now = DateTime.utc_now() |> DateTime.truncate(:second)

        Enum.map(items, fn item ->
          %{
            order_id: order.id,
            product_id: item.product.id,
            product_name: item.product.product_name,
            unit_price: item.unit_price,
            quantity: item.quantity,
            subtotal: item.subtotal,
            inserted_at: now,
            updated_at: now
          }
        end)
      end)
      |> Ecto.Multi.run(:decrement_stock, fn repo, %{cart_items: items} ->
        decrement_stock(repo, items)
      end)
      |> Repo.transaction()

    case result do
      {:ok, %{order: order}} ->
        {:ok, Repo.preload(order, :items)}

      {:error, :cart_items, reason, _changes} ->
        {:error, reason}

      {:error, :decrement_stock, reason, _changes} ->
        {:error, reason}

      {:error, _step, %Ecto.Changeset{} = changeset, _changes} ->
        {:error, {:invalid_order, changeset}}

      {:error, _step, reason, _changes} ->
        {:error, reason}
    end
  end

  defp validate_cart(repo, cart) do
    product_ids = parse_product_ids(Map.keys(cart))

    products =
      repo.all(
        from p in Product,
          where: p.id in ^product_ids,
          order_by: p.id,
          lock: "FOR UPDATE"
      )
      |> Map.new(fn product -> {to_string(product.id), product} end)

    cart
    |> Enum.sort_by(fn {product_id, _quantity} -> product_id end)
    |> Enum.reduce_while({:ok, []}, fn {product_id, quantity}, {:ok, items} ->
      case Map.get(products, product_id) do
        nil ->
          {:halt, {:error, {:invalid_cart, :product_not_found}}}

        product ->
          cond do
            product.stock_status != 0 ->
              {:halt, {:error, {:invalid_cart, {:unavailable_product, product.product_name}}}}

            product.stock_quantity < quantity ->
              {:halt,
               {:error,
                {:invalid_cart,
                 {:insufficient_stock, product.product_name, product.stock_quantity}}}}

            true ->
              subtotal = Decimal.mult(product.price, Decimal.new(quantity))

              item = %{
                product: product,
                quantity: quantity,
                unit_price: product.price,
                subtotal: subtotal
              }

              {:cont, {:ok, [item | items]}}
          end
      end
    end)
    |> case do
      {:ok, items} -> {:ok, Enum.reverse(items)}
      {:error, reason} -> {:error, reason}
    end
  end

  defp decrement_stock(repo, items) do
    items
    |> Enum.reduce_while({:ok, :decremented}, fn item, {:ok, _acc} ->
      {updated, _rows} =
        repo.update_all(
          from(p in Product,
            where: p.id == ^item.product.id and p.stock_quantity >= ^item.quantity,
            update: [set: [stock_quantity: p.stock_quantity - ^item.quantity]]
          ),
          []
        )

      if updated == 1 do
        {:cont, {:ok, :decremented}}
      else
        {:halt, {:error, {:invalid_cart, {:insufficient_stock, item.product.product_name, 0}}}}
      end
    end)
  end

  defp calculate_subtotal(items) do
    Enum.reduce(items, Decimal.new(0), fn item, total ->
      Decimal.add(total, item.subtotal)
    end)
  end

  defp generate_order_code do
    date = Calendar.strftime(DateTime.utc_now(), "%y%m%d")
    suffix = :crypto.strong_rand_bytes(3) |> Base.encode16()
    "MS#{date}-#{suffix}"
  end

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
