defmodule MyStoreWeb.CheckoutHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format
  import MyStoreWeb.OrderHTML, only: [shipping_fee_label: 1]

  alias MyStore.Catalog.Product
  alias MyStore.Orders.Delivery

  embed_templates "checkout_html/*"

  def delivery_method_options do
    Enum.map(Delivery.methods(), fn method ->
      {"#{method.label} (+#{price(method.fee)})", method.id}
    end)
  end

  def delivery_fees_json do
    Delivery.methods()
    |> Map.new(fn method -> {method.id, Decimal.to_string(method.fee)} end)
    |> Jason.encode!()
  end

  def saved_address_label(address) do
    default = if address.is_default, do: " (Mặc định)", else: ""
    "#{address.recipient_name} — #{address.phone} — #{address.address}#{default}"
  end
end
