defmodule MyStore.Inventory do
  @moduledoc """
  Inventory context: tracks stock quantities, stock adjustments and stock
  movement history for products.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Catalog.Product
  alias MyStore.Inventory.{StockAdjustment, StockMovement}

  @low_stock_threshold 5

  def low_stock_threshold, do: @low_stock_threshold

  def low_stock?(quantity) when is_integer(quantity) do
    quantity > 0 and quantity <= @low_stock_threshold
  end

  def low_stock?(_quantity), do: false

  def out_of_stock?(quantity) when is_integer(quantity), do: quantity <= 0
  def out_of_stock?(_quantity), do: false

  def stock_alert_label(quantity) when is_integer(quantity) do
    cond do
      out_of_stock?(quantity) -> "Hết hàng"
      low_stock?(quantity) -> "Sắp hết hàng"
      true -> nil
    end
  end

  def stock_alert_label(_quantity), do: nil

  def change_adjustment(attrs \\ %{}) do
    StockAdjustment.changeset(attrs)
  end

  @doc """
  Lists products for the admin inventory screen with optional search and stock
  level filter (`low` / `out`).
  """
  def list_inventory(params \\ %{}) do
    filters = normalize_filters(params)

    products =
      Product
      |> filter_inventory_search(filters["q"])
      |> filter_inventory_stock(filters["stock"])
      |> order_by([p], asc: p.stock_quantity, asc: p.product_name)
      |> Repo.all()

    %{products: products, filters: filters}
  end

  def summary do
    total_products = Repo.aggregate(Product, :count, :id)
    total_units = Repo.aggregate(Product, :sum, :stock_quantity) || 0

    low_stock_count =
      Repo.aggregate(
        from(p in Product,
          where: p.stock_quantity > 0 and p.stock_quantity <= ^@low_stock_threshold
        ),
        :count,
        :id
      )

    out_of_stock_count =
      Repo.aggregate(
        from(p in Product, where: p.stock_quantity <= 0),
        :count,
        :id
      )

    %{
      total_products: total_products,
      total_units: total_units,
      low_stock_count: low_stock_count,
      out_of_stock_count: out_of_stock_count
    }
  end

  def recent_movements(limit \\ 20) do
    Repo.all(
      from m in StockMovement,
        order_by: [desc: m.inserted_at, desc: m.id],
        limit: ^limit
    )
    |> Repo.preload([:product, :order])
  end

  def movements_for_product(product_id, limit \\ 20)

  def movements_for_product(product_id, limit) when is_integer(product_id) do
    Repo.all(
      from m in StockMovement,
        where: m.product_id == ^product_id,
        order_by: [desc: m.inserted_at, desc: m.id],
        limit: ^limit
    )
    |> Repo.preload([:product, :order])
  end

  def movements_for_product(_product_id, _limit), do: []

  @doc """
  Adjusts a product's stock quantity inside a transaction with a row lock and
  records a stock movement.

  Reasons:
    * `"import"` - add quantity to current stock
    * `"export"` - remove quantity from current stock (cannot exceed stock)
    * `"correction"` - set stock to the given quantity (stocktake correction)
  """
  def adjust_stock(%Product{} = product, attrs) do
    changeset = StockAdjustment.changeset(attrs)
    %{valid?: valid?} = changeset

    if valid? do
      do_adjust_stock(product.id, changeset)
    else
      {:error, {:invalid_adjustment, %{changeset | action: :insert}}}
    end
  end

  defp do_adjust_stock(product_id, changeset) do
    reason = Ecto.Changeset.get_field(changeset, :reason)
    quantity = Ecto.Changeset.get_field(changeset, :quantity)
    note = normalize_note(Ecto.Changeset.get_field(changeset, :note))

    result =
      Repo.transaction(fn ->
        current =
          Repo.one(
            from p in Product,
              where: p.id == ^product_id,
              lock: "FOR UPDATE"
          )

        case current do
          nil ->
            Repo.rollback(:product_not_found)

          %Product{} = product ->
            case apply_adjustment(product.stock_quantity, reason, quantity) do
              {:ok, quantity_change, new_quantity} ->
                now = DateTime.utc_now() |> DateTime.truncate(:second)

                updated =
                  product
                  |> Ecto.Changeset.change(stock_quantity: new_quantity, updated_at: now)
                  |> Repo.update!()

                movement =
                  %StockMovement{}
                  |> StockMovement.changeset(%{
                    product_id: product.id,
                    quantity_change: quantity_change,
                    reason: reason,
                    note: note
                  })
                  |> Repo.insert!()

                %{product: updated, movement: movement}

              {:error, error} ->
                Repo.rollback(error)
            end
        end
      end)

    case result do
      {:ok, %{product: product, movement: movement}} ->
        {:ok, %{product: Repo.preload(product, :images), movement: movement}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp apply_adjustment(current, "import", quantity) when quantity > 0 do
    {:ok, quantity, current + quantity}
  end

  defp apply_adjustment(current, "export", quantity) when quantity > 0 do
    if quantity > current do
      {:error, {:insufficient_stock, current}}
    else
      {:ok, -quantity, current - quantity}
    end
  end

  defp apply_adjustment(current, "correction", quantity) when quantity >= 0 do
    current = if is_integer(current), do: current, else: 0
    {:ok, quantity - current, quantity}
  end

  defp apply_adjustment(_current, _reason, _quantity), do: {:error, :invalid_adjustment}

  defp normalize_note(note) when is_binary(note) do
    case String.trim(note) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp normalize_note(_note), do: nil

  defp normalize_filters(params) do
    %{
      "q" => (param(params, "q") || "") |> to_string() |> String.trim(),
      "stock" => normalize_stock_filter(param(params, "stock"))
    }
  end

  defp normalize_stock_filter(value) do
    stock = value |> to_string() |> String.trim() |> String.downcase()
    if stock in ["low", "out"], do: stock, else: ""
  end

  defp filter_inventory_search(query, ""), do: query

  defp filter_inventory_search(query, term) do
    pattern = "%" <> escape_like(term) <> "%"

    where(
      query,
      [p],
      ilike(p.product_name, ^pattern) or ilike(p.sku, ^pattern)
    )
  end

  defp filter_inventory_stock(query, ""), do: query

  defp filter_inventory_stock(query, "low") do
    where(
      query,
      [p],
      p.stock_quantity > 0 and p.stock_quantity <= ^@low_stock_threshold
    )
  end

  defp filter_inventory_stock(query, "out") do
    where(query, [p], p.stock_quantity <= 0)
  end

  @inventory_param_atoms %{"q" => :q, "stock" => :stock}

  defp param(params, key) when is_map(params) do
    Map.get(params, key) || Map.get(params, Map.get(@inventory_param_atoms, key))
  end

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
