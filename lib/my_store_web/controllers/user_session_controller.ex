defmodule MyStoreWeb.UserSessionController do
  use MyStoreWeb, :controller

  alias MyStore.Accounts

  def new(conn, _params) do
    render(conn, :new,
      page_title: "Đăng nhập",
      form: to_form(%{"email" => ""}, as: "user")
    )
  end

  def create(conn, %{"user" => %{"email" => email, "password" => password}}) do
    if user = Accounts.get_user_by_email_and_password(email, password) do
      conn
      |> put_flash(:info, "Đăng nhập thành công.")
      |> MyStoreWeb.UserAuth.log_in_user(user)
    else
      conn
      |> put_flash(:error, "Email hoặc mật khẩu không đúng.")
      |> render(:new,
        page_title: "Đăng nhập",
        form: to_form(%{"email" => email}, as: "user")
      )
    end
  end

  def create(conn, _params) do
    conn
    |> put_flash(:error, "Email hoặc mật khẩu không đúng.")
    |> render(:new,
      page_title: "Đăng nhập",
      form: to_form(%{"email" => ""}, as: "user")
    )
  end

  def delete(conn, _params) do
    conn
    |> put_flash(:info, "Bạn đã đăng xuất.")
    |> MyStoreWeb.UserAuth.log_out_user()
  end
end
