defmodule MyStore.AccountsTest do
  use MyStore.DataCase

  alias MyStore.Accounts
  alias MyStore.Accounts.User

  describe "registration" do
    test "register_user/1 creates a user with a hashed password" do
      email = unique_user_email()

      assert {:ok, %User{} = user} =
               Accounts.register_user(%{
                 email: email,
                 password: valid_user_password(),
                 password_confirmation: valid_user_password()
               })

      assert user.email == email
      assert is_binary(user.hashed_password)
      assert user.hashed_password != valid_user_password()
      assert Bcrypt.verify_pass(valid_user_password(), user.hashed_password)
    end

    test "register_user/1 downcases and trims the email" do
      assert {:ok, %User{} = user} =
               Accounts.register_user(%{
                 email: "  MixedCase@Example.COM ",
                 password: valid_user_password(),
                 password_confirmation: valid_user_password()
               })

      assert user.email == "mixedcase@example.com"
    end

    test "register_user/1 requires a valid email and matching password" do
      assert {:error, changeset} =
               Accounts.register_user(%{
                 email: "invalid",
                 password: "short",
                 password_confirmation: "nope"
               })

      errors = errors_on(changeset)
      assert "must have the @ sign and no spaces" in errors.email
      assert "should be at least 6 character(s)" in errors.password
      assert "does not match confirmation" in errors.password_confirmation
    end

    test "register_user/1 rejects duplicate emails" do
      user = user_fixture()

      assert {:error, changeset} =
               Accounts.register_user(%{
                 email: user.email,
                 password: valid_user_password(),
                 password_confirmation: valid_user_password()
               })

      assert %{email: ["has already been taken"]} = errors_on(changeset)
    end

    test "register_user/1 does not hash the password when invalid" do
      assert {:error, changeset} =
               Accounts.register_user(%{
                 email: "invalid",
                 password: "x",
                 password_confirmation: "y"
               })

      refute Ecto.Changeset.get_change(changeset, :hashed_password)
    end
  end

  describe "authentication" do
    test "get_user_by_email_and_password/2 returns the user with valid credentials" do
      user = user_fixture()
      found = Accounts.get_user_by_email_and_password(user.email, valid_user_password())
      assert found.id == user.id
      assert found.email == user.email
    end

    test "get_user_by_email_and_password/2 returns nil for invalid credentials" do
      user = user_fixture()
      assert Accounts.get_user_by_email_and_password(user.email, "wrong") == nil
      assert Accounts.get_user_by_email_and_password("nobody@example.com", "password123") == nil
    end

    test "get_user/1 returns nil for unknown ids" do
      assert Accounts.get_user(999_999) == nil
      assert Accounts.get_user(nil) == nil
    end
  end

  describe "settings" do
    test "update_user_settings/2 updates the profile" do
      user = user_fixture()

      assert {:ok, %User{} = updated} =
               Accounts.update_user_settings(user, %{name: "Tên mới", phone: "0900000000"})

      assert updated.name == "Tên mới"
      assert updated.phone == "0900000000"
    end

    test "update_user_settings/2 changes the password with the correct current password" do
      user = user_fixture()

      assert {:ok, %User{} = updated} =
               Accounts.update_user_settings(user, %{
                 password: "new-password-123",
                 password_confirmation: "new-password-123",
                 current_password: valid_user_password()
               })

      assert Accounts.get_user_by_email_and_password(updated.email, "new-password-123")
    end

    test "update_user_settings/2 rejects an incorrect current password" do
      user = user_fixture()

      assert {:error, changeset} =
               Accounts.update_user_settings(user, %{
                 password: "new-password-123",
                 password_confirmation: "new-password-123",
                 current_password: "wrong"
               })

      assert %{current_password: ["is invalid"]} = errors_on(changeset)
    end

    test "update_user_settings/2 requires confirmation when changing password" do
      user = user_fixture()

      assert {:error, changeset} =
               Accounts.update_user_settings(user, %{
                 password: "new-password-123",
                 password_confirmation: "something-else",
                 current_password: valid_user_password()
               })

      assert %{password_confirmation: ["does not match confirmation"]} = errors_on(changeset)
    end

    test "update_user_settings/2 rejects duplicate emails" do
      user = user_fixture()
      other = user_fixture()

      assert {:error, changeset} =
               Accounts.update_user_settings(user, %{email: other.email})

      assert %{email: ["has already been taken"]} = errors_on(changeset)
    end

    test "delete_user/1 removes the user" do
      user = user_fixture()
      assert {:ok, %User{}} = Accounts.delete_user(user)
      assert Accounts.get_user(user.id) == nil
    end
  end

  describe "roles" do
    test "new registrations default to the customer role and cannot self-assign admin" do
      assert {:ok, %User{} = user} =
               Accounts.register_user(%{
                 email: unique_user_email(),
                 password: valid_user_password(),
                 password_confirmation: valid_user_password(),
                 role: "admin"
               })

      assert user.role == "customer"
      assert User.customer?(user)
      refute User.admin?(user)
    end

    test "settings updates cannot change the role" do
      user = user_fixture()

      assert {:ok, updated} =
               Accounts.update_user_settings(user, %{name: "New Name", role: "admin"})

      assert updated.role == "customer"
    end

    test "update_user_role/2 promotes a user to admin and validates role names" do
      user = user_fixture()

      assert {:ok, admin} = Accounts.update_user_role(user, "admin")
      assert admin.role == "admin"
      assert User.admin?(admin)
      refute User.customer?(admin)
      assert Accounts.get_user(user.id).role == "admin"

      assert {:ok, customer} = Accounts.update_user_role(admin, "customer")
      assert customer.role == "customer"

      assert {:error, changeset} = Accounts.update_user_role(customer, "superuser")
      assert %{role: ["không hợp lệ"]} = errors_on(changeset)
      assert Accounts.get_user(user.id).role == "customer"

      assert {:error, blank_changeset} = Accounts.update_user_role(customer, "")
      assert "không được để trống" in errors_on(blank_changeset).role
    end

    test "role helpers and labels" do
      assert User.roles() == ["admin", "customer"]
      assert User.role_label("admin") == "Quản trị viên"
      assert User.role_label("customer") == "Khách hàng"
      assert User.role_label("other") == "other"
      refute User.admin?(nil)
      refute User.customer?(nil)
    end
  end
end
