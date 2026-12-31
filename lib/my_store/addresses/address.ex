defmodule MyStore.Addresses.Address do
  use Ecto.Schema
  import Ecto.Changeset

  schema "addresses" do
    field :recipient_name, :string
    field :phone, :string
    field :address, :string
    field :is_default, :boolean, default: false

    belongs_to :user, MyStore.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(address, attrs \\ %{}) do
    address
    |> cast(attrs, [:recipient_name, :phone, :address, :is_default])
    |> update_change(:recipient_name, &trim/1)
    |> update_change(:phone, &trim/1)
    |> update_change(:address, &trim/1)
    |> validate_required([:recipient_name, :phone, :address], message: "không được để trống")
    |> validate_length(:recipient_name, min: 2, message: "quá ngắn")
    |> validate_length(:recipient_name, max: 100, message: "quá dài")
    |> validate_format(:phone, ~r/^[0-9+\-\s().]+$/, message: "không hợp lệ")
    |> validate_length(:phone, min: 8, message: "quá ngắn")
    |> validate_length(:phone, max: 20, message: "quá dài")
    |> validate_length(:address, min: 5, message: "quá ngắn")
    |> validate_length(:address, max: 300, message: "quá dài")
  end

  def summary(%__MODULE__{} = address) do
    "#{address.recipient_name} · #{address.phone} · #{address.address}"
  end

  defp trim(value) when is_binary(value), do: String.trim(value)
  defp trim(value), do: value
end
