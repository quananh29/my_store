defmodule MyStoreWeb.CatalogHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Cart
  alias MyStore.Catalog.Product
  alias MyStore.Reviews.Review

  embed_templates "catalog_html/*"

  def page_numbers(current_page, total_pages) do
    first_page = max(current_page - 2, 1)
    last_page = min(current_page + 2, total_pages)
    Enum.to_list(first_page..last_page)
  end

  def review_form_error(form) do
    case form.errors[:product_id] do
      {message, _opts} -> message
      _ -> nil
    end
  end

  def gallery_island?(product) do
    Product.primary_image(product) != nil or Product.gallery_images(product) != []
  end

  def gallery_island_json(product) do
    primary = Product.primary_image(product)
    gallery = Product.gallery_images(product)

    images =
      [primary | gallery]
      |> Enum.reject(&is_nil/1)
      |> Enum.map(fn image ->
        %{
          src: image.file_path,
          alt: "#{product.product_name} - ảnh #{image.position + 1}"
        }
      end)

    new_badge =
      if product.new_status == 1, do: [%{label: "Hàng mới", variant: "blue"}], else: []

    discount = discount_percent(product.price, product.old_price)

    discount_badge =
      if discount, do: [%{label: "-#{discount}%", variant: "red"}], else: []

    Jason.encode!(%{
      productName: product.product_name,
      images: images,
      badges: new_badge ++ discount_badge
    })
  end
end
