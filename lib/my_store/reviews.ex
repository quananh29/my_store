defmodule MyStore.Reviews do
  @moduledoc """
  Product reviews and ratings context: customer reviews, aggregate ratings and
  admin moderation.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Reviews.Review

  @reviews_per_page 10

  @doc """
  Lists visible reviews for a product, newest first.
  """
  def list_product_reviews(product_id) when is_integer(product_id) do
    Repo.all(
      from r in Review,
        where: r.product_id == ^product_id and r.status == "visible",
        order_by: [desc: r.inserted_at, desc: r.id]
    )
    |> Repo.preload(:user)
  end

  def list_product_reviews(_product_id), do: []

  def change_review(%Review{} = review, attrs \\ %{}) do
    Review.changeset(review, attrs)
  end

  def change_review_status(%Review{} = review, attrs \\ %{}) do
    Review.status_changeset(review, attrs)
  end

  @doc """
  Creates a review for a product by a user. A user may only review a product
  once; duplicate attempts return a changeset error.
  """
  def create_review(user_id, product_id, attrs)
      when is_integer(user_id) and is_integer(product_id) do
    changeset =
      %Review{user_id: user_id, product_id: product_id}
      |> Review.changeset(attrs)

    cond do
      not changeset.valid? ->
        {:error, %{changeset | action: :insert}}

      existing_review?(user_id, product_id) ->
        changeset =
          changeset
          |> Ecto.Changeset.add_error(
            :product_id,
            "bạn đã đánh giá sản phẩm này rồi"
          )
          |> Map.put(:action, :insert)

        {:error, changeset}

      true ->
        Repo.insert(changeset)
    end
  end

  def create_review(_user_id, _product_id, _attrs), do: {:error, :not_found}

  @doc """
  Fetches a user's review for a product, regardless of moderation status.
  """
  def get_user_review(user_id, product_id)
      when is_integer(user_id) and is_integer(product_id) do
    Repo.get_by(Review, user_id: user_id, product_id: product_id)
  end

  def get_user_review(_user_id, _product_id), do: nil

  @doc """
  Fetches a user's review scoped to a product, raising 404 when missing or
  owned by another user.
  """
  def get_user_review!(user_id, product_id, review_id) do
    with review_id when is_integer(review_id) <- parse_id(review_id),
         %Review{} = review <-
           Repo.get_by(Review, id: review_id, user_id: user_id, product_id: product_id) do
      review
    else
      _ -> raise Ecto.NoResultsError, queryable: Review
    end
  end

  def get_review!(id) do
    case parse_id(id) do
      nil -> raise Ecto.NoResultsError, queryable: Review
      review_id -> Repo.get!(Review, review_id)
    end
  end

  def update_review(%Review{} = review, attrs) do
    review
    |> Review.changeset(attrs)
    |> Repo.update()
  end

  def delete_review(%Review{} = review), do: Repo.delete(review)

  @doc """
  Updates a review's moderation status (`"visible"` or `"hidden"`).
  """
  def update_review_status(%Review{} = review, status) do
    changeset = Review.status_changeset(review, %{"status" => status})

    if changeset.valid? do
      Repo.update(changeset)
    else
      {:error, %{changeset | action: :update}}
    end
  end

  @doc """
  Returns aggregate rating stats for a product:
  `%{average: float | nil, count: integer}` including only visible reviews.
  """
  def rating_stats(product_id) when is_integer(product_id) do
    stats_for_products([product_id])
    |> Map.get(product_id, %{average: nil, count: 0})
  end

  def rating_stats(_product_id), do: %{average: nil, count: 0}

  @doc """
  Returns a map of product_id => `%{average: float, count: integer}` for the
  given product ids, counting only visible reviews.
  """
  def stats_for_products(product_ids) when is_list(product_ids) do
    ids = Enum.filter(product_ids, &is_integer/1)

    if ids == [] do
      %{}
    else
      Repo.all(
        from r in Review,
          where: r.product_id in ^ids and r.status == "visible",
          group_by: r.product_id,
          select: {r.product_id, count(r.id), avg(r.rating)}
      )
      |> Map.new(fn {product_id, count, average} ->
        {product_id, %{average: normalize_average(average), count: count}}
      end)
    end
  end

  def stats_for_products(_product_ids), do: %{}

  @doc """
  Lists reviews for the admin moderation screen with optional search by
  product/customer/comment and status filter (`visible` / `hidden`).
  """
  def list_reviews(params \\ %{}) do
    filters = normalize_filters(params)
    page = parse_positive_integer(param(params, "page"), 1)

    base_query =
      from r in Review,
        join: p in assoc(r, :product),
        join: u in assoc(r, :user)

    filtered_query = apply_review_filters(base_query, filters)
    total = Repo.one(from r in filtered_query, select: count(r.id))
    total_pages = max(ceil(total / @reviews_per_page), 1)
    page = page |> max(1) |> min(total_pages)

    reviews =
      filtered_query
      |> order_by([r], desc: r.inserted_at, desc: r.id)
      |> limit(@reviews_per_page)
      |> offset(^((page - 1) * @reviews_per_page))
      |> preload([r, p, u], product: p, user: u)
      |> Repo.all()

    %{
      reviews: reviews,
      page: page,
      per_page: @reviews_per_page,
      total: total,
      total_pages: total_pages,
      filters: filters
    }
  end

  def status_counts do
    Repo.all(
      from r in Review,
        group_by: r.status,
        select: {r.status, count(r.id)}
    )
    |> Map.new()
  end

  def total_review_count, do: Repo.aggregate(Review, :count)

  defp existing_review?(user_id, product_id) do
    Repo.exists?(
      from r in Review,
        where: r.user_id == ^user_id and r.product_id == ^product_id
    )
  end

  defp normalize_average(%Decimal{} = average) do
    average
    |> Decimal.to_float()
    |> Float.round(1)
  end

  defp normalize_average(average) when is_number(average),
    do: average |> Kernel.*(1.0) |> Float.round(1)

  defp normalize_average(_average), do: nil

  defp apply_review_filters(query, filters) do
    query
    |> filter_review_search(filters["q"])
    |> filter_review_status(filters["status"])
  end

  defp filter_review_search(query, ""), do: query

  defp filter_review_search(query, term) do
    pattern = "%" <> escape_like(term) <> "%"

    where(
      query,
      [r, p, u],
      ilike(p.product_name, ^pattern) or
        ilike(r.comment, ^pattern) or
        ilike(u.email, ^pattern) or
        ilike(u.name, ^pattern)
    )
  end

  defp filter_review_status(query, ""), do: query
  defp filter_review_status(query, status), do: where(query, [r], r.status == ^status)

  @review_param_atoms %{"q" => :q, "status" => :status, "page" => :page}

  defp param(params, key) when is_map(params) do
    Map.get(params, key) || Map.get(params, Map.get(@review_param_atoms, key))
  end

  defp normalize_filters(params) do
    %{
      "q" => (param(params, "q") || "") |> to_string() |> String.trim(),
      "status" => normalize_status_filter(param(params, "status"))
    }
  end

  defp normalize_status_filter(value) do
    status = value |> to_string() |> String.trim() |> String.downcase()
    if status in Review.statuses(), do: status, else: ""
  end

  defp parse_positive_integer(nil, default), do: default

  defp parse_positive_integer(value, default) do
    case Integer.parse(to_string(value)) do
      {integer, ""} when integer > 0 -> integer
      _ -> default
    end
  end

  defp parse_id(id) when is_integer(id), do: id

  defp parse_id(id) when is_binary(id) do
    case Integer.parse(String.trim(id)) do
      {integer, ""} when integer > 0 -> integer
      _ -> nil
    end
  end

  defp parse_id(_id), do: nil

  defp escape_like(term) do
    term
    |> String.replace("\\", "\\\\")
    |> String.replace("%", "\\%")
    |> String.replace("_", "\\_")
  end
end
