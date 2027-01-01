defmodule MyStoreWeb.ReviewControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Repo
  alias MyStore.Reviews
  alias MyStore.Reviews.Review

  defp authed_conn(user) do
    build_conn() |> init_test_session(%{user_id: user.id})
  end

  defp valid_review_params(overrides \\ %{}) do
    Map.merge(
      %{
        "rating" => "5",
        "comment" => "Sản phẩm tuyệt vời, đáng mua."
      },
      overrides
    )
  end

  describe "product detail reviews and rating display" do
    test "guests see rating summary, visible reviews and a login prompt", %{conn: conn} do
      product = product_fixture(%{product_name: "Reviewed Phone"})
      alice = user_fixture(%{email: "alice@example.com"})
      bob = user_fixture(%{email: "bob@example.com"})
      visible = review_fixture(alice, product, %{"rating" => 5, "comment" => "Quá tốt"})
      hidden = review_fixture(bob, product, %{"rating" => 1, "comment" => "Nội dung bị ẩn"})
      {:ok, _} = Reviews.update_review_status(hidden, "hidden")

      response = conn |> get(~p"/products/#{product.id}") |> html_response(200)

      assert response =~ "Đánh giá sản phẩm"
      assert response =~ "5.0/5 (1 đánh giá)"
      assert response =~ "Quá tốt"
      assert response =~ "alice@example.com"
      assert response =~ "Đăng nhập"
      assert response =~ ~p"/users/log-in"
      refute response =~ "Nội dung bị ẩn"
      refute response =~ "Viết đánh giá của bạn"
      assert visible.id
    end

    test "catalog cards and product detail show average rating and review count", %{conn: conn} do
      product = product_fixture(%{product_name: "Rated Catalog Phone"})
      first = user_fixture()
      second = user_fixture()
      hidden_user = user_fixture()
      review_fixture(first, product, %{"rating" => 5})
      review_fixture(second, product, %{"rating" => 4})
      hidden = review_fixture(hidden_user, product, %{"rating" => 1})
      {:ok, _} = Reviews.update_review_status(hidden, "hidden")

      catalog_response = conn |> get(~p"/catalog") |> html_response(200)
      assert catalog_response =~ product.product_name
      assert catalog_response =~ "4.5/5 (2 đánh giá)"

      detail_response = conn |> get(~p"/products/#{product.id}") |> html_response(200)
      assert detail_response =~ "4.5/5 (2 đánh giá)"
      assert detail_response =~ "★★★★★"
      assert detail_response =~ "★"
    end

    test "logged-in customers without a review see the review form", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()

      response =
        authed_conn(user) |> get(~p"/products/#{product.id}") |> html_response(200)

      assert response =~ "Viết đánh giá của bạn"
      assert response =~ ~p"/products/#{product.id}/reviews"
      assert response =~ ~s(name="review[rating]")
      assert response =~ ~s(name="review[comment]")
      refute response =~ "Đánh giá của bạn"
    end

    test "customers with a review see their own review, edit and delete actions", %{conn: _conn} do
      user = user_fixture(%{email: "owner@example.com"})
      product = product_fixture()
      review = review_fixture(user, product, %{"rating" => 4, "comment" => "Của tôi"})

      response =
        authed_conn(user) |> get(~p"/products/#{product.id}") |> html_response(200)

      assert response =~ "Đánh giá của bạn"
      assert response =~ "Của tôi"
      assert response =~ "Đang hiển thị"
      assert response =~ ~p"/products/#{product.id}/reviews/#{review.id}/edit"
      assert response =~ ~p"/products/#{product.id}/reviews/#{review.id}"
      refute response =~ "Viết đánh giá của bạn"
    end

    test "hidden own reviews are still shown to their owner with hidden status", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()
      review = review_fixture(user, product, %{"comment" => "Đánh giá đang bị ẩn"})
      {:ok, _} = Reviews.update_review_status(review, "hidden")

      response =
        authed_conn(user) |> get(~p"/products/#{product.id}") |> html_response(200)

      assert response =~ "Đánh giá của bạn"
      assert response =~ "Đã ẩn"
      assert response =~ "Đánh giá đang bị ẩn"
      assert response =~ "Chưa có đánh giá"
    end
  end

  describe "authentication" do
    test "guests cannot create, edit, update or delete reviews" do
      user = user_fixture()
      product = product_fixture()
      review = review_fixture(user, product)

      create_conn =
        post(build_conn(), ~p"/products/#{product.id}/reviews", %{
          "review" => valid_review_params()
        })

      assert redirected_to(create_conn) == ~p"/users/log-in"

      edit_conn = get(build_conn(), ~p"/products/#{product.id}/reviews/#{review.id}/edit")
      assert redirected_to(edit_conn) == ~p"/users/log-in"

      update_conn =
        put(build_conn(), ~p"/products/#{product.id}/reviews/#{review.id}", %{
          "review" => valid_review_params()
        })

      assert redirected_to(update_conn) == ~p"/users/log-in"

      delete_conn = delete(build_conn(), ~p"/products/#{product.id}/reviews/#{review.id}")
      assert redirected_to(delete_conn) == ~p"/users/log-in"

      assert Repo.aggregate(Review, :count) == 1
    end
  end

  describe "POST /products/:product_id/reviews" do
    test "creates a review and redirects back to the product", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()

      conn =
        authed_conn(user)
        |> post(~p"/products/#{product.id}/reviews", %{
          "review" => valid_review_params(%{"rating" => "4"})
        })

      assert redirected_to(conn) == "/products/#{product.id}#reviews"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Cảm ơn bạn đã gửi đánh giá"

      review = Repo.one(Review)
      assert review.user_id == user.id
      assert review.product_id == product.id
      assert review.rating == 4
      assert review.comment == "Sản phẩm tuyệt vời, đáng mua."
      assert review.status == "visible"
    end

    test "renders validation errors and keeps the product page", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()

      conn =
        authed_conn(user)
        |> post(~p"/products/#{product.id}/reviews", %{
          "review" => %{"rating" => "0", "comment" => "OK"}
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể gửi đánh giá"
      assert response =~ "phải từ 1 đến 5 sao"
      assert response =~ "quá ngắn"
      assert response =~ product.product_name
      assert Repo.aggregate(Review, :count) == 0
    end

    test "prevents duplicate reviews by the same user for the same product", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()
      review_fixture(user, product)

      conn =
        authed_conn(user)
        |> post(~p"/products/#{product.id}/reviews", %{
          "review" => valid_review_params(%{"comment" => "Đánh giá lần hai"})
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể gửi đánh giá"
      assert response =~ "bạn đã đánh giá sản phẩm này rồi"
      assert Repo.aggregate(Review, :count) == 1
    end

    test "redirects with an error when review params are missing", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()

      conn = authed_conn(user) |> post(~p"/products/#{product.id}/reviews", %{})

      assert redirected_to(conn) == "/products/#{product.id}#reviews"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Dữ liệu đánh giá không hợp lệ"
      assert Repo.aggregate(Review, :count) == 0
    end

    test "returns 404 for a missing product", %{conn: _conn} do
      user = user_fixture()

      assert_error_sent 404, fn ->
        post(authed_conn(user), ~p"/products/999999/reviews", %{
          "review" => valid_review_params()
        })
      end
    end
  end

  describe "GET /products/:product_id/reviews/:id/edit" do
    test "renders the edit form for the review owner", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()
      review = review_fixture(user, product, %{"rating" => 3, "comment" => "Bình thường"})

      response =
        authed_conn(user)
        |> get(~p"/products/#{product.id}/reviews/#{review.id}/edit")
        |> html_response(200)

      assert response =~ "Sửa đánh giá"
      assert response =~ product.product_name
      assert response =~ "Bình thường"
      assert response =~ ~s(name="review[rating]")
      assert response =~ ~s(name="review[comment]")
      assert response =~ ~p"/products/#{product.id}/reviews/#{review.id}"
    end

    test "returns 404 for another customer's review or wrong product", %{conn: _conn} do
      owner = user_fixture()
      other = user_fixture()
      product = product_fixture()
      other_product = product_fixture()
      review = review_fixture(owner, product)

      assert_error_sent 404, fn ->
        get(
          authed_conn(other),
          ~p"/products/#{product.id}/reviews/#{review.id}/edit"
        )
      end

      assert_error_sent 404, fn ->
        get(
          authed_conn(owner),
          ~p"/products/#{other_product.id}/reviews/#{review.id}/edit"
        )
      end
    end
  end

  describe "PUT /products/:product_id/reviews/:id" do
    test "updates the owner's review", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()
      review = review_fixture(user, product)

      conn =
        authed_conn(user)
        |> put(~p"/products/#{product.id}/reviews/#{review.id}", %{
          "review" => %{"rating" => "2", "comment" => "Sau khi dùng thấy không ổn"}
        })

      assert redirected_to(conn) == "/products/#{product.id}#reviews"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã cập nhật đánh giá"

      updated = Reviews.get_review!(review.id)
      assert updated.rating == 2
      assert updated.comment == "Sau khi dùng thấy không ổn"
    end

    test "renders validation errors without updating", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()
      review = review_fixture(user, product)

      conn =
        authed_conn(user)
        |> put(~p"/products/#{product.id}/reviews/#{review.id}", %{
          "review" => %{"rating" => "8", "comment" => ""}
        })

      response = html_response(conn, 200)
      assert response =~ "Không thể cập nhật đánh giá"
      assert response =~ "phải từ 1 đến 5 sao"
      assert response =~ "không được để trống"
      assert Reviews.get_review!(review.id).rating == 5
    end

    test "redirects with an error when params are missing", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()
      review = review_fixture(user, product)

      conn =
        authed_conn(user)
        |> put(~p"/products/#{product.id}/reviews/#{review.id}", %{})

      assert redirected_to(conn) ==
               ~p"/products/#{product.id}/reviews/#{review.id}/edit"

      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Dữ liệu đánh giá không hợp lệ"
    end

    test "returns 404 for another customer's review", %{conn: _conn} do
      owner = user_fixture()
      other = user_fixture()
      product = product_fixture()
      review = review_fixture(owner, product)

      assert_error_sent 404, fn ->
        put(authed_conn(other), ~p"/products/#{product.id}/reviews/#{review.id}", %{
          "review" => valid_review_params()
        })
      end
    end
  end

  describe "DELETE /products/:product_id/reviews/:id" do
    test "deletes the owner's review", %{conn: _conn} do
      user = user_fixture()
      product = product_fixture()
      review = review_fixture(user, product)

      conn =
        authed_conn(user) |> delete(~p"/products/#{product.id}/reviews/#{review.id}")

      assert redirected_to(conn) == "/products/#{product.id}#reviews"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã xoá đánh giá"
      assert Repo.aggregate(Review, :count) == 0
    end

    test "returns 404 for another customer's review", %{conn: _conn} do
      owner = user_fixture()
      other = user_fixture()
      product = product_fixture()
      review = review_fixture(owner, product)

      assert_error_sent 404, fn ->
        delete(authed_conn(other), ~p"/products/#{product.id}/reviews/#{review.id}")
      end

      assert Repo.aggregate(Review, :count) == 1
    end
  end
end
