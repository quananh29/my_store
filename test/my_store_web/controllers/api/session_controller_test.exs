defmodule MyStoreWeb.Api.SessionControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Accounts.Token

  setup do
    %{user: user_fixture()}
  end

  test "POST /api/log-in returns an access token with valid credentials", %{
    conn: conn,
    user: user
  } do
    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> post(~p"/api/log-in", %{"email" => user.email, "password" => valid_user_password()})

    %{"access_token" => token} = json_response(conn, 200)
    assert {:ok, user_id} = Token.decode(token)
    assert user_id == user.id
  end

  test "POST /api/log-in returns 401 with an invalid password", %{conn: conn, user: user} do
    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> post(~p"/api/log-in", %{"email" => user.email, "password" => "wrong"})

    assert json_response(conn, 401) == %{"error" => "email_password_invalid"}
  end

  test "POST /api/log-in returns 401 for an unknown email", %{conn: conn} do
    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> post(~p"/api/log-in", %{"email" => "nobody@example.com", "password" => "password123"})

    assert json_response(conn, 401) == %{"error" => "email_password_invalid"}
  end
end
