defmodule MyStoreWeb.AdminReviewHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Reviews.Review

  embed_templates "admin_review_html/*"

  def admin_reviews_path(filters \\ %{}, page \\ 1) do
    filters = filters || %{}

    params =
      filters
      |> Enum.reject(fn {key, value} ->
        key in ["page", :page] or value in [nil, ""]
      end)
      |> Enum.map(fn {key, value} -> {to_string(key), to_string(value)} end)
      |> maybe_put_page(page)

    case params do
      [] -> ~p"/admin/reviews"
      _ -> "/admin/reviews?" <> URI.encode_query(params)
    end
  end

  def page_numbers(current_page, total_pages) do
    first_page = max(current_page - 2, 1)
    last_page = min(current_page + 2, total_pages)
    Enum.to_list(first_page..last_page)
  end

  defp maybe_put_page(params, page) when page in [nil, 1], do: params

  defp maybe_put_page(params, page) when is_integer(page) and page > 1,
    do: [{"page", Integer.to_string(page)} | params]
end
