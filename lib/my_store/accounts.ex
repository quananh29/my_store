defmodule MyStore.Accounts do
  @moduledoc """
  The Accounts context. Handles users, registration, login and settings.
  """

  alias MyStore.Repo
  alias MyStore.Accounts.User

  def get_user(id) when is_integer(id), do: Repo.get(User, id)
  def get_user(_id), do: nil

  def get_user_by_email(email) when is_binary(email) do
    Repo.get_by(User, email: email |> String.trim() |> String.downcase())
  end

  def get_user_by_email(_email), do: nil

  @doc """
  Returns the user if the email and password match, otherwise nil.
  """
  def get_user_by_email_and_password(email, password)
      when is_binary(email) and is_binary(password) do
    user = get_user_by_email(email)

    if user && Bcrypt.verify_pass(password, user.hashed_password) do
      user
    else
      Bcrypt.no_user_verify()
      nil
    end
  end

  def get_user_by_email_and_password(_email, _password) do
    Bcrypt.no_user_verify()
    nil
  end

  def change_user_registration(%User{} = user, attrs \\ %{}) do
    User.registration_changeset(user, attrs, hash_password: false)
  end

  def register_user(attrs) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  def change_user_settings(%User{} = user, attrs \\ %{}) do
    User.settings_changeset(user, attrs, hash_password: false)
  end

  def update_user_settings(%User{} = user, attrs) do
    user
    |> User.settings_changeset(attrs)
    |> Repo.update()
  end

  def update_user_role(%User{} = user, role) do
    user
    |> User.role_changeset(%{role: role})
    |> Repo.update()
  end

  def delete_user(%User{} = user), do: Repo.delete(user)
end
