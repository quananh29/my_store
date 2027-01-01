defmodule MyStore.ReviewFixtures do
  @moduledoc """
  Helpers for creating product reviews in tests.
  """

  alias MyStore.Reviews

  def valid_review_attributes(attrs \\ %{}) do
    Map.merge(
      %{
        "rating" => 5,
        "comment" => "Sản phẩm rất tốt, đóng gói cẩn thận."
      },
      attrs
    )
  end

  def review_fixture(user, product, attrs \\ %{}) do
    {:ok, review} =
      Reviews.create_review(user.id, product.id, valid_review_attributes(attrs))

    review
  end
end
