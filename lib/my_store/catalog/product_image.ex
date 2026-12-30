defmodule MyStore.Catalog.ProductImage do
  use Ecto.Schema
  import Ecto.Changeset

  schema "product_images" do
    field :file_path, :string
    field :position, :integer, default: 0

    belongs_to :product, MyStore.Catalog.Product

    timestamps(type: :utc_datetime)
  end

  def changeset(product_image, attrs) do
    product_image
    |> cast(attrs, [:product_id, :file_path, :position])
    |> validate_required([:product_id, :file_path, :position])
    |> validate_number(:position, greater_than_or_equal_to: 0)
  end
end
