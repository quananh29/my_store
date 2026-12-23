defmodule MyStoreWeb.UserSessionControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Accounts

  setup do
    %{user: user_fixture()}
  end

  describe "GET /users/log-in" do
    test "renders the log in page", %{conn: conn} do
      conn = get(conn, ~p"/users/log-in")
      response = html_response(conn, 200)
      assert response =~ "Đăng nhập"
      assert response =~ "Chưa có tài khoản?"
    end

    test "redirects authenticated users to the home page", %{conn: conn, user: user} do
      conn = init_test_session(conn, %{user_id: user.id})
      conn = get(conn, ~p"/users/log-in")
      assert redirected_to(conn) == ~p"/"
    end
  end

  describe "POST /users/log-in" do
    test "logs the user in with valid credentials", %{conn: conn, user: user} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => valid_user_password()}
        })

      assert redirected_to(conn) == ~p"/"
      assert get_session(conn, :user_id) == user.id
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đăng nhập thành công"
    end

    test "logs the user in with an email in a different case", %{conn: conn, user: user} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => String.upcase(user.email), "password" => valid_user_password()}
        })

      assert get_session(conn, :user_id) == user.id
    end

    test "shows an error with an invalid password", %{conn: conn, user: user} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => "wrong-password"}
        })

      assert html_response(conn, 200) =~ "Email hoặc mật khẩu không đúng"
      assert get_session(conn, :user_id) == nil
    end

    test "shows an error with an unknown email", %{conn: conn} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => "unknown@example.com", "password" => "password123"}
        })

      assert html_response(conn, 200) =~ "Email hoặc mật khẩu không đúng"
      assert get_session(conn, :user_id) == nil
    end

    test "returns the user to the previously requested page", %{conn: conn, user: user} do
      conn = get(conn, ~p"/admin/products")

      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => valid_user_password()}
        })

      assert redirected_to(conn) == ~p"/admin/products"
    end
  end

  describe "DELETE /users/log-out" do
    test "logs the user out", %{conn: conn, user: user} do
      conn =
        conn
        |> init_test_session(%{user_id: user.id})
        |> delete(~p"/users/log-out")

      assert redirected_to(conn) == ~p"/users/log-in"
      assert get_session(conn, :user_id) == nil
      assert Accounts.get_user(user.id)
    end

    test "requires authentication", %{conn: conn} do
      conn = delete(conn, ~p"/users/log-out")
      assert redirected_to(conn) == ~p"/users/log-in"
    end
  end
end
