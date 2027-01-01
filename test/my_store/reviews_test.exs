defmodule MyStore.ReviewsTest do
  use MyStore.DataCase

  alias MyStore.Catalog
  alias MyStore.Reviews
  alias MyStore.Reviews.Review

  describe "creating reviews" do
    test "creates a visible review with user and product associations" do
      user = user_fixture()
      product = product_fixture()

      assert {:ok, %Review{} = review} =
               Reviews.create_review(
                 user.id,
                 product.id,
                 valid_review_attributes(%{"rating" => 4})
               )

      assert review.product_id == product.id
      assert review.user_id == user.id
      assert review.rating == 4
      assert review.comment == "Sản phẩm rất tốt, đóng gói cẩn thận."
      assert review.status == "visible"
    end

    test "trims the comment" do
      user = user_fixture()
      product = product_fixture()

      assert {:ok, review} =
               Reviews.create_review(user.id, product.id, %{
                 "rating" => 5,
                 "comment" => "   Rất đáng mua   "
               })

      assert review.comment == "Rất đáng mua"
    end

    test "validates rating and comment" do
      user = user_fixture()
      product = product_fixture()

      assert {:error, %Ecto.Changeset{} = blank} =
               Reviews.create_review(user.id, product.id, %{"rating" => "", "comment" => ""})

      blank_errors = errors_on(blank)
      assert "không được để trống" in blank_errors.rating
      assert "không được để trống" in blank_errors.comment

      for rating <- [0, 6, -1, 10] do
        assert {:error, changeset} =
                 Reviews.create_review(user.id, product.id, %{
                   "rating" => rating,
                   "comment" => "Nội dung hợp lệ"
                 })

        assert "phải từ 1 đến 5 sao" in errors_on(changeset).rating
      end

      assert {:error, short} =
               Reviews.create_review(user.id, product.id, %{
                 "rating" => 5,
                 "comment" => "OK"
               })

      assert "quá ngắn" in errors_on(short).comment

      assert {:error, long} =
               Reviews.create_review(user.id, product.id, %{
                 "rating" => 5,
                 "comment" => String.duplicate("x", 2001)
               })

      assert "quá dài" in errors_on(long).comment
      assert Repo.aggregate(Review, :count) == 0
    end

    test "allows only one review per user per product" do
      user = user_fixture()
      other_user = user_fixture()
      product = product_fixture()
      other_product = product_fixture()

      assert {:ok, _review} =
               Reviews.create_review(user.id, product.id, valid_review_attributes())

      assert {:error, %Ecto.Changeset{} = duplicate} =
               Reviews.create_review(user.id, product.id, valid_review_attributes())

      assert "bạn đã đánh giá sản phẩm này rồi" in errors_on(duplicate).product_id
      assert Repo.aggregate(Review, :count) == 1

      assert {:ok, _} =
               Reviews.create_review(other_user.id, product.id, valid_review_attributes())

      assert {:ok, _} =
               Reviews.create_review(user.id, other_product.id, valid_review_attributes())

      assert Repo.aggregate(Review, :count) == 3
    end

    test "rejects invalid user/product ids" do
      product = product_fixture()

      assert {:error, :not_found} =
               Reviews.create_review(nil, product.id, valid_review_attributes())

      assert {:error, :not_found} =
               Reviews.create_review(1, "bad", valid_review_attributes())
    end
  end

  describe "listing and fetching reviews" do
    test "lists only visible product reviews newest first with user preloaded" do
      product = product_fixture()
      other_product = product_fixture()
      alice = user_fixture(%{email: "alice@example.com"})
      bob = user_fixture(%{email: "bob@example.com"})

      first =
        review_fixture(alice, product, %{"rating" => 5, "comment" => "Rất tốt"})

      charlie = user_fixture(%{email: "charlie@example.com"})

      hidden =
        review_fixture(bob, product, %{"rating" => 1, "comment" => "Bị ẩn"})

      {:ok, _} = Reviews.update_review_status(hidden, "hidden")
      review_fixture(bob, other_product)

      second =
        review_fixture(charlie, product, %{"rating" => 4, "comment" => "Khá tốt"})

      reviews = Reviews.list_product_reviews(product.id)
      assert Enum.map(reviews, & &1.id) == [second.id, first.id]
      assert Enum.all?(reviews, &(&1.user != nil))
      assert Reviews.list_product_reviews("bad") == []
    end

    test "gets a user's review for a product and scopes ownership" do
      alice = user_fixture()
      bob = user_fixture()
      product = product_fixture()
      other_product = product_fixture()
      review = review_fixture(alice, product)

      assert Reviews.get_user_review(alice.id, product.id).id == review.id
      assert Reviews.get_user_review(bob.id, product.id) == nil
      assert Reviews.get_user_review(alice.id, other_product.id) == nil
      assert Reviews.get_user_review(nil, nil) == nil

      assert Reviews.get_user_review!(alice.id, product.id, review.id).id == review.id
      assert Reviews.get_user_review!(alice.id, product.id, to_string(review.id)).id == review.id

      assert_raise Ecto.NoResultsError, fn ->
        Reviews.get_user_review!(bob.id, product.id, review.id)
      end

      assert_raise Ecto.NoResultsError, fn ->
        Reviews.get_user_review!(alice.id, other_product.id, review.id)
      end

      assert_raise Ecto.NoResultsError, fn ->
        Reviews.get_user_review!(alice.id, product.id, "bad")
      end

      assert Reviews.get_review!(review.id).id == review.id

      assert_raise Ecto.NoResultsError, fn ->
        Reviews.get_review!("bad")
      end

      assert_raise Ecto.NoResultsError, fn ->
        Reviews.get_review!(999_999)
      end
    end
  end

  describe "updating and deleting reviews" do
    test "updates rating and comment while keeping status" do
      user = user_fixture()
      product = product_fixture()
      review = review_fixture(user, product, %{"rating" => 3, "comment" => "Bình thường"})
      {:ok, hidden} = Reviews.update_review_status(review, "hidden")

      assert {:ok, updated} =
               Reviews.update_review(hidden, %{
                 "rating" => 5,
                 "comment" => "  Sau khi dùng thử thấy rất tốt  "
               })

      assert updated.rating == 5
      assert updated.comment == "Sau khi dùng thử thấy rất tốt"
      assert updated.status == "hidden"
    end

    test "returns validation errors when updating with invalid content" do
      review = review_fixture(user_fixture(), product_fixture())

      assert {:error, %Ecto.Changeset{} = changeset} =
               Reviews.update_review(review, %{"rating" => 9, "comment" => ""})

      errors = errors_on(changeset)
      assert "phải từ 1 đến 5 sao" in errors.rating
      assert "không được để trống" in errors.comment
      assert Reviews.get_review!(review.id).rating == 5
    end

    test "changes moderation status" do
      review = review_fixture(user_fixture(), product_fixture())

      assert {:ok, hidden} = Reviews.update_review_status(review, "hidden")
      assert hidden.status == "hidden"

      assert {:ok, visible} = Reviews.update_review_status(hidden, "visible")
      assert visible.status == "visible"

      assert {:error, %Ecto.Changeset{} = changeset} =
               Reviews.update_review_status(review, "deleted")

      assert "không hợp lệ" in errors_on(changeset).status
    end

    test "deletes a review" do
      review = review_fixture(user_fixture(), product_fixture())
      assert {:ok, deleted} = Reviews.delete_review(review)
      assert deleted.id == review.id
      assert_raise Ecto.NoResultsError, fn -> Reviews.get_review!(review.id) end
    end

    test "change helpers build changesets" do
      review = review_fixture(user_fixture(), product_fixture())
      assert %Ecto.Changeset{} = Reviews.change_review(review)
      assert %Ecto.Changeset{} = Reviews.change_review_status(review)
    end
  end

  describe "ratings and aggregates" do
    test "rating_stats/1 averages only visible reviews rounded to one decimal" do
      product = product_fixture()
      other = user_fixture()
      users = for _ <- 1..4, do: user_fixture()

      review_fixture(Enum.at(users, 0), product, %{"rating" => 5})
      review_fixture(Enum.at(users, 1), product, %{"rating" => 4})
      review_fixture(Enum.at(users, 2), product, %{"rating" => 4})

      hidden =
        review_fixture(Enum.at(users, 3), product, %{"rating" => 1})

      {:ok, _} = Reviews.update_review_status(hidden, "hidden")
      review_fixture(other, product)

      stats = Reviews.rating_stats(product.id)
      assert stats.count == 4
      assert_in_delta stats.average, 4.5, 0.001
      assert Reviews.rating_stats("bad") == %{average: nil, count: 0}
      assert Reviews.rating_stats(999_999) == %{average: nil, count: 0}
    end

    test "stats_for_products/1 returns stats for multiple products" do
      first = product_fixture()
      second = product_fixture()
      third = product_fixture()
      user1 = user_fixture()
      user2 = user_fixture()

      review_fixture(user1, first, %{"rating" => 5})
      review_fixture(user2, first, %{"rating" => 4})
      review_fixture(user1, second, %{"rating" => 3})
      hidden = review_fixture(user2, second, %{"rating" => 5})
      {:ok, _} = Reviews.update_review_status(hidden, "hidden")

      stats = Reviews.stats_for_products([first.id, second.id, third.id])
      assert stats[first.id] == %{average: 4.5, count: 2}
      assert stats[second.id] == %{average: 3.0, count: 1}
      refute Map.has_key?(stats, third.id)
      assert Reviews.stats_for_products([]) == %{}
      assert Reviews.stats_for_products(nil) == %{}
    end

    test "catalog helpers attach rating average and review count to products" do
      product = product_fixture(%{product_name: "Rated Phone"})
      related_product = product_fixture(%{product_name: "Related Phone", category: 1})
      user1 = user_fixture()
      user2 = user_fixture()
      review_fixture(user1, product, %{"rating" => 5})
      review_fixture(user2, product, %{"rating" => 4})
      review_fixture(user1, related_product, %{"rating" => 3})

      loaded = Catalog.get_product!(product.id)
      assert loaded.review_count == 2
      assert_in_delta loaded.rating_average, 4.5, 0.001

      [from_search] = Catalog.search_products(%{"q" => "Rated Phone"}).products
      assert from_search.review_count == 2
      assert_in_delta from_search.rating_average, 4.5, 0.001

      recent = Catalog.list_recent_products(5)
      recent_product = Enum.find(recent, &(&1.id == product.id))
      assert recent_product.review_count == 2
      assert_in_delta recent_product.rating_average, 4.5, 0.001

      related = Catalog.related_products(product, 5)
      assert [%{id: related_id, review_count: 1, rating_average: 3.0}] = related
      assert related_id == related_product.id
    end
  end

  describe "admin review listing" do
    test "lists reviews newest first with pagination info and status counts" do
      product = product_fixture(%{product_name: "Admin Review Phone"})
      other_product = product_fixture(%{product_name: "Other Review Phone"})
      first = review_fixture(user_fixture(%{email: "first@example.com"}), product)

      second =
        review_fixture(user_fixture(%{email: "second@example.com"}), other_product, %{
          "rating" => 3,
          "comment" => "Tạm ổn"
        })

      {:ok, hidden} = Reviews.update_review_status(second, "hidden")

      result = Reviews.list_reviews(%{})
      assert result.total == 2
      assert result.page == 1
      assert result.per_page == 10
      assert result.total_pages == 1
      assert result.filters == %{"q" => "", "status" => ""}
      assert Enum.map(result.reviews, & &1.id) == [hidden.id, first.id]
      assert Enum.all?(result.reviews, &(&1.product != nil and &1.user != nil))
      assert Reviews.status_counts() == %{"visible" => 1, "hidden" => 1}
      assert Reviews.total_review_count() == 2
    end

    test "filters by search term across product, customer and comment" do
      product = product_fixture(%{product_name: "Galaxy S24 Ultra"})
      other_product = product_fixture(%{product_name: "iPhone 15"})

      matching =
        review_fixture(user_fixture(%{email: "alice@example.com"}), product, %{
          "comment" => "Camera tuyệt vời"
        })

      review_fixture(user_fixture(%{email: "bob@example.com"}), other_product, %{
        "comment" => "Pin lâu"
      })

      assert Enum.map(Reviews.list_reviews(%{"q" => "galaxy"}).reviews, & &1.id) == [
               matching.id
             ]

      assert Enum.map(Reviews.list_reviews(%{"q" => "alice"}).reviews, & &1.id) == [
               matching.id
             ]

      assert Enum.map(Reviews.list_reviews(%{"q" => "camera"}).reviews, & &1.id) == [
               matching.id
             ]

      assert Reviews.list_reviews(%{"q" => "%"}).reviews == []
    end

    test "filters by status and ignores invalid status values" do
      product = product_fixture()
      visible = review_fixture(user_fixture(), product)
      hidden = review_fixture(user_fixture(), product)
      {:ok, hidden} = Reviews.update_review_status(hidden, "hidden")

      assert Enum.map(Reviews.list_reviews(%{"status" => "visible"}).reviews, & &1.id) == [
               visible.id
             ]

      assert Enum.map(Reviews.list_reviews(%{"status" => "hidden"}).reviews, & &1.id) == [
               hidden.id
             ]

      invalid = Reviews.list_reviews(%{"status" => "deleted"})
      assert invalid.filters["status"] == ""
      assert invalid.total == 2
    end

    test "paginates ten reviews per page and clamps out-of-range pages" do
      product = product_fixture()

      reviews =
        for index <- 1..11 do
          user = user_fixture()
          review_fixture(user, product, %{"comment" => "Đánh giá số #{index}"})
        end

      first_page = Reviews.list_reviews(%{"page" => "1"})
      assert first_page.total == 11
      assert first_page.total_pages == 2
      assert length(first_page.reviews) == 10

      second_page = Reviews.list_reviews(%{"page" => "2"})
      assert second_page.page == 2
      assert [only] = second_page.reviews
      assert only.id == Enum.at(reviews, 0).id

      clamped = Reviews.list_reviews(%{"page" => "99"})
      assert clamped.page == 2
      assert length(clamped.reviews) == 1
    end
  end
end
