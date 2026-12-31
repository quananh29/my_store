defmodule MyStoreWeb.AccountAddressController do
  use MyStoreWeb, :controller

  alias MyStore.Addresses
  alias MyStore.Addresses.Address

  def index(conn, _params) do
    user = conn.assigns.current_user
    addresses = Addresses.list_addresses(user.id)

    render(conn, :index,
      page_title: "Sổ địa chỉ",
      addresses: addresses
    )
  end

  def new(conn, _params) do
    user = conn.assigns.current_user
    addresses = Addresses.list_addresses(user.id)
    changeset = Addresses.change_address(%Address{is_default: addresses == []})

    render(conn, :new,
      page_title: "Thêm địa chỉ",
      form: to_form(changeset, as: "address")
    )
  end

  def create(conn, %{"address" => address_params}) do
    user = conn.assigns.current_user

    case Addresses.create_address(user.id, address_params) do
      {:ok, address} ->
        conn
        |> put_flash(:info, "Đã thêm địa chỉ cho #{address.recipient_name}.")
        |> redirect(to: ~p"/account/addresses")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể thêm địa chỉ. Vui lòng kiểm tra lại thông tin.")
        |> render(:new,
          page_title: "Thêm địa chỉ",
          form: to_form(changeset, as: "address")
        )
    end
  end

  def create(conn, _params) do
    conn
    |> put_flash(:error, "Dữ liệu địa chỉ không hợp lệ.")
    |> redirect(to: ~p"/account/addresses/new")
  end

  def edit(conn, %{"id" => id}) do
    user = conn.assigns.current_user
    address = Addresses.get_user_address!(user.id, id)
    changeset = Addresses.change_address(address)

    render(conn, :edit,
      page_title: "Sửa địa chỉ",
      address: address,
      form: to_form(changeset, as: "address")
    )
  end

  def update(conn, %{"id" => id, "address" => address_params}) do
    user = conn.assigns.current_user
    address = Addresses.get_user_address!(user.id, id)

    case Addresses.update_address(user.id, id, address_params) do
      {:ok, _updated} ->
        conn
        |> put_flash(:info, "Đã cập nhật địa chỉ.")
        |> redirect(to: ~p"/account/addresses")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể cập nhật địa chỉ. Vui lòng kiểm tra lại thông tin.")
        |> render(:edit,
          page_title: "Sửa địa chỉ",
          address: address,
          form: to_form(changeset, as: "address")
        )

      {:error, :not_found} ->
        Addresses.get_user_address!(user.id, id)
    end
  end

  def update(conn, %{"id" => id}) do
    conn
    |> put_flash(:error, "Dữ liệu địa chỉ không hợp lệ.")
    |> redirect(to: ~p"/account/addresses/#{id}/edit")
  end

  def delete(conn, %{"id" => id}) do
    user = conn.assigns.current_user
    address = Addresses.get_user_address!(user.id, id)

    case Addresses.delete_address(user.id, address.id) do
      {:ok, _deleted} ->
        conn
        |> put_flash(:info, "Đã xoá địa chỉ.")
        |> redirect(to: ~p"/account/addresses")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Không thể xoá địa chỉ. Vui lòng thử lại.")
        |> redirect(to: ~p"/account/addresses")
    end
  end

  def default(conn, %{"id" => id}) do
    user = conn.assigns.current_user
    address = Addresses.get_user_address!(user.id, id)

    case Addresses.set_default_address(user.id, address.id) do
      {:ok, _updated} ->
        conn
        |> put_flash(:info, "Đã đặt địa chỉ mặc định.")
        |> redirect(to: ~p"/account/addresses")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Không thể đặt địa chỉ mặc định. Vui lòng thử lại.")
        |> redirect(to: ~p"/account/addresses")
    end
  end
end
