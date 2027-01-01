defmodule MyStoreWeb.AdminReviewController do
  use MyStoreWeb, :controller

  alias MyStore.Reviews

  def index(conn, params) do
    result = Reviews.list_reviews(params)

    render(conn, :index,
      page_title: "Quản lý đánh giá",
      reviews: result.reviews,
      pagination: result,
      filters: result.filters,
      status_counts: Reviews.status_counts(),
      total_review_count: Reviews.total_review_count()
    )
  end

  def hide(conn, %{"id" => id}) do
    update_status(conn, id, "hidden", "Đã ẩn đánh giá.")
  end

  def unhide(conn, %{"id" => id}) do
    update_status(conn, id, "visible", "Đã hiển thị lại đánh giá.")
  end

  defp update_status(conn, id, status, success_message) do
    review = Reviews.get_review!(id)

    case Reviews.update_review_status(review, status) do
      {:ok, _review} ->
        conn
        |> put_flash(:info, success_message)
        |> redirect(to: ~p"/admin/reviews")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Không thể cập nhật trạng thái đánh giá. Vui lòng thử lại.")
        |> redirect(to: ~p"/admin/reviews")
    end
  end
end
