defmodule MyStore.Catalog.Product do
  use Ecto.Schema
  import Ecto.Changeset

  @categories [
    {"Điện thoại", 1},
    {"Máy tính bảng", 2},
    {"Phụ kiện", 3},
    {"Nhà thông minh", 4}
  ]

  @brands [
    {"Apple", 1},
    {"Samsung", 2},
    {"Xiaomi", 3},
    {"Hãng khác", 4}
  ]

  @stock_statuses [
    {"Còn hàng", 0},
    {"Hết hàng", 1},
    {"Hàng sắp về", 2}
  ]

  @new_statuses [
    {"Không", 0},
    {"Mới", 1}
  ]

  schema "products" do
    field :product_name, :string
    field :description, :string
    field :sku, :string
    field :warranty_months, :integer, default: 12
    field :category, :integer, default: 1
    field :price, :decimal, default: 0
    field :old_price, :decimal, default: 0
    field :stock_status, :integer, default: 0
    field :stock_quantity, :integer, default: 0
    field :new_status, :integer, default: 0
    field :screen_size, :string
    field :refresh_rate, :string
    field :ram, :integer, default: 2
    field :storage, :integer
    field :installment, :boolean, default: true
    field :brand, :integer, default: 1

    field :rating_average, :float, virtual: true
    field :review_count, :integer, virtual: true, default: 0

    has_many :images, MyStore.Catalog.ProductImage

    timestamps(type: :utc_datetime)
  end

  @required_fields [
    :product_name,
    :sku,
    :warranty_months,
    :category,
    :price,
    :old_price,
    :stock_status,
    :stock_quantity,
    :ram,
    :installment,
    :brand
  ]
  @optional_fields [:description, :new_status, :screen_size, :refresh_rate, :storage]

  def changeset(product, attrs) do
    product
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> update_change(:sku, &normalize_sku/1)
    |> validate_required(@required_fields, message: "không được để trống")
    |> validate_length(:product_name,
      min: 1,
      max: 200,
      message: "phải từ %{count} đến %{count} ký tự"
    )
    |> validate_length(:sku, min: 3, message: "quá ngắn")
    |> validate_length(:sku, max: 50, message: "quá dài")
    |> validate_format(:sku, ~r/^[A-Z0-9][A-Z0-9_-]*$/,
      message: "chỉ gồm chữ, số, gạch ngang hoặc gạch dưới"
    )
    |> validate_length(:description, max: 5000, message: "quá dài")
    |> validate_number(:warranty_months,
      greater_than_or_equal_to: 0,
      message: "phải lớn hơn hoặc bằng 0"
    )
    |> validate_number(:category, greater_than: 0, message: "phải lớn hơn 0")
    |> validate_number(:price, greater_than_or_equal_to: 0, message: "phải lớn hơn hoặc bằng 0")
    |> validate_number(:old_price,
      greater_than_or_equal_to: 0,
      message: "phải lớn hơn hoặc bằng 0"
    )
    |> validate_number(:stock_status,
      greater_than_or_equal_to: 0,
      message: "phải lớn hơn hoặc bằng 0"
    )
    |> validate_number(:new_status,
      greater_than_or_equal_to: 0,
      message: "phải lớn hơn hoặc bằng 0"
    )
    |> validate_number(:ram, greater_than: 0, message: "phải lớn hơn 0")
    |> validate_number(:storage, greater_than: 0, message: "phải lớn hơn 0")
    |> validate_number(:brand, greater_than: 0, message: "phải lớn hơn 0")
    |> unique_constraint(:product_name, message: "đã tồn tại")
    |> unique_constraint(:sku, message: "đã tồn tại")
  end

  defp normalize_sku(sku) when is_binary(sku) do
    sku |> String.trim() |> String.upcase()
  end

  defp normalize_sku(sku), do: sku

  @doc """
  Returns the primary image record for a product, or nil when no image was
  loaded/uploaded.
  """
  def primary_image(%__MODULE__{images: images}) when is_list(images) do
    Enum.find(images, &(&1.position == 0))
  end

  def primary_image(%__MODULE__{}), do: nil

  @doc """
  Returns gallery images (position > 0) sorted by position.
  """
  def gallery_images(%__MODULE__{images: images}) when is_list(images) do
    images
    |> Enum.filter(&(&1.position > 0))
    |> Enum.sort_by(& &1.position)
  end

  def gallery_images(%__MODULE__{}), do: []

  def category_options, do: @categories
  def brand_options, do: @brands
  def stock_status_options, do: @stock_statuses
  def new_status_options, do: @new_statuses

  def category_label(value), do: label(@categories, value)
  def brand_label(value), do: label(@brands, value)
  def stock_status_label(value), do: label(@stock_statuses, value)
  def new_status_label(value), do: label(@new_statuses, value)

  defp label(options, value) do
    case Enum.find(options, fn {_label, option_value} -> option_value == value end) do
      {label, _value} -> label
      nil -> if is_nil(value), do: "", else: to_string(value)
    end
  end
end
