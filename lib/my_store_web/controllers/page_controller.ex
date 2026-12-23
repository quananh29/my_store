defmodule MyStoreWeb.PageController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog
  alias MyStore.Catalog.Product

  def home(conn, _params) do
    render(conn, :home,
      page_title: "Trang chủ",
      recent_products: Catalog.list_recent_products(10),
      discounted_products: Catalog.discounted_products(5),
      category_counts: Catalog.category_counts(),
      brand_counts: Catalog.brand_counts(),
      categories: Product.category_options(),
      brands: Product.brand_options()
    )
  end
end
