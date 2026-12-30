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

  def adjustment_form_props(product, form) do
    initial = %{
      reason: form_value(form[:reason]) || "import",
      quantity: form_value(form[:quantity]) || "",
      note: form_value(form[:note]) || ""
    }

    errors =
      [:reason, :quantity, :note]
      |> Enum.map(fn field ->
        messages = form[field].errors |> Enum.map(&elem(&1, 0))
        {to_string(field), messages}
      end)
      |> Enum.reject(fn {_field, messages} -> messages == [] end)
      |> Map.new()

    Jason.encode!(%{
      action: ~p"/admin/inventory/#{product.id}/adjust",
      csrfToken: get_csrf_token(),
      initial: initial,
      errors: errors
    })
  end

  defp form_value(%Phoenix.HTML.FormField{value: value}), do: form_value(value)
  defp form_value(nil), do: nil
  defp form_value(value) when is_binary(value), do: value
  defp form_value(value), do: to_string(value)
end
