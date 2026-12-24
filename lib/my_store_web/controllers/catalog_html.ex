defmodule MyStoreWeb.CatalogHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Cart
  alias MyStore.Catalog.Product

  embed_templates "catalog_html/*"

  def page_numbers(current_page, total_pages) do
    first_page = max(current_page - 2, 1)
    last_page = min(current_page + 2, total_pages)
    Enum.to_list(first_page..last_page)
  end
end
