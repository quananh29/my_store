defmodule MyStore.AddressFixtures do
  @moduledoc """
  Helpers for creating customer addresses in tests.
  """

  alias MyStore.Addresses

  def valid_address_attributes(attrs \\ %{}) do
    Map.merge(
      %{
        "recipient_name" => "Nguyễn Văn A",
        "phone" => "0901234567",
        "address" => "123 Đường Lê Lợi, Quận 1, TP.HCM"
      },
      attrs
    )
  end

  def address_fixture(user, attrs \\ %{}) do
    {:ok, address} =
      Addresses.create_address(user.id, valid_address_attributes(attrs))

    address
  end
end
