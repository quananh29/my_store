defmodule MyStore.Orders do
  @moduledoc """
  The Orders context. Handles transactional checkout from a cart into an
  order with item snapshots, stock validation and stock decrement.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Cart
  alias MyStore.Catalog.Product
  alias MyStore.Coupons
  alias MyStore.Inventory.StockMovement
  alias MyStore.Orders.{Order, OrderItem}

  @orders_per_page 10

  @doc """
  Lists orders for the admin area with optional search and status filters.

  Supported params (string or atom keys):
    * `"q"` - case-insensitive search across order code and customer info
    * `"status"` - one of `Order.statuses/0`
    * `"page"` - page number (1-based)
  """
  def list_orders(params \\ %{}) do
    filters = normalize_order_filters(params)
    page = parse_positive_integer(param(params, "page"), 1)

    base_query =
      Order
      |> apply_order_filters(filters)

    total = Repo.aggregate(base_query, :count, :id)
    total_pages = max(ceil(total / @orders_per_page), 1)
    page = page |> max(1) |> min(total_pages)

    orders =
      base_query
      |> order_by([o], desc: o.inserted_at, desc: o.id)
      |> limit(@orders_per_page)
      |> offset(^((page - 1) * @orders_per_page))
      |> preload(:items)
      |> Repo.all()

    %{
      orders: orders,
      page: page,
      per_page: @orders_per_page,
      total: total,
      total_pages: total_pages,
      filters: filters
    }
  end

  def status_counts do
    Repo.all(
      from o in Order,
        group_by: o.status,
        select: {o.status, count(o.id)}
    )
    |> Map.new()
  end

  def total_order_count, do: Repo.aggregate(Order, :count)

  @doc """
  Returns a checkout changeset for the order form.
  """
  def change_order(%Order{} = order, attrs \\ %{}, opts \\ []) do
    Order.checkout_changeset(order, attrs, opts)
  end

  @doc """
  Returns a changeset for changing an order's status.
  """
  def change_order_status(%Order{} = order, attrs \\ %{}) do
    Order.status_changeset(order, attrs)
  end

  @doc """
  Creates an order from the session cart inside a transaction.

  Validates customer details and cart stock availability, snapshots product
  name/price into order items, totals the order and decrements product stock.

  Options:
    * `:user_id` - id of the logged-in customer, when present
    * `:coupon_code` - coupon code stored in the session and applied to the order
  """
  def place_order(cart, attrs, opts \\ []) do
    cart = Cart.normalize_cart(cart)
    user_id = Keyword.get(opts, :user_id)
    coupon_code = Keyword.get(opts, :coupon_code)
    order_changeset = Order.checkout_changeset(%Order{}, attrs, user_id: user_id)
    %{valid?: valid?} = order_changeset

    cond do
      map_size(cart) == 0 ->
        {:error, :empty_cart}

      not valid? ->
        {:error, {:invalid_order, %{order_changeset | action: :insert}}}

      true ->
        do_place_order(cart, order_changeset, coupon_code)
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

  @doc """
  Lists orders belonging to a customer, newest first, with items preloaded.
  """
  def list_user_orders(user_id) when is_integer(user_id) do
    Repo.all(
      from o in Order,
        where: o.user_id == ^user_id,
        order_by: [desc: o.inserted_at, desc: o.id]
    )
    |> Repo.preload(:items)
  end

  def list_user_orders(_user_id), do: []

  @doc """
  Fetches a customer's order by order code. Returns nil when the code does not
  exist or belongs to another user/guest.
  """
  def get_user_order_by_code(user_id, code) when is_integer(user_id) and is_binary(code) do
    normalized_code = code |> String.trim() |> String.upcase()

    case Repo.get_by(Order, user_id: user_id, order_code: normalized_code) do
      nil -> nil
      order -> Repo.preload(order, :items)
    end
  end

  def get_user_order_by_code(_user_id, _code), do: nil

  @doc """
  Updates an order's status following the allowed transition rules.

  Cancelling an order restores the ordered quantities back to product stock.
  The update runs in a transaction with a row lock so cancellation is
  idempotent and stock is never restored twice.
  """
  def update_order_status(%Order{} = order, new_status) do
    new_status = normalize_status_input(new_status)
    changeset = Order.status_changeset(order, %{"status" => new_status})
    %{valid?: valid?} = changeset

    if valid? do
      do_update_order_status(order.id, new_status)
    else
      {:error, {:invalid_status, %{changeset | action: :update}}}
    end
  end

  defp do_update_order_status(order_id, new_status) do
    result =
      Repo.transaction(fn ->
        current =
          Repo.one(
            from o in Order,
              where: o.id == ^order_id,
              lock: "FOR UPDATE"
          )

        case current do
          nil ->
            Repo.rollback(:order_not_found)

          %Order{} = current ->
            cond do
              current.status == new_status ->
                current

              not Order.transition_allowed?(current.status, new_status) ->
                Repo.rollback({:invalid_transition, current.status, new_status})

              true ->
                if new_status == "cancelled" do
                  restore_order_stock(current)
                end

                case current
                     |> Order.status_changeset(%{"status" => new_status})
                     |> Repo.update() do
                  {:ok, updated} -> updated
                  {:error, changeset} -> Repo.rollback({:invalid_status, changeset})
                end
            end
        end
      end)

    case result do
      {:ok, %Order{} = updated} -> {:ok, Repo.preload(updated, :items)}
      {:error, reason} -> {:error, reason}
    end
  end

  defp restore_order_stock(%Order{} = order) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    movements =
      order.id
      |> order_items_for_stock_restore()
      |> Enum.flat_map(fn item ->
        {updated, _rows} =
          Repo.update_all(
            from(p in Product,
              where: p.id == ^item.product_id,
              update: [set: [stock_quantity: p.stock_quantity + ^item.quantity]]
            ),
            []
          )

        if updated == 1 do
          [
            %{
              product_id: item.product_id,
              order_id: order.id,
              quantity_change: item.quantity,
              reason: "order_cancelled",
              note: "Huỷ đơn hàng #{order.order_code}",
              inserted_at: now,
              updated_at: now
            }
          ]
        else
          []
        end
      end)

    if movements != [] do
      Repo.insert_all(StockMovement, movements)
    end

    :ok
  end

  defp order_items_for_stock_restore(order_id) do
    Repo.all(
      from i in OrderItem,
        where: i.order_id == ^order_id and not is_nil(i.product_id),
        select: %{product_id: i.product_id, quantity: i.quantity}
    )
  end

  defp normalize_status_input(value) when is_binary(value) do
    value |> String.trim() |> String.downcase()
  end

  defp normalize_status_input(value) do
    value |> to_string() |> String.trim() |> String.downcase()
  end

  defp do_place_order(cart, order_changeset, coupon_code) do
    result =
      Ecto.Multi.new()
      |> Ecto.Multi.run(:cart_items, fn repo, _changes ->
        validate_cart(repo, cart)
      end)
      |> Ecto.Multi.run(:coupon, fn repo, %{cart_items: items} ->
        apply_coupon(repo, coupon_code, calculate_subtotal(items))
      end)
      |> Ecto.Multi.insert(:order, fn %{cart_items: items, coupon: coupon_info} ->
        subtotal = calculate_subtotal(items)
        shipping_fee = shipping_fee_for(order_changeset)
        discount = if coupon_info, do: coupon_info.discount, else: Decimal.new(0)
        total = subtotal |> Decimal.sub(discount) |> Decimal.add(shipping_fee)

        order_changeset
        |> Ecto.Changeset.put_change(:order_code, generate_order_code())
        |> Ecto.Changeset.put_change(:subtotal, subtotal)
        |> Ecto.Changeset.put_change(:shipping_fee, shipping_fee)
        |> Ecto.Changeset.put_change(:coupon_code, coupon_info && coupon_info.code)
        |> Ecto.Changeset.put_change(:discount_amount, discount)
        |> Ecto.Changeset.put_change(:total, total)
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
      |> Ecto.Multi.run(:decrement_stock, fn repo, %{cart_items: items, order: order} ->
        decrement_stock(repo, items, order)
      end)
      |> Repo.transaction()

    case result do
      {:ok, %{order: order}} ->
        {:ok, Repo.preload(order, :items)}

      {:error, :cart_items, reason, _changes} ->
        {:error, reason}

      {:error, :coupon, reason, _changes} ->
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

  defp decrement_stock(repo, items, %Order{} = order) do
    result =
      Enum.reduce_while(items, {:ok, :decremented}, fn item, {:ok, _acc} ->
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

    with {:ok, :decremented} <- result do
      now = DateTime.utc_now() |> DateTime.truncate(:second)

      movements =
        Enum.map(items, fn item ->
          %{
            product_id: item.product.id,
            order_id: order.id,
            quantity_change: -item.quantity,
            reason: "order_placed",
            note: "Đơn hàng #{order.order_code}",
            inserted_at: now,
            updated_at: now
          }
        end)

      repo.insert_all(StockMovement, movements)
      {:ok, :decremented}
    end
  end

  defp calculate_subtotal(items) do
    Enum.reduce(items, Decimal.new(0), fn item, total ->
      Decimal.add(total, item.subtotal)
    end)
  end

  defp shipping_fee_for(order_changeset) do
    method = Ecto.Changeset.get_field(order_changeset, :shipping_method)
    MyStore.Orders.Delivery.fee(method)
  end

  defp apply_coupon(_repo, code, _subtotal) when code in [nil, ""], do: {:ok, nil}

  defp apply_coupon(repo, code, subtotal) do
    case Coupons.apply_for_order(repo, code, subtotal) do
      {:ok, coupon_info} -> {:ok, coupon_info}
      {:error, reason} -> {:error, {:invalid_coupon, reason}}
    end
  end

  defp apply_order_filters(query, filters) do
    query
    |> filter_order_search(filters["q"])
    |> filter_order_status(filters["status"])
  end

  defp filter_order_search(query, ""), do: query

  defp filter_order_search(query, term) do
    pattern = "%" <> escape_like(term) <> "%"

    where(
      query,
      [o],
      ilike(o.order_code, ^pattern) or
        ilike(o.customer_name, ^pattern) or
        ilike(o.customer_email, ^pattern) or
        ilike(o.customer_phone, ^pattern)
    )
  end

  defp filter_order_status(query, ""), do: query

  defp filter_order_status(query, status) do
    where(query, [o], o.status == ^status)
  end

  defp normalize_order_filters(params) do
    %{
      "q" => (param(params, "q") || "") |> to_string() |> String.trim(),
      "status" => normalize_order_status(param(params, "status"))
    }
  end

  defp normalize_order_status(nil), do: ""

  defp normalize_order_status(value) do
    status = value |> to_string() |> String.trim() |> String.downcase()

    if status in Order.statuses(), do: status, else: ""
  end

  @order_param_atoms %{"q" => :q, "status" => :status, "page" => :page}

  defp param(params, key) when is_map(params) do
    Map.get(params, key) || Map.get(params, Map.get(@order_param_atoms, key))
  end

  defp parse_positive_integer(nil, default), do: default

  defp parse_positive_integer(value, default) do
    case Integer.parse(to_string(value)) do
      {integer, ""} when integer > 0 -> integer
      _ -> default
    end
  end

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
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
