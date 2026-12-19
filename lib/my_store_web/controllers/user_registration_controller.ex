defmodule MyStoreWeb.UserRegistrationController do
  use MyStoreWeb, :controller

  alias MyStore.Accounts
  alias MyStore.Accounts.User

  def new(conn, _params) do
    changeset = Accounts.change_user_registration(%User{})
    render(conn, :new, page_title: "Đăng ký", form: to_form(changeset, as: "user"))
  end

  def create(conn, %{"user" => user_params}) do
    case Accounts.register_user(user_params) do
      {:ok, user} ->
        conn
        |> put_flash(:info, "Đăng ký thành công. Chào mừng #{user.email}!")
        |> MyStoreWeb.UserAuth.log_in_user(user)

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể đăng ký. Vui lòng kiểm tra lại thông tin.")
        |> render(:new, page_title: "Đăng ký", form: to_form(changeset, as: "user"))
    end
  end
end
