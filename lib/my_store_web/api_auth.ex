defmodule MyStoreWeb.ApiAuth do
  @moduledoc """
  Plug that authenticates API requests using a Bearer JWT access token,
  porting the original `JwtStrategy` Devise initializer.
  """

  import Plug.Conn
  import Phoenix.Controller, only: [json: 2]

  alias MyStore.Accounts
  alias MyStore.Accounts.Token

  def init(opts), do: opts

  def call(conn, _opts) do
    with {:ok, token} <- bearer_token(conn),
         {:ok, user_id} <- Token.decode(token),
         %{} = user <- Accounts.get_user(user_id) do
      assign(conn, :current_user, user)
    else
      {:error, :expired} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "session_time_out", require_refresh: true})
        |> halt()

      {:error, :invalid} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "unauthorized"})
        |> halt()

      nil ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "unauthorized"})
        |> halt()
    end
  end

  defp bearer_token(conn) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> token] when token != "" -> {:ok, token}
      ["bearer " <> token] when token != "" -> {:ok, token}
      _ -> {:error, :invalid}
    end
  end
end
