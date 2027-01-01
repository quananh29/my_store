defmodule MyStore.Catalog do
  @moduledoc """
  The Catalog context. Provides CRUD operations, search and browsing helpers
  for store products.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Storage
  alias MyStore.Catalog.{Product, ProductImage}

  @per_page 9

  @doc """
  Lists all products, newest first. Used by the admin product management page.
  """
  def list_products do
    Repo.all(from p in Product, order_by: [desc: p.inserted_at, desc: p.id])
    |> Repo.preload(:images)
  end

  def list_recent_products(limit \\ 8) do
    Repo.all(
      from p in Product,
        order_by: [desc: p.inserted_at, desc: p.id],
        limit: ^limit
    )
    |> Repo.preload(:images)
    |> with_review_stats()
  end

  def discounted_products(limit \\ 5) do
    Repo.all(
      from p in Product,
        where: p.old_price > p.price,
        order_by: [desc: p.inserted_at, desc: p.id],
        limit: ^limit
    )
    |> Repo.preload(:images)
    |> with_review_stats()
  end

  def related_products(%Product{} = product, limit \\ 4) do
    Repo.all(
      from p in Product,
        where: p.category == ^product.category and p.id != ^product.id,
        order_by: [desc: p.inserted_at, desc: p.id],
        limit: ^limit
    )
    |> Repo.preload(:images)
    |> with_review_stats()
  end

  @doc """
  Searches and filters products for the public storefront catalog.

  Supported params (string or atom keys):
    * `"q"` - case-insensitive product name search
    * `"category"` - category id
    * `"brand"` - brand id
    * `"min_price"` / `"max_price"` - price range
    * `"sort"` - `"newest"` (default), `"price_asc"`, `"price_desc"`, `"name_asc"`
    * `"page"` - page number (1-based)
  """
  def search_products(params \\ %{}) do
    filters = normalize_filters(params)
    page = parse_positive_integer(param(params, "page"), 1)

    base_query =
      Product
      |> apply_filters(filters)

    total = Repo.aggregate(base_query, :count, :id)
    total_pages = max(ceil(total / @per_page), 1)
    page = page |> max(1) |> min(total_pages)

    products =
      base_query
      |> apply_sort(filters["sort"])
      |> limit(@per_page)
      |> offset(^((page - 1) * @per_page))
      |> Repo.all()
      |> Repo.preload(:images)
      |> with_review_stats()

    %{
      products: products,
      page: page,
      per_page: @per_page,
      total: total,
      total_pages: total_pages,
      filters: filters
    }
  end

  def sort_options do
    [
      {"newest", "Mới nhất"},
      {"price_asc", "Giá thấp đến cao"},
      {"price_desc", "Giá cao đến thấp"},
      {"name_asc", "Tên A-Z"}
    ]
  end

  def category_counts do
    Repo.all(
      from p in Product,
        group_by: p.category,
        select: {p.category, count(p.id)}
    )
    |> Map.new()
  end

  def brand_counts do
    Repo.all(
      from p in Product,
        group_by: p.brand,
        select: {p.brand, count(p.id)}
    )
    |> Map.new()
  end

  def get_product(id) do
    case Repo.get(Product, id) do
      nil -> nil
      product -> product |> Repo.preload(:images) |> with_review_stats()
    end
  end

  def get_product!(id) do
    Product
    |> Repo.get!(id)
    |> Repo.preload(:images)
    |> with_review_stats()
  end

  @doc """
  Fetches a product from a path id, raising `Ecto.NoResultsError` (404) for
  malformed ids as well as missing records.
  """
  def get_product_by_id!(id) do
    case Integer.parse(to_string(id)) do
      {integer_id, ""} -> get_product!(integer_id)
      _ -> raise Ecto.NoResultsError, queryable: Product
    end
  end

  def create_product(attrs \\ %{}) do
    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert()
  end

  def update_product(%Product{} = product, attrs) do
    product
    |> Product.changeset(attrs)
    |> Repo.update()
  end

  def delete_product(%Product{} = product) do
    images = Repo.all(from i in ProductImage, where: i.product_id == ^product.id)
    result = Repo.delete(product)

    if match?({:ok, _product}, result) do
      Enum.each(images, &Storage.delete_image(&1.file_path))
    end

    result
  end

  @doc """
  Replaces the product's primary image (position 0), deleting the previous
  file after the new image is stored successfully.
  """
  def replace_primary_image(%Product{} = product, %Plug.Upload{} = upload) do
    with {:ok, file_path} <- Storage.store_image(upload) do
      existing = Repo.get_by(ProductImage, product_id: product.id, position: 0)

      result =
        if existing do
          existing
          |> ProductImage.changeset(%{file_path: file_path})
          |> Repo.update()
        else
          %ProductImage{}
          |> ProductImage.changeset(%{
            product_id: product.id,
            file_path: file_path,
            position: 0
          })
          |> Repo.insert()
        end

      case result do
        {:ok, image} ->
          if existing, do: Storage.delete_image(existing.file_path)
          {:ok, image}

        {:error, changeset} ->
          Storage.delete_image(file_path)
          {:error, changeset}
      end
    end
  end

  @doc """
  Appends a gallery image (position >= 1) to the product.
  """
  def add_gallery_image(%Product{} = product, %Plug.Upload{} = upload) do
    with {:ok, file_path} <- Storage.store_image(upload) do
      position = next_gallery_position(product)

      result =
        %ProductImage{}
        |> ProductImage.changeset(%{
          product_id: product.id,
          file_path: file_path,
          position: position
        })
        |> Repo.insert()

      case result do
        {:ok, image} ->
          {:ok, image}

        {:error, changeset} ->
          Storage.delete_image(file_path)
          {:error, changeset}
      end
    end
  end

  def delete_primary_image(%Product{} = product) do
    case Repo.get_by(ProductImage, product_id: product.id, position: 0) do
      nil ->
        :ok

      image ->
        {:ok, _image} = Repo.delete(image)
        Storage.delete_image(image.file_path)
        :ok
    end
  end

  def delete_gallery_image(%Product{} = product, image_id) do
    with {id, ""} <- Integer.parse(to_string(image_id)),
         %ProductImage{position: position} = image
         when position > 0 <-
           Repo.get_by(ProductImage, id: id, product_id: product.id) do
      {:ok, _image} = Repo.delete(image)
      Storage.delete_image(image.file_path)
      :ok
    else
      _ -> :ok
    end
  end

  def delete_gallery_images(%Product{} = product, image_ids) do
    image_ids
    |> List.wrap()
    |> Enum.each(&delete_gallery_image(product, &1))
  end

  defp with_review_stats(%Product{} = product) do
    [product]
    |> with_review_stats()
    |> hd()
  end

  defp with_review_stats(products) when is_list(products) do
    stats = MyStore.Reviews.stats_for_products(Enum.map(products, & &1.id))

    Enum.map(products, fn product ->
      case Map.get(stats, product.id) do
        nil ->
          %{product | rating_average: nil, review_count: 0}

        %{average: average, count: count} ->
          %{product | rating_average: average, review_count: count}
      end
    end)
  end

  defp next_gallery_position(%Product{} = product) do
    max_position =
      Repo.one(
        from i in ProductImage,
          where: i.product_id == ^product.id,
          select: max(i.position)
      )

    (max_position || 0) + 1
  end

  def change_product(%Product{} = product, attrs \\ %{}) do
    Product.changeset(product, attrs)
  end

  defp apply_filters(query, filters) do
    query
    |> filter_search(filters["q"])
    |> filter_integer(:category, filters["category"])
    |> filter_integer(:brand, filters["brand"])
    |> filter_min_price(filters["min_price"])
    |> filter_max_price(filters["max_price"])
  end

  defp filter_search(query, ""), do: query

  defp filter_search(query, term) do
    pattern = "%" <> escape_like(term) <> "%"
    where(query, [p], ilike(p.product_name, ^pattern) or ilike(p.sku, ^pattern))
  end

  defp filter_integer(query, _field, ""), do: query

  defp filter_integer(query, field, value) do
    case Integer.parse(value) do
      {integer, ""} -> where(query, [p], field(p, ^field) == ^integer)
      _ -> query
    end
  end

  defp filter_min_price(query, "") do
    query
  end

  defp filter_min_price(query, value) do
    case Decimal.cast(value) do
      {:ok, decimal} -> where(query, [p], p.price >= ^decimal)
      :error -> query
    end
  end

  defp filter_max_price(query, "") do
    query
  end

  defp filter_max_price(query, value) do
    case Decimal.cast(value) do
      {:ok, decimal} -> where(query, [p], p.price <= ^decimal)
      :error -> query
    end
  end

  defp apply_sort(query, "price_asc"), do: order_by(query, [p], asc: p.price, desc: p.id)
  defp apply_sort(query, "price_desc"), do: order_by(query, [p], desc: p.price, desc: p.id)
  defp apply_sort(query, "name_asc"), do: order_by(query, [p], asc: p.product_name, desc: p.id)
  defp apply_sort(query, _newest), do: order_by(query, [p], desc: p.inserted_at, desc: p.id)

  defp normalize_filters(params) do
    %{
      "q" => (param(params, "q") || "") |> to_string() |> String.trim(),
      "category" => normalize_integer_string(param(params, "category")),
      "brand" => normalize_integer_string(param(params, "brand")),
      "min_price" => normalize_decimal_string(param(params, "min_price")),
      "max_price" => normalize_decimal_string(param(params, "max_price")),
      "sort" => normalize_sort(param(params, "sort"))
    }
  end

  defp normalize_integer_string(nil), do: ""

  defp normalize_integer_string(value) do
    case Integer.parse(to_string(value)) do
      {integer, ""} when integer > 0 -> Integer.to_string(integer)
      _ -> ""
    end
  end

  defp normalize_decimal_string(nil), do: ""

  defp normalize_decimal_string(value) do
    string = value |> to_string() |> String.trim()

    case Decimal.cast(string) do
      {:ok, decimal} ->
        if Decimal.compare(decimal, 0) != :lt, do: Decimal.to_string(decimal, :normal), else: ""

      :error ->
        ""
    end
  end

  defp normalize_sort(value) do
    value = to_string(value || "newest")

    if value in Enum.map(sort_options(), &elem(&1, 0)), do: value, else: "newest"
  end

  defp parse_positive_integer(nil, default), do: default

  defp parse_positive_integer(value, default) do
    case Integer.parse(to_string(value)) do
      {integer, ""} when integer > 0 -> integer
      _ -> default
    end
  end

  @param_atoms %{
    "q" => :q,
    "category" => :category,
    "brand" => :brand,
    "min_price" => :min_price,
    "max_price" => :max_price,
    "sort" => :sort,
    "page" => :page
  }

  defp param(params, key) when is_map(params) do
    Map.get(params, key) || Map.get(params, Map.get(@param_atoms, key))
  end

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
