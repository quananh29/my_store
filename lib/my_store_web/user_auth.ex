defmodule MyStoreWeb.UserAuth do
  use MyStoreWeb, :verified_routes

  import Plug.Conn
  import Phoenix.Controller

  alias MyStore.Accounts
  alias MyStore.Accounts.User

  @doc """
  Fetches the currently logged in user from the session, if any.
  """
  def fetch_current_user(conn, _opts) do
    user_id = get_session(conn, :user_id)
    user = user_id && Accounts.get_user(user_id)
    assign(conn, :current_user, user)
  end

  def log_in_user(conn, user) do
    return_to = get_session(conn, :user_return_to)

    conn
    |> renew_session()
    |> put_session(:user_id, user.id)
    |> put_session(:live_socket_id, "users_sessions:#{user.id}")
    |> redirect(to: return_to || ~p"/")
  end

  def log_out_user(conn) do
    if live_socket_id = get_session(conn, :live_socket_id) do
      MyStoreWeb.Endpoint.broadcast(live_socket_id, "disconnect", %{})
    end

    conn
    |> configure_session(renew: true)
    |> clear_session()
    |> redirect(to: ~p"/users/log-in")
  end

  def require_authenticated_user(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
    else
      conn
      |> put_flash(:error, "Bạn cần đăng nhập để tiếp tục.")
      |> maybe_store_return_to()
      |> redirect(to: ~p"/users/log-in")
      |> halt()
    end
  end

  @doc """
  Requires the current user to be logged in with the admin role.
  """
  def require_admin_user(conn, _opts) do
    case conn.assigns[:current_user] do
      %User{role: "admin"} ->
        conn

      nil ->
        conn
        |> put_flash(:error, "Bạn cần đăng nhập để tiếp tục.")
        |> maybe_store_return_to()
        |> redirect(to: ~p"/users/log-in")
        |> halt()

      _user ->
        conn
        |> put_flash(:error, "Bạn không có quyền truy cập trang này.")
        |> redirect(to: ~p"/")
        |> halt()
    end
  end

  def redirect_if_user_is_authenticated(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
      |> redirect(to: ~p"/")
      |> halt()
    else
      conn
    end
  end

  defp maybe_store_return_to(%{method: "GET"} = conn) do
    put_session(conn, :user_return_to, current_path(conn))
  end

  defp maybe_store_return_to(conn), do: conn

  defp renew_session(conn) do
    conn
    |> configure_session(renew: true)
    |> clear_session()
  end
end
