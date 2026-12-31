defmodule MyStore.AddressesTest do
  use MyStore.DataCase

  alias MyStore.Addresses
  alias MyStore.Addresses.Address

  describe "creating addresses" do
    test "first address automatically becomes the default" do
      user = user_fixture()

      assert {:ok, %Address{} = address} =
               Addresses.create_address(user.id, valid_address_attributes())

      assert address.user_id == user.id
      assert address.recipient_name == "Nguyễn Văn A"
      assert address.phone == "0901234567"
      assert address.address == "123 Đường Lê Lợi, Quận 1, TP.HCM"
      assert address.is_default == true
      assert Addresses.get_default_address(user.id).id == address.id
    end

    test "subsequent addresses are not default unless requested" do
      user = user_fixture()
      first = address_fixture(user)

      assert {:ok, %Address{} = second} =
               Addresses.create_address(
                 user.id,
                 valid_address_attributes(%{"recipient_name" => "Trần Thị B"})
               )

      assert second.is_default == false
      assert Addresses.get_default_address(user.id).id == first.id
      assert Addresses.count_addresses(user.id) == 2
    end

    test "explicitly defaulting a new address clears the previous default" do
      user = user_fixture()
      first = address_fixture(user)

      assert {:ok, %Address{} = second} =
               Addresses.create_address(user.id, %{
                 "recipient_name" => "Trần Thị B",
                 "phone" => "0912345678",
                 "address" => "456 Đường Nguyễn Huệ, Quận 1",
                 "is_default" => "true"
               })

      assert second.is_default == true
      assert Addresses.get_user_address(user.id, first.id).is_default == false
      assert Addresses.get_default_address(user.id).id == second.id
    end

    test "trims values and validates required fields" do
      user = user_fixture()

      assert {:ok, address} =
               Addresses.create_address(user.id, %{
                 "recipient_name" => "  Nguyễn Văn A  ",
                 "phone" => " 0901234567 ",
                 "address" => " 123 Đường Lê Lợi, Quận 1  "
               })

      assert address.recipient_name == "Nguyễn Văn A"
      assert address.phone == "0901234567"
      assert address.address == "123 Đường Lê Lợi, Quận 1"

      assert {:error, %Ecto.Changeset{} = changeset} =
               Addresses.create_address(user.id, %{
                 "recipient_name" => "",
                 "phone" => "abc",
                 "address" => "abc"
               })

      errors = errors_on(changeset)

      assert "không được để trống" in errors.recipient_name
      assert "không hợp lệ" in errors.phone
      assert "quá ngắn" in errors.address
      assert Addresses.count_addresses(user.id) == 1
    end

    test "rejects invalid user ids" do
      assert {:error, :not_found} =
               Addresses.create_address(nil, valid_address_attributes())
    end

    test "change_address/2 builds a form changeset" do
      changeset = Addresses.change_address(%Address{})
      assert %Ecto.Changeset{} = changeset
      refute changeset.valid?
    end
  end

  describe "listing and fetching addresses" do
    test "lists default first then newest first" do
      user = user_fixture()
      first = address_fixture(user, %{"recipient_name" => "First"})
      second = address_fixture(user, %{"recipient_name" => "Second"})

      assert Enum.map(Addresses.list_addresses(user.id), & &1.id) == [first.id, second.id]

      assert {:ok, _} = Addresses.set_default_address(user.id, second.id)
      assert Enum.map(Addresses.list_addresses(user.id), & &1.id) == [second.id, first.id]
    end

    test "scopes gets to the owning user and handles malformed ids" do
      alice = user_fixture()
      bob = user_fixture()
      address = address_fixture(alice)

      assert Addresses.get_user_address(alice.id, address.id).id == address.id
      assert Addresses.get_user_address(alice.id, to_string(address.id)).id == address.id
      assert Addresses.get_user_address(bob.id, address.id) == nil
      assert Addresses.get_user_address(alice.id, "not-an-id") == nil
      assert Addresses.get_user_address(alice.id, 0) == nil

      assert_raise Ecto.NoResultsError, fn ->
        Addresses.get_user_address!(bob.id, address.id)
      end

      assert Addresses.list_addresses(nil) == []
      assert Addresses.get_default_address(nil) == nil
      assert Addresses.count_addresses(nil) == 0
    end

    test "Address.summary/1 formats recipient, phone and address" do
      address = %Address{
        recipient_name: "Nguyễn Văn A",
        phone: "0901234567",
        address: "123 Đường Lê Lợi"
      }

      assert Address.summary(address) ==
               "Nguyễn Văn A · 0901234567 · 123 Đường Lê Lợi"
    end
  end

  describe "updating addresses" do
    test "updates fields and keeps ownership scope" do
      alice = user_fixture()
      bob = user_fixture()
      address = address_fixture(alice)

      assert {:ok, updated} =
               Addresses.update_address(alice.id, address.id, %{
                 "recipient_name" => "Nguyễn Văn B",
                 "phone" => "0987654321",
                 "address" => "789 Đường Hai Bà Trưng, Quận 3"
               })

      assert updated.recipient_name == "Nguyễn Văn B"
      assert updated.phone == "0987654321"
      assert updated.address == "789 Đường Hai Bà Trưng, Quận 3"
      assert updated.is_default == true

      assert {:error, :not_found} =
               Addresses.update_address(bob.id, address.id, valid_address_attributes())

      assert {:error, :not_found} =
               Addresses.update_address(alice.id, "invalid", valid_address_attributes())
    end

    test "promoting an address to default clears the previous default" do
      user = user_fixture()
      first = address_fixture(user)
      second = address_fixture(user, %{"recipient_name" => "Second"})

      assert {:ok, promoted} =
               Addresses.update_address(user.id, second.id, %{"is_default" => "true"})

      assert promoted.is_default == true
      assert Addresses.get_user_address(user.id, first.id).is_default == false
      assert Addresses.get_default_address(user.id).id == second.id
    end

    test "unsetting the current default promotes another address" do
      user = user_fixture()
      first = address_fixture(user)
      second = address_fixture(user, %{"recipient_name" => "Second"})

      assert {:ok, updated} =
               Addresses.update_address(user.id, first.id, %{"is_default" => "false"})

      assert updated.is_default == false
      assert Addresses.get_user_address(user.id, second.id).is_default == true
      assert Addresses.get_default_address(user.id).id == second.id
    end

    test "unsetting the only default keeps it default" do
      user = user_fixture()
      first = address_fixture(user)

      assert {:ok, updated} =
               Addresses.update_address(user.id, first.id, %{"is_default" => "false"})

      assert updated.is_default == true
    end

    test "returns validation errors without modifying the address" do
      user = user_fixture()
      address = address_fixture(user)

      assert {:error, %Ecto.Changeset{} = changeset} =
               Addresses.update_address(user.id, address.id, %{
                 "recipient_name" => "X",
                 "phone" => "",
                 "address" => ""
               })

      errors = errors_on(changeset)
      assert "quá ngắn" in errors.recipient_name
      assert "không được để trống" in errors.phone
      assert "không được để trống" in errors.address
      assert Addresses.get_user_address(user.id, address.id).recipient_name == "Nguyễn Văn A"
    end

    test "set_default_address/2 marks the chosen address as default" do
      user = user_fixture()
      first = address_fixture(user)
      second = address_fixture(user, %{"recipient_name" => "Second"})

      assert {:ok, updated} = Addresses.set_default_address(user.id, second.id)
      assert updated.id == second.id
      assert updated.is_default == true
      assert Addresses.get_user_address(user.id, first.id).is_default == false

      assert {:error, :not_found} = Addresses.set_default_address(user.id, 999_999)
    end
  end

  describe "deleting addresses" do
    test "deleting a non-default address keeps the default" do
      user = user_fixture()
      first = address_fixture(user)
      second = address_fixture(user, %{"recipient_name" => "Second"})

      assert {:ok, deleted} = Addresses.delete_address(user.id, second.id)
      assert deleted.id == second.id
      assert Addresses.count_addresses(user.id) == 1
      assert Addresses.get_user_address(user.id, first.id).is_default == true
    end

    test "deleting the default promotes the newest remaining address" do
      user = user_fixture()
      first = address_fixture(user)
      second = address_fixture(user, %{"recipient_name" => "Second"})

      assert {:ok, _deleted} = Addresses.delete_address(user.id, first.id)
      assert Addresses.get_user_address(user.id, second.id).is_default == true
      assert Addresses.get_default_address(user.id).id == second.id
    end

    test "deleting the last address leaves an empty address book" do
      user = user_fixture()
      address = address_fixture(user)

      assert {:ok, _deleted} = Addresses.delete_address(user.id, address.id)
      assert Addresses.list_addresses(user.id) == []
      assert Addresses.get_default_address(user.id) == nil
    end

    test "cannot delete another user's address or invalid ids" do
      alice = user_fixture()
      bob = user_fixture()
      address = address_fixture(alice)

      assert {:error, :not_found} = Addresses.delete_address(bob.id, address.id)
      assert {:error, :not_found} = Addresses.delete_address(alice.id, "nope")
      assert Addresses.get_user_address(alice.id, address.id).id == address.id
    end
  end
end
