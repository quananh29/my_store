defmodule MyStore.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  @roles ~w(admin customer)

  schema "users" do
    field :email, :string
    field :role, :string, default: "customer"
    field :name, :string, default: ""
    field :phone, :string, default: ""
    field :hashed_password, :string, redact: true
    field :password, :string, virtual: true, redact: true
    field :password_confirmation, :string, virtual: true, redact: true
    field :current_password, :string, virtual: true, redact: true

    timestamps(type: :utc_datetime)
  end

  def roles, do: @roles

  def role_label("admin"), do: "Quản trị viên"
  def role_label("customer"), do: "Khách hàng"
  def role_label(role), do: role

  def admin?(%__MODULE__{role: "admin"}), do: true
  def admin?(_user), do: false

  def customer?(%__MODULE__{role: "customer"}), do: true
  def customer?(_user), do: false

  @doc """
  Changeset used to change a user's role. Role is never accepted from public
  registration or settings forms.
  """
  def role_changeset(user, attrs) do
    user
    |> cast(attrs, [:role], empty_values: [])
    |> validate_required([:role], message: "không được để trống")
    |> validate_change(:role, fn :role, value ->
      if is_binary(value) and String.trim(value) == "" do
        [role: "không được để trống"]
      else
        []
      end
    end)
    |> validate_inclusion(:role, @roles, message: "không hợp lệ")
  end

  @doc """
  Changeset used when registering a new user.
  """
  def registration_changeset(user, attrs, opts \\ []) do
    hash_password? = Keyword.get(opts, :hash_password, true)

    user
    |> cast(attrs, [:email, :password, :password_confirmation])
    |> validate_required([:email, :password])
    |> normalize_email()
    |> validate_format(:email, ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/,
      message: "must have the @ sign and no spaces"
    )
    |> validate_length(:email, max: 160)
    |> unsafe_validate_unique(:email, MyStore.Repo)
    |> unique_constraint(:email)
    |> validate_length(:password, min: 6, max: 128)
    |> validate_confirmation(:password, required: true)
    |> maybe_hash_password(hash_password?)
  end

  @doc """
  Changeset used on the account settings page. Updates profile fields and,
  when a new password is provided, validates the current password and
  replaces the stored password hash.
  """
  def settings_changeset(user, attrs, opts \\ []) do
    hash_password? = Keyword.get(opts, :hash_password, true)

    changeset =
      user
      |> cast(attrs, [:email, :name, :phone, :password, :password_confirmation, :current_password])
      |> validate_required([:email])
      |> normalize_email()
      |> validate_format(:email, ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/,
        message: "must have the @ sign and no spaces"
      )
      |> validate_length(:email, max: 160)
      |> unsafe_validate_unique(:email, MyStore.Repo)
      |> unique_constraint(:email)
      |> validate_length(:name, max: 100)
      |> validate_length(:phone, max: 30)

    validate_password_change(changeset, user, hash_password?)
  end

  defp normalize_email(changeset) do
    update_change(changeset, :email, fn email ->
      email |> String.trim() |> String.downcase()
    end)
  end

  defp validate_password_change(changeset, user, hash_password?) do
    password = get_change(changeset, :password)

    if is_nil(password) do
      changeset
    else
      changeset =
        changeset
        |> validate_length(:password, min: 6, max: 128)
        |> validate_confirmation(:password, required: true)
        |> validate_current_password(user)

      maybe_hash_password(changeset, hash_password?)
    end
  end

  defp validate_current_password(changeset, user) do
    current_password = get_change(changeset, :current_password)

    cond do
      is_nil(current_password) or current_password == "" ->
        add_error(changeset, :current_password, "can't be blank")

      Bcrypt.verify_pass(current_password, user.hashed_password) ->
        changeset

      true ->
        add_error(changeset, :current_password, "is invalid")
    end
  end

  defp maybe_hash_password(changeset, true) do
    if changeset.valid? do
      put_change(
        changeset,
        :hashed_password,
        Bcrypt.hash_pwd_salt(get_change(changeset, :password))
      )
    else
      changeset
    end
  end

  defp maybe_hash_password(changeset, false), do: changeset
end
