defmodule MyStoreWeb.AccountOrderController do
  use MyStoreWeb, :controller

  alias MyStore.Orders

  def index(conn, _params) do
    user = conn.assigns.current_user
    orders = Orders.list_user_orders(user.id)

    render(conn, :index, page_title: "Đơn hàng của tôi", orders: orders)
  end

  def show(conn, %{"order_code" => order_code}) do
    user = conn.assigns.current_user

    case Orders.get_user_order_by_code(user.id, order_code) do
      nil ->
        conn
        |> put_status(:not_found)
        |> render(:not_found, page_title: "Không tìm thấy đơn hàng")

      order ->
        render(conn, :show,
          page_title: "Đơn hàng #{order.order_code}",
          order: order
        )
    end
  end
end
