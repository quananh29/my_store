defmodule MyStoreWeb.ProductHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Catalog.Product
  alias MyStore.Inventory

  embed_templates "product_html/*"

  def category_label(value), do: Product.category_label(value)
  def brand_label(value), do: Product.brand_label(value)
  def stock_status_label(value), do: Product.stock_status_label(value)
  def new_status_label(value), do: Product.new_status_label(value)
end
