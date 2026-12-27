defmodule MyStoreWeb.AdminOrderController do
  use MyStoreWeb, :controller

  alias MyStore.Orders
  alias MyStore.Orders.Order

  def index(conn, params) do
    result = Orders.list_orders(params)

    render(conn, :index,
      page_title: "Quản lý đơn hàng",
      orders: result.orders,
      pagination: result,
      filters: result.filters,
      status_options: Order.status_options(),
      status_counts: Orders.status_counts(),
      total_order_count: Orders.total_order_count()
    )
  end

  def show(conn, %{"id" => id}) do
    order = Orders.get_order!(id)
    render_order_show(conn, order, Orders.change_order_status(order))
  end

  def update(conn, %{"id" => id, "order" => %{"status" => status}}) do
    order = Orders.get_order!(id)

    case Orders.update_order_status(order, status) do
      {:ok, updated_order} ->
        conn
        |> put_flash(
          :info,
          "Đã cập nhật trạng thái đơn hàng thành “#{Order.status_label(updated_order.status)}”."
        )
        |> redirect(to: ~p"/admin/orders/#{updated_order.id}")

      {:error, {:invalid_status, changeset}} ->
        order = Orders.get_order!(id)

        conn
        |> put_flash(:error, "Trạng thái đơn hàng không hợp lệ.")
        |> render_order_show(order, changeset)

      {:error, {:invalid_transition, from, to}} ->
        conn
        |> put_flash(
          :error,
          "Không thể chuyển đơn hàng từ “#{Order.status_label(from)}” sang “#{Order.status_label(to)}”."
        )
        |> redirect(to: ~p"/admin/orders/#{order.id}")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Không thể cập nhật trạng thái đơn hàng. Vui lòng thử lại.")
        |> redirect(to: ~p"/admin/orders/#{order.id}")
    end
  end

  def update(conn, %{"id" => id}) do
    conn
    |> put_flash(:error, "Vui lòng chọn trạng thái đơn hàng.")
    |> redirect(to: ~p"/admin/orders/#{id}")
  end

  defp render_order_show(conn, %Order{} = order, %Ecto.Changeset{} = changeset) do
    render(conn, :show,
      page_title: "Đơn hàng #{order.order_code}",
      order: order,
      status_form: to_form(changeset, as: "order"),
      allowed_statuses: Order.selectable_statuses(order.status)
    )
  end
end
