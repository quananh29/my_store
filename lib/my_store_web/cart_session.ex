defmodule MyStoreWeb.CartSession do
  @moduledoc """
  Plug and helpers for keeping the shopping cart in the browser session.
  """

  @behaviour Plug

  import Plug.Conn

  alias MyStore.Cart

  @impl Plug
  def init(opts), do: opts

  @impl Plug
  def call(conn, _opts) do
    cart = Cart.normalize_cart(get_session(conn, :cart) || %{})

    conn
    |> assign(:cart, cart)
    |> assign(:cart_count, Cart.total_item_count(cart))
  end

  @doc """
  Stores the given cart in the session and updates assigns for the current
  request (useful for redirect responses in tests).
  """
  def put_cart(conn, cart) do
    cart = Cart.normalize_cart(cart)

    conn
    |> put_session(:cart, cart)
    |> assign(:cart, cart)
    |> assign(:cart_count, Cart.total_item_count(cart))
  end

  def clear_cart(conn), do: put_cart(conn, %{})
end
