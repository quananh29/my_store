defmodule MyStoreWeb.AccountAddressHTML do
  use MyStoreWeb, :html

  embed_templates "account_address_html/*"

  def address_summary(%MyStore.Addresses.Address{} = address) do
    MyStore.Addresses.Address.summary(address)
  end
end
