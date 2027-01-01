defmodule MyStoreWeb.ReviewController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog
  alias MyStore.Reviews

  def create(conn, %{"product_id" => product_id, "review" => review_params}) do
    user = conn.assigns.current_user
    product = Catalog.get_product_by_id!(product_id)

    case Reviews.create_review(user.id, product.id, review_params) do
      {:ok, _review} ->
        conn
        |> put_flash(:info, "Cảm ơn bạn đã gửi đánh giá sản phẩm!")
        |> redirect(to: ~p"/products/#{product.id}" <> "#reviews")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể gửi đánh giá. Vui lòng kiểm tra lại thông tin.")
        |> render_product(product, to_form(changeset, as: "review"))
    end
  end

  def create(conn, %{"product_id" => product_id}) do
    product = Catalog.get_product_by_id!(product_id)

    conn
    |> put_flash(:error, "Dữ liệu đánh giá không hợp lệ.")
    |> redirect(to: ~p"/products/#{product.id}" <> "#reviews")
  end

  def edit(conn, %{"product_id" => product_id, "id" => id}) do
    user = conn.assigns.current_user
    product = Catalog.get_product_by_id!(product_id)
    review = Reviews.get_user_review!(user.id, product.id, id)
    changeset = Reviews.change_review(review)

    render(conn, :edit,
      page_title: "Sửa đánh giá",
      product: product,
      review: review,
      form: to_form(changeset, as: "review")
    )
  end

  def update(conn, %{"product_id" => product_id, "id" => id, "review" => review_params}) do
    user = conn.assigns.current_user
    product = Catalog.get_product_by_id!(product_id)
    review = Reviews.get_user_review!(user.id, product.id, id)

    case Reviews.update_review(review, review_params) do
      {:ok, _review} ->
        conn
        |> put_flash(:info, "Đã cập nhật đánh giá.")
        |> redirect(to: ~p"/products/#{product.id}" <> "#reviews")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể cập nhật đánh giá. Vui lòng kiểm tra lại thông tin.")
        |> render(:edit,
          page_title: "Sửa đánh giá",
          product: product,
          review: review,
          form: to_form(changeset, as: "review")
        )
    end
  end

  def update(conn, %{"product_id" => product_id, "id" => id}) do
    product = Catalog.get_product_by_id!(product_id)

    conn
    |> put_flash(:error, "Dữ liệu đánh giá không hợp lệ.")
    |> redirect(to: ~p"/products/#{product.id}/reviews/#{id}/edit")
  end

  def delete(conn, %{"product_id" => product_id, "id" => id}) do
    user = conn.assigns.current_user
    product = Catalog.get_product_by_id!(product_id)
    review = Reviews.get_user_review!(user.id, product.id, id)

    case Reviews.delete_review(review) do
      {:ok, _review} ->
        conn
        |> put_flash(:info, "Đã xoá đánh giá.")
        |> redirect(to: ~p"/products/#{product.id}" <> "#reviews")

      {:error, _reason} ->
        conn
        |> put_flash(:error, "Không thể xoá đánh giá. Vui lòng thử lại.")
        |> redirect(to: ~p"/products/#{product.id}" <> "#reviews")
    end
  end

  defp render_product(conn, product, review_form) do
    user = conn.assigns[:current_user]

    conn
    |> put_view(MyStoreWeb.CatalogHTML)
    |> render(:show, %{
      page_title: product.product_name,
      product: product,
      related_products: Catalog.related_products(product, 4),
      reviews: Reviews.list_product_reviews(product.id),
      review_form: review_form,
      user_review: user && Reviews.get_user_review(user.id, product.id),
      current_user: user
    })
  end
end
