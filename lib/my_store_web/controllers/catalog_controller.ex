defmodule MyStoreWeb.CatalogController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog
  alias MyStore.Catalog.Product

  def index(conn, params) do
    result = Catalog.search_products(params)

    render(conn, :index,
      page_title: "Sản phẩm",
      products: result.products,
      pagination: result,
      filters: result.filters,
      categories: Product.category_options(),
      brands: Product.brand_options(),
      category_counts: Catalog.category_counts(),
      brand_counts: Catalog.brand_counts(),
      sort_options: Catalog.sort_options()
    )
  end

  def show(conn, %{"id" => id}) do
    product = Catalog.get_product_by_id!(id)

    render(conn, :show,
      page_title: product.product_name,
      product: product,
      related_products: Catalog.related_products(product, 4)
    )
  end
end
