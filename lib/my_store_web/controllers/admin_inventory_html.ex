defmodule MyStoreWeb.AdminInventoryHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Catalog.Product
  alias MyStore.Inventory
  alias MyStore.Inventory.StockMovement

  embed_templates "admin_inventory_html/*"

  def format_delta(delta) when delta > 0, do: "+#{delta}"
  def format_delta(delta), do: to_string(delta)

  def movement_class(delta) when delta > 0, do: "movement-in"
  def movement_class(_delta), do: "movement-out"

  def category_label(value), do: Product.category_label(value)
  def stock_status_label(value), do: Product.stock_status_label(value)
end
