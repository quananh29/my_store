defmodule MyStore.Addresses do
  @moduledoc """
  Customer address book context. Addresses belong to a user and exactly one
  address can be marked as the default for that user.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Addresses.Address

  @doc """
  Lists a user's addresses with the default address first.
  """
  def list_addresses(user_id) when is_integer(user_id) do
    Repo.all(
      from a in Address,
        where: a.user_id == ^user_id,
        order_by: [desc: a.is_default, desc: a.id]
    )
  end

  def list_addresses(_user_id), do: []

  def get_user_address(user_id, id) when is_integer(user_id) do
    case parse_id(id) do
      nil -> nil
      address_id -> Repo.get_by(Address, id: address_id, user_id: user_id)
    end
  end

  def get_user_address(_user_id, _id), do: nil

  def get_user_address!(user_id, id) do
    get_user_address(user_id, id) ||
      raise Ecto.NoResultsError, queryable: Address
  end

  def get_default_address(user_id) when is_integer(user_id) do
    Repo.one(
      from a in Address,
        where: a.user_id == ^user_id,
        order_by: [desc: a.is_default, desc: a.id],
        limit: 1
    )
  end

  def get_default_address(_user_id), do: nil

  def change_address(%Address{} = address, attrs \\ %{}) do
    Address.changeset(address, attrs)
  end

  @doc """
  Creates an address for a user. The first address automatically becomes the
  default; explicitly requesting another default clears the previous one.
  """
  def create_address(user_id, attrs) when is_integer(user_id) do
    changeset = Address.changeset(%Address{user_id: user_id}, attrs)

    if changeset.valid? do
      result =
        Repo.transaction(fn ->
          make_default? = changeset.changes[:is_default] == true or not has_addresses?(user_id)

          changeset =
            if make_default? do
              clear_defaults(user_id)
              Ecto.Changeset.put_change(changeset, :is_default, true)
            else
              Ecto.Changeset.put_change(changeset, :is_default, false)
            end

          case Repo.insert(changeset) do
            {:ok, address} -> address
            {:error, changeset} -> Repo.rollback(changeset)
          end
        end)

      case result do
        {:ok, address} -> {:ok, address}
        {:error, %Ecto.Changeset{} = changeset} -> {:error, changeset}
        {:error, reason} -> {:error, reason}
      end
    else
      {:error, %{changeset | action: :insert}}
    end
  end

  def create_address(_user_id, _attrs), do: {:error, :not_found}

  @doc """
  Updates an address scoped to its owner. Keeps exactly one default address:
  promoting this address clears the old default, while unsetting the current
  default promotes the newest remaining address (or keeps this one default if
  it is the only address).
  """
  def update_address(user_id, id, attrs) when is_integer(user_id) do
    case get_user_address(user_id, id) do
      nil ->
        {:error, :not_found}

      %Address{} = address ->
        changeset = Address.changeset(address, attrs)

        if changeset.valid? do
          result =
            Repo.transaction(fn ->
              was_default? = address.is_default
              wants_default? = Ecto.Changeset.get_field(changeset, :is_default) == true

              if wants_default? and not was_default? do
                clear_defaults(user_id, address.id)
              end

              updated =
                case Repo.update(changeset) do
                  {:ok, updated} -> updated
                  {:error, changeset} -> Repo.rollback(changeset)
                end

              cond do
                updated.is_default ->
                  clear_defaults(user_id, updated.id)
                  updated

                was_default? ->
                  ensure_default(user_id, updated)

                true ->
                  updated
              end
            end)

          case result do
            {:ok, updated} -> {:ok, updated}
            {:error, %Ecto.Changeset{} = changeset} -> {:error, changeset}
            {:error, reason} -> {:error, reason}
          end
        else
          {:error, %{changeset | action: :update}}
        end
    end
  end

  def update_address(_user_id, _id, _attrs), do: {:error, :not_found}

  @doc """
  Marks an address as the default for its owner.
  """
  def set_default_address(user_id, id) do
    update_address(user_id, id, %{"is_default" => "true"})
  end

  @doc """
  Deletes an address scoped to its owner. If it was the default, the newest
  remaining address becomes the default.
  """
  def delete_address(user_id, id) when is_integer(user_id) do
    case get_user_address(user_id, id) do
      nil ->
        {:error, :not_found}

      %Address{} = address ->
        result =
          Repo.transaction(fn ->
            {:ok, deleted} = Repo.delete(address)

            if deleted.is_default do
              promote_newest(user_id, deleted.id)
            end

            deleted
          end)

        case result do
          {:ok, deleted} -> {:ok, deleted}
          {:error, reason} -> {:error, reason}
        end
    end
  end

  def delete_address(_user_id, _id), do: {:error, :not_found}

  def count_addresses(user_id) when is_integer(user_id) do
    Repo.aggregate(from(a in Address, where: a.user_id == ^user_id), :count, :id)
  end

  def count_addresses(_user_id), do: 0

  defp has_addresses?(user_id), do: count_addresses(user_id) > 0

  defp clear_defaults(user_id, except_id \\ nil) do
    query = from a in Address, where: a.user_id == ^user_id and a.is_default == true

    query =
      if except_id do
        from a in query, where: a.id != ^except_id
      else
        query
      end

    Repo.update_all(query, set: [is_default: false])
  end

  defp ensure_default(user_id, %Address{} = address) do
    case promote_newest(user_id, address.id) do
      nil ->
        address
        |> Ecto.Changeset.change(is_default: true)
        |> Repo.update!()

      _promoted ->
        address
    end
  end

  defp promote_newest(user_id, except_id) do
    candidate =
      Repo.one(
        from a in Address,
          where: a.user_id == ^user_id and a.id != ^except_id,
          order_by: [desc: a.id],
          limit: 1
      )

    case candidate do
      nil ->
        nil

      %Address{} = address ->
        {:ok, updated} = Repo.update(Ecto.Changeset.change(address, is_default: true))
        updated
    end
  end

  defp parse_id(id) when is_integer(id), do: id

  defp parse_id(id) when is_binary(id) do
    case Integer.parse(String.trim(id)) do
      {integer, ""} when integer > 0 -> integer
      _ -> nil
    end
  end

  defp parse_id(_id), do: nil
end
