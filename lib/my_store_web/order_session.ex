defmodule MyStoreWeb.OrderSession do
  @moduledoc """
  Tracks recent order codes in the browser session so guests can view the
  confirmation page for orders they placed.
  """

  import Plug.Conn

  alias MyStore.Orders.Order

  @max_recent_orders 10

  def order_codes(conn) do
    conn
    |> get_session(:order_codes)
    |> List.wrap()
    |> Enum.filter(&is_binary/1)
  end

  def remember_order(conn, %Order{order_code: order_code}) do
    remember_order(conn, order_code)
  end

  def remember_order(conn, order_code) when is_binary(order_code) do
    codes =
      [order_code | order_codes(conn)]
      |> Enum.uniq()
      |> Enum.take(@max_recent_orders)

    put_session(conn, :order_codes, codes)
  end

  def recent_order?(conn, order_code) when is_binary(order_code) do
    order_code in order_codes(conn)
  end

  def recent_order?(_conn, _order_code), do: false
end
