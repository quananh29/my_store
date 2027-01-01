defmodule MyStoreWeb.AdminReviewControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Reviews

  setup :register_and_log_in_admin

  test "redirects guests and blocks customers", %{user: _admin} do
    owner = user_fixture()
    product = product_fixture()
    review = review_fixture(owner, product)

    guest_conn = get(build_conn(), ~p"/admin/reviews")
    assert redirected_to(guest_conn) == ~p"/users/log-in"

    customer = user_fixture()
    customer_conn = build_conn() |> init_test_session(%{user_id: customer.id})

    conn = get(customer_conn, ~p"/admin/reviews")
    assert redirected_to(conn) == ~p"/"
    assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "không có quyền"

    hide_conn = put(customer_conn, ~p"/admin/reviews/#{review.id}/hide")
    assert redirected_to(hide_conn) == ~p"/"
    assert Reviews.get_review!(review.id).status == "visible"

    unhide_conn = put(customer_conn, ~p"/admin/reviews/#{review.id}/unhide")
    assert redirected_to(unhide_conn) == ~p"/"
  end

  describe "GET /admin/reviews" do
    test "lists all reviews with product, customer, rating and status", %{conn: conn} do
      product = product_fixture(%{product_name: "Review Admin Phone"})
      alice = user_fixture(%{email: "alice@example.com"})
      bob = user_fixture(%{email: "bob@example.com"})

      visible =
        review_fixture(alice, product, %{
          "rating" => 5,
          "comment" => "Sản phẩm đáng mua"
        })

      hidden =
        review_fixture(bob, product, %{
          "rating" => 1,
          "comment" => "Nội dung không phù hợp"
        })

      {:ok, _} = Reviews.update_review_status(hidden, "hidden")

      response = conn |> get(~p"/admin/reviews") |> html_response(200)

      assert response =~ "Quản lý đánh giá"
      assert response =~ "Tổng đánh giá"
      assert response =~ "Đang hiển thị"
      assert response =~ "Đã ẩn"
      assert response =~ product.product_name
      assert response =~ "alice@example.com"
      assert response =~ "bob@example.com"
      assert response =~ "Sản phẩm đáng mua"
      assert response =~ "Nội dung không phù hợp"
      assert response =~ "5/5"
      assert response =~ "1/5"
      assert response =~ "Đang hiển thị"
      assert response =~ "Đã ẩn"
      assert response =~ ~p"/admin/reviews/#{visible.id}/hide"
      assert response =~ ~p"/admin/reviews/#{hidden.id}/unhide"
      assert response =~ ~p"/products/#{product.id}"
      assert response =~ "Hiển thị 2 đánh giá"
    end

    test "searches and filters reviews", %{conn: conn} do
      product_a = product_fixture(%{product_name: "Galaxy Review Phone"})
      product_b = product_fixture(%{product_name: "iPhone Review Phone"})

      visible =
        review_fixture(user_fixture(%{email: "alice@example.com"}), product_a, %{
          "comment" => "Camera đẹp"
        })

      hidden =
        review_fixture(user_fixture(%{email: "bob@example.com"}), product_b, %{
          "comment" => "Pin yếu"
        })

      {:ok, _} = Reviews.update_review_status(hidden, "hidden")

      search_response = conn |> get(~p"/admin/reviews?q=galaxy") |> html_response(200)
      assert search_response =~ "Camera đẹp"
      refute search_response =~ "Pin yếu"

      customer_response = conn |> get(~p"/admin/reviews?q=bob@example.com") |> html_response(200)
      assert customer_response =~ "Pin yếu"
      refute customer_response =~ "Camera đẹp"

      hidden_response = conn |> get(~p"/admin/reviews?status=hidden") |> html_response(200)
      assert hidden_response =~ "Pin yếu"
      refute hidden_response =~ "Camera đẹp"
      assert hidden_response =~ ~p"/admin/reviews/#{hidden.id}/unhide"

      empty_response = conn |> get(~p"/admin/reviews?q=does-not-exist") |> html_response(200)
      assert empty_response =~ "Không tìm thấy đánh giá"
      assert empty_response =~ "Xem tất cả đánh giá"

      assert visible.id
    end
  end

  describe "PUT /admin/reviews/:id/hide" do
    test "hides a review and removes it from storefront ratings", %{conn: conn, user: admin} do
      product = product_fixture(%{product_name: "Hide Review Phone"})
      review = review_fixture(user_fixture(), product, %{"rating" => 5, "comment" => "Bị ẩn"})

      conn = conn |> put(~p"/admin/reviews/#{review.id}/hide")

      assert redirected_to(conn) == ~p"/admin/reviews"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã ẩn đánh giá"
      assert Reviews.get_review!(review.id).status == "hidden"

      admin_conn = build_conn() |> init_test_session(%{user_id: admin.id})

      admin_response =
        admin_conn |> get(~p"/admin/reviews?status=hidden") |> html_response(200)

      assert admin_response =~ "Bị ẩn"
      assert admin_response =~ "Đã ẩn"

      storefront_response = build_conn() |> get(~p"/products/#{product.id}") |> html_response(200)
      refute storefront_response =~ "Bị ẩn"
      assert storefront_response =~ "Chưa có đánh giá"
    end

    test "returns 404 for a missing review", %{conn: conn} do
      assert_error_sent 404, fn ->
        put(conn, ~p"/admin/reviews/999999/hide")
      end
    end
  end

  describe "PUT /admin/reviews/:id/unhide" do
    test "restores a hidden review to the storefront", %{conn: conn} do
      product = product_fixture(%{product_name: "Unhide Review Phone"})
      review = review_fixture(user_fixture(), product, %{"rating" => 4, "comment" => "Hiện lại"})
      {:ok, _} = Reviews.update_review_status(review, "hidden")

      conn = conn |> put(~p"/admin/reviews/#{review.id}/unhide")

      assert redirected_to(conn) == ~p"/admin/reviews"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã hiển thị lại đánh giá"
      assert Reviews.get_review!(review.id).status == "visible"

      storefront_response = build_conn() |> get(~p"/products/#{product.id}") |> html_response(200)
      assert storefront_response =~ "Hiện lại"
      assert storefront_response =~ "4.0/5 (1 đánh giá)"
    end

    test "returns 404 for a missing review", %{conn: conn} do
      assert_error_sent 404, fn ->
        put(conn, ~p"/admin/reviews/999999/unhide")
      end
    end
  end
end
