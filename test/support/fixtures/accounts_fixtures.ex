defmodule MyStore.AccountsFixtures do
  @moduledoc """
  This module defines test helpers for creating entities via the `MyStore.Accounts` context.
  """

  alias MyStore.Accounts

  def unique_user_email, do: "user#{System.unique_integer([:positive])}@example.com"

  def valid_user_password, do: "password123"

  def user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> Enum.into(%{
        email: unique_user_email(),
        password: valid_user_password(),
        password_confirmation: valid_user_password()
      })
      |> Accounts.register_user()

    user
  end

  def admin_user_fixture(attrs \\ %{}) do
    user = user_fixture(attrs)
    {:ok, admin} = MyStore.Accounts.update_user_role(user, "admin")
    admin
  end
end
