defmodule MyStoreWeb.UserSettingsControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Accounts

  setup :register_and_log_in_user

  describe "GET /users/settings" do
    test "renders the settings page", %{conn: conn, user: user} do
      conn = get(conn, ~p"/users/settings")
      response = html_response(conn, 200)
      assert response =~ "Cài đặt tài khoản"
      assert response =~ user.email
    end

    test "redirects when not authenticated" do
      conn =
        build_conn()
        |> get(~p"/users/settings")

      assert redirected_to(conn) == ~p"/users/log-in"
    end
  end

  describe "PUT /users/settings" do
    test "updates the user profile", %{conn: conn, user: user} do
      conn =
        put(conn, ~p"/users/settings", %{
          "user" => %{"email" => user.email, "name" => "Nguyễn Văn A", "phone" => "0912345678"}
        })

      assert redirected_to(conn) == ~p"/users/settings"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Cập nhật tài khoản thành công"
      user = Accounts.get_user(user.id)
      assert user.name == "Nguyễn Văn A"
      assert user.phone == "0912345678"
    end

    test "updates the email address", %{conn: conn, user: user} do
      new_email = unique_user_email()

      conn =
        put(conn, ~p"/users/settings", %{
          "user" => %{"email" => new_email, "name" => "", "phone" => ""}
        })

      assert redirected_to(conn) == ~p"/users/settings"
      assert Accounts.get_user(user.id).email == new_email
    end

    test "updates the password when the current password is correct", %{conn: conn, user: user} do
      conn =
        put(conn, ~p"/users/settings", %{
          "user" => %{
            "email" => user.email,
            "password" => "new-password-123",
            "password_confirmation" => "new-password-123",
            "current_password" => valid_user_password()
          }
        })

      assert redirected_to(conn) == ~p"/users/settings"
      assert Accounts.get_user_by_email_and_password(user.email, "new-password-123")
    end

    test "renders errors when the current password is wrong", %{conn: conn, user: user} do
      conn =
        put(conn, ~p"/users/settings", %{
          "user" => %{
            "email" => user.email,
            "password" => "new-password-123",
            "password_confirmation" => "new-password-123",
            "current_password" => "wrong-password"
          }
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể cập nhật"
      assert response =~ "is invalid"
      refute Accounts.get_user_by_email_and_password(user.email, "new-password-123")
    end

    test "renders errors when the new password is too short", %{conn: conn, user: user} do
      conn =
        put(conn, ~p"/users/settings", %{
          "user" => %{
            "email" => user.email,
            "password" => "123",
            "password_confirmation" => "123",
            "current_password" => valid_user_password()
          }
        })

      response = html_response(conn, 200)
      assert response =~ "should be at least 6 character"
    end

    test "renders errors when the email is invalid", %{conn: conn, user: user} do
      conn =
        put(conn, ~p"/users/settings", %{
          "user" => %{"email" => "bad-email", "name" => "", "phone" => ""}
        })

      response = html_response(conn, 200)
      assert response =~ "must have the @ sign"
      assert Accounts.get_user(user.id).email == user.email
    end
  end

  describe "DELETE /users/settings" do
    test "deletes the user account", %{conn: conn, user: user} do
      conn = delete(conn, ~p"/users/settings")
      assert redirected_to(conn) == ~p"/users/log-in"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Tài khoản đã được xoá"
      refute Accounts.get_user(user.id)
    end
  end
end
