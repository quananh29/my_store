defmodule MyStoreWeb.AdminInventoryController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog
  alias MyStore.Inventory
  alias MyStore.Inventory.StockMovement

  def index(conn, params) do
    result = Inventory.list_inventory(params)

    render(conn, :index,
      page_title: "Quản lý kho",
      products: result.products,
      filters: result.filters,
      summary: Inventory.summary(),
      movements: Inventory.recent_movements(20),
      low_stock_threshold: Inventory.low_stock_threshold()
    )
  end

  def show(conn, %{"product_id" => product_id}) do
    product = Catalog.get_product_by_id!(product_id)
    changeset = Inventory.change_adjustment(%{})

    render(conn, :show,
      page_title: "Điều chỉnh tồn kho",
      product: product,
      form: to_form(changeset, as: "adjustment"),
      movements: Inventory.movements_for_product(product.id, 20),
      low_stock_threshold: Inventory.low_stock_threshold()
    )
  end

  def adjust(conn, %{"product_id" => product_id, "adjustment" => attrs}) do
    product = Catalog.get_product_by_id!(product_id)

    case Inventory.adjust_stock(product, attrs) do
      {:ok, %{product: updated, movement: movement}} ->
        conn
        |> put_flash(
          :info,
          "Đã #{String.downcase(StockMovement.reason_label(movement.reason))} " <>
            "(#{format_delta(movement.quantity_change)}). Tồn kho hiện tại: #{updated.stock_quantity}."
        )
        |> redirect(to: ~p"/admin/inventory/#{updated.id}")

      {:error, {:invalid_adjustment, changeset}} ->
        product = Catalog.get_product_by_id!(product_id)

        conn
        |> put_flash(:error, "Không thể điều chỉnh tồn kho. Vui lòng kiểm tra lại thông tin.")
        |> render(:show,
          page_title: "Điều chỉnh tồn kho",
          product: product,
          form: to_form(changeset, as: "adjustment"),
          movements: Inventory.movements_for_product(product.id, 20),
          low_stock_threshold: Inventory.low_stock_threshold()
        )

      {:error, {:insufficient_stock, available}} ->
        conn
        |> put_flash(:error, "Không đủ tồn kho để xuất (hiện còn #{available}).")
        |> redirect(to: ~p"/admin/inventory/#{product.id}")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Không thể điều chỉnh tồn kho. Vui lòng thử lại.")
        |> redirect(to: ~p"/admin/inventory/#{product.id}")
    end
  end

  def adjust(conn, %{"product_id" => product_id}) do
    conn
    |> put_flash(:error, "Dữ liệu điều chỉnh không hợp lệ.")
    |> redirect(to: ~p"/admin/inventory/#{product_id}")
  end

  defp format_delta(delta) when delta > 0, do: "+#{delta}"
  defp format_delta(delta), do: to_string(delta)
end
