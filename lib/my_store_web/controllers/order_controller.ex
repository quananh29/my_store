defmodule MyStoreWeb.OrderController do
  use MyStoreWeb, :controller

  alias MyStore.Orders
  alias MyStoreWeb.OrderSession

  def show(conn, %{"order_code" => order_code}) do
    order = Orders.get_order_by_code(order_code)

    if viewable?(order, conn) do
      render(conn, :show,
        page_title: "Xác nhận đơn hàng #{order.order_code}",
        order: order
      )
    else
      render_not_found(conn)
    end
  end

  defp viewable?(nil, _conn), do: false

  defp viewable?(%{user_id: user_id} = order, conn) do
    current_user = conn.assigns[:current_user]

    if is_integer(user_id) do
      match?(%{id: ^user_id}, current_user)
    else
      OrderSession.recent_order?(conn, order.order_code)
    end
  end

  defp render_not_found(conn) do
    conn
    |> put_status(:not_found)
    |> render(:not_found, page_title: "Không tìm thấy đơn hàng")
  end
end
