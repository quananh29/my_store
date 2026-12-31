defmodule MyStoreWeb.OrderHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Orders.Order

  embed_templates "order_html/*"

  def status_badge_class("pending"), do: "badge-amber"
  def status_badge_class("confirmed"), do: "badge-blue"
  def status_badge_class("shipping"), do: "badge-blue"
  def status_badge_class("completed"), do: "badge-green"
  def status_badge_class("cancelled"), do: "badge-red"
  def status_badge_class(_status), do: "badge-neutral"

  def shipping_fee_label(%Decimal{} = fee) do
    if Decimal.equal?(fee, Decimal.new(0)), do: "Miễn phí", else: price(fee)
  end

  def shipping_method_label(method), do: Order.shipping_method_label(method)

  def order_quantity(%{items: items}) do
    Enum.reduce(items, 0, fn item, total -> total + item.quantity end)
  end
end
