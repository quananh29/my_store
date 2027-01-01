defmodule MyStoreWeb.CatalogController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog
  alias MyStore.Catalog.Product
  alias MyStore.Reviews
  alias MyStore.Reviews.Review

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
    user = conn.assigns[:current_user]
    review_changeset = Reviews.change_review(%Review{})

    render(conn, :show,
      page_title: product.product_name,
      product: product,
      related_products: Catalog.related_products(product, 4),
      reviews: Reviews.list_product_reviews(product.id),
      review_form: to_form(review_changeset, as: "review"),
      user_review: user && Reviews.get_user_review(user.id, product.id),
      current_user: user
    )
  end
end
