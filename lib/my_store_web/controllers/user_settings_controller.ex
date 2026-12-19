defmodule MyStoreWeb.UserSettingsController do
  use MyStoreWeb, :controller

  alias MyStore.Accounts

  def edit(conn, _params) do
    user = conn.assigns.current_user
    changeset = Accounts.change_user_settings(user)

    render(conn, :edit,
      page_title: "Cài đặt tài khoản",
      form: to_form(changeset, as: "user"),
      current_user: user
    )
  end

  def update(conn, %{"user" => user_params}) do
    user = conn.assigns.current_user

    user_params =
      Map.take(user_params, ~w(email name phone password password_confirmation current_password))

    case Accounts.update_user_settings(user, user_params) do
      {:ok, _user} ->
        conn
        |> put_flash(:info, "Cập nhật tài khoản thành công.")
        |> redirect(to: ~p"/users/settings")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể cập nhật. Vui lòng kiểm tra lại thông tin.")
        |> render(:edit,
          page_title: "Cài đặt tài khoản",
          form: to_form(changeset, as: "user"),
          current_user: user
        )
    end
  end

  def delete(conn, _params) do
    user = conn.assigns.current_user
    {:ok, _user} = Accounts.delete_user(user)

    conn
    |> put_flash(:info, "Tài khoản đã được xoá.")
    |> MyStoreWeb.UserAuth.log_out_user()
  end
end
