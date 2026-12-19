defmodule MyStoreWeb.UserRegistrationControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Accounts

  describe "GET /users/register" do
    test "renders the registration page", %{conn: conn} do
      conn = get(conn, ~p"/users/register")
      response = html_response(conn, 200)
      assert response =~ "Đăng ký"
      assert response =~ "Tạo tài khoản"
    end

    test "redirects authenticated users to the home page", %{conn: conn} do
      %{conn: conn} = register_and_log_in_user(%{conn: conn})
      conn = get(conn, ~p"/users/register")
      assert redirected_to(conn) == ~p"/"
    end
  end

  describe "POST /users/register" do
    test "registers and logs in a new user", %{conn: conn} do
      email = unique_user_email()

      conn =
        post(conn, ~p"/users/register", %{
          "user" => %{
            "email" => email,
            "password" => "secret-password",
            "password_confirmation" => "secret-password"
          }
        })

      assert redirected_to(conn) == ~p"/"
      user = Accounts.get_user_by_email(email)
      assert user
      assert get_session(conn, :user_id) == user.id
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đăng ký thành công"
    end

    test "normalizes the email address", %{conn: conn} do
      conn =
        post(conn, ~p"/users/register", %{
          "user" => %{
            "email" => "  NewUser@Example.COM  ",
            "password" => "secret-password",
            "password_confirmation" => "secret-password"
          }
        })

      assert Accounts.get_user_by_email("newuser@example.com")
      assert get_session(conn, :user_id)
    end

    test "renders errors for invalid data", %{conn: conn} do
      conn =
        post(conn, ~p"/users/register", %{
          "user" => %{
            "email" => "not-an-email",
            "password" => "short",
            "password_confirmation" => "different"
          }
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể đăng ký"
      assert response =~ "must have the @ sign"
      assert response =~ "does not match confirmation"
      assert response =~ "should be at least 6 character"
    end

    test "renders errors for a duplicate email", %{conn: conn} do
      existing = user_fixture()

      conn =
        post(conn, ~p"/users/register", %{
          "user" => %{
            "email" => existing.email,
            "password" => "secret-password",
            "password_confirmation" => "secret-password"
          }
        })

      response = html_response(conn, 200)
      assert response =~ "has already been taken"
    end
  end
end
