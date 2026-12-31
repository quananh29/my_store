defmodule MyStoreWeb.AccountAddressControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Addresses

  defp authed_conn(user) do
    build_conn() |> init_test_session(%{user_id: user.id})
  end

  describe "authentication" do
    test "redirects guests to log in for all address routes" do
      address = address_fixture(user_fixture())
      conn = build_conn()

      assert redirected_to(get(conn, ~p"/account/addresses")) == ~p"/users/log-in"
      assert redirected_to(get(conn, ~p"/account/addresses/new")) == ~p"/users/log-in"

      assert redirected_to(
               post(conn, ~p"/account/addresses", %{
                 "address" => valid_address_attributes()
               })
             ) == ~p"/users/log-in"

      assert redirected_to(get(conn, ~p"/account/addresses/#{address.id}/edit")) ==
               ~p"/users/log-in"

      assert redirected_to(
               put(conn, ~p"/account/addresses/#{address.id}", %{
                 "address" => valid_address_attributes()
               })
             ) == ~p"/users/log-in"

      assert redirected_to(delete(conn, ~p"/account/addresses/#{address.id}")) ==
               ~p"/users/log-in"

      assert redirected_to(post(conn, ~p"/account/addresses/#{address.id}/default")) ==
               ~p"/users/log-in"

      assert Addresses.count_addresses(address.user_id) == 1
    end
  end

  describe "GET /account/addresses" do
    test "shows empty state and link to add first address", %{conn: _conn} do
      user = user_fixture()
      response = authed_conn(user) |> get(~p"/account/addresses") |> html_response(200)

      assert response =~ "Sổ địa chỉ"
      assert response =~ "Bạn chưa có địa chỉ nào"
      assert response =~ ~p"/account/addresses/new"
      assert response =~ ~p"/account/orders"
    end

    test "lists addresses with default badge and actions", %{conn: _conn} do
      user = user_fixture()

      default_address =
        address_fixture(user, %{
          "recipient_name" => "Nguyễn Văn A",
          "phone" => "0901234567",
          "address" => "123 Đường Lê Lợi, Quận 1, TP.HCM"
        })

      other_address =
        address_fixture(user, %{
          "recipient_name" => "Trần Thị B",
          "phone" => "0912345678",
          "address" => "456 Đường Nguyễn Huệ, Quận 1, TP.HCM"
        })

      response = authed_conn(user) |> get(~p"/account/addresses") |> html_response(200)

      assert response =~ "Sổ địa chỉ"
      assert response =~ default_address.recipient_name
      assert response =~ default_address.phone
      assert response =~ default_address.address
      assert response =~ other_address.recipient_name
      assert response =~ "Mặc định"
      assert response =~ ~p"/account/addresses/#{other_address.id}/edit"
      assert response =~ ~p"/account/addresses/#{default_address.id}/edit"
      assert response =~ ~p"/account/addresses/#{other_address.id}/default"
      assert response =~ ~p"/account/addresses/#{default_address.id}"
      assert response =~ ~p"/account/addresses/new"
      assert response =~ ~p"/account/addresses"
    end
  end

  describe "GET /account/addresses/new" do
    test "renders the address form", %{conn: _conn} do
      user = user_fixture()
      response = authed_conn(user) |> get(~p"/account/addresses/new") |> html_response(200)

      assert response =~ "Thêm địa chỉ"
      assert response =~ ~s(name="address[recipient_name]")
      assert response =~ ~s(name="address[phone]")
      assert response =~ ~s(name="address[address]")
      assert response =~ ~s(name="address[is_default]")
      assert response =~ ~p"/account/addresses"
    end
  end

  describe "POST /account/addresses" do
    test "creates the first address as default and redirects", %{conn: _conn} do
      user = user_fixture()

      conn =
        authed_conn(user)
        |> post(~p"/account/addresses", %{
          "address" => valid_address_attributes(%{"recipient_name" => "Nguyễn Văn A"})
        })

      assert redirected_to(conn) == ~p"/account/addresses"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã thêm địa chỉ"

      assert [address] = Addresses.list_addresses(user.id)
      assert address.recipient_name == "Nguyễn Văn A"
      assert address.is_default == true
    end

    test "renders validation errors without saving", %{conn: _conn} do
      user = user_fixture()

      conn =
        authed_conn(user)
        |> post(~p"/account/addresses", %{
          "address" => %{
            "recipient_name" => "",
            "phone" => "abc",
            "address" => "abc"
          }
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể thêm địa chỉ"
      assert response =~ "không được để trống"
      assert response =~ "không hợp lệ"
      assert Addresses.list_addresses(user.id) == []
    end

    test "redirects with an error when params are missing", %{conn: _conn} do
      user = user_fixture()
      conn = authed_conn(user) |> post(~p"/account/addresses", %{})

      assert redirected_to(conn) == ~p"/account/addresses/new"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Dữ liệu địa chỉ không hợp lệ"
    end
  end

  describe "GET /account/addresses/:id/edit" do
    test "renders the edit form for the owner", %{conn: _conn} do
      user = user_fixture()

      address =
        address_fixture(user, %{
          "recipient_name" => "Nguyễn Văn A",
          "phone" => "0901234567",
          "address" => "123 Đường Lê Lợi, Quận 1, TP.HCM"
        })

      response =
        authed_conn(user)
        |> get(~p"/account/addresses/#{address.id}/edit")
        |> html_response(200)

      assert response =~ "Sửa địa chỉ"
      assert response =~ "Nguyễn Văn A"
      assert response =~ "0901234567"
      assert response =~ "123 Đường Lê Lợi, Quận 1, TP.HCM"
      assert response =~ ~p"/account/addresses/#{address.id}"
      assert response =~ ~s(name="address[is_default]")
    end

    test "returns 404 for another customer's address or missing address", %{conn: _conn} do
      alice = user_fixture()
      bob = user_fixture()
      address = address_fixture(alice)

      assert_error_sent 404, fn ->
        get(authed_conn(bob), ~p"/account/addresses/#{address.id}/edit")
      end

      assert_error_sent 404, fn ->
        get(authed_conn(bob), ~p"/account/addresses/999999/edit")
      end
    end
  end

  describe "PUT /account/addresses/:id" do
    test "updates the address and redirects", %{conn: _conn} do
      user = user_fixture()
      address = address_fixture(user)

      conn =
        authed_conn(user)
        |> put(~p"/account/addresses/#{address.id}", %{
          "address" => %{
            "recipient_name" => "Nguyễn Văn B",
            "phone" => "0987654321",
            "address" => "789 Đường Hai Bà Trưng, Quận 3"
          }
        })

      assert redirected_to(conn) == ~p"/account/addresses"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã cập nhật địa chỉ"

      updated = Addresses.get_user_address!(user.id, address.id)
      assert updated.recipient_name == "Nguyễn Văn B"
      assert updated.phone == "0987654321"
      assert updated.address == "789 Đường Hai Bà Trưng, Quận 3"
    end

    test "renders validation errors without saving", %{conn: _conn} do
      user = user_fixture()
      address = address_fixture(user)

      conn =
        authed_conn(user)
        |> put(~p"/account/addresses/#{address.id}", %{
          "address" => %{"recipient_name" => "X", "phone" => "", "address" => ""}
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể cập nhật địa chỉ"
      assert response =~ "quá ngắn"
      assert response =~ "không được để trống"
      assert Addresses.get_user_address!(user.id, address.id).recipient_name == "Nguyễn Văn A"
    end

    test "redirects with an error when params are missing", %{conn: _conn} do
      user = user_fixture()
      address = address_fixture(user)

      conn = authed_conn(user) |> put(~p"/account/addresses/#{address.id}", %{})

      assert redirected_to(conn) == ~p"/account/addresses/#{address.id}/edit"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Dữ liệu địa chỉ không hợp lệ"
    end

    test "returns 404 for another customer's address", %{conn: _conn} do
      alice = user_fixture()
      bob = user_fixture()
      address = address_fixture(alice)

      assert_error_sent 404, fn ->
        put(authed_conn(bob), ~p"/account/addresses/#{address.id}", %{
          "address" => valid_address_attributes()
        })
      end
    end
  end

  describe "DELETE /account/addresses/:id" do
    test "deletes the owner's address and redirects", %{conn: _conn} do
      user = user_fixture()
      address = address_fixture(user)

      conn = authed_conn(user) |> delete(~p"/account/addresses/#{address.id}")

      assert redirected_to(conn) == ~p"/account/addresses"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã xoá địa chỉ"
      assert Addresses.list_addresses(user.id) == []
    end

    test "returns 404 for another customer's address", %{conn: _conn} do
      alice = user_fixture()
      bob = user_fixture()
      address = address_fixture(alice)

      assert_error_sent 404, fn ->
        delete(authed_conn(bob), ~p"/account/addresses/#{address.id}")
      end
    end
  end

  describe "POST /account/addresses/:id/default" do
    test "marks the address as default and redirects", %{conn: _conn} do
      user = user_fixture()
      first = address_fixture(user)
      second = address_fixture(user, %{"recipient_name" => "Second"})

      conn = authed_conn(user) |> post(~p"/account/addresses/#{second.id}/default")

      assert redirected_to(conn) == ~p"/account/addresses"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã đặt địa chỉ mặc định"
      assert Addresses.get_user_address!(user.id, second.id).is_default == true
      assert Addresses.get_user_address!(user.id, first.id).is_default == false
    end

    test "returns 404 for another customer's address", %{conn: _conn} do
      alice = user_fixture()
      bob = user_fixture()
      address = address_fixture(alice)

      assert_error_sent 404, fn ->
        post(authed_conn(bob), ~p"/account/addresses/#{address.id}/default")
      end
    end
  end
end
