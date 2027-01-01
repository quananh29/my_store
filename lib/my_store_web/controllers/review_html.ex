defmodule MyStoreWeb.ReviewHTML do
  use MyStoreWeb, :html

  alias MyStore.Reviews.Review

  embed_templates "review_html/*"
end
