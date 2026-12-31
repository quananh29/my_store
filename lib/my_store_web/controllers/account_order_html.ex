defmodule MyStoreWeb.AccountOrderHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  import MyStoreWeb.OrderHTML,
    only: [
      order_quantity: 1,
      shipping_fee_label: 1,
      shipping_method_label: 1,
      status_badge_class: 1
    ]

  alias MyStore.Orders.Order

  embed_templates "account_order_html/*"
end
