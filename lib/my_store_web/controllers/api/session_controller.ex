defmodule MyStoreWeb.Api.SessionController do
  use MyStoreWeb, :controller

  alias MyStore.Accounts
  alias MyStore.Accounts.Token

  def create(conn, %{"email" => email, "password" => password}) do
    if user = Accounts.get_user_by_email_and_password(email, password) do
      access_token = Token.encode(user.id)
      json(conn, %{access_token: access_token})
    else
      conn
      |> put_status(:unauthorized)
      |> json(%{error: "email_password_invalid"})
    end
  end

  def create(conn, _params) do
    conn
    |> put_status(:unauthorized)
    |> json(%{error: "email_password_invalid"})
  end
end
