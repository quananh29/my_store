defmodule MyStoreWeb.CheckoutHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Catalog.Product

  embed_templates "checkout_html/*"
end
