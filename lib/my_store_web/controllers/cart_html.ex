defmodule MyStoreWeb.CartHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Cart
  alias MyStore.Catalog.Product

  embed_templates "cart_html/*"
end
