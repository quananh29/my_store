defmodule MyStore.Reviews.Review do
  use Ecto.Schema
  import Ecto.Changeset

  @statuses ~w(visible hidden)

  @rating_options [
    {"5 sao - Rất tốt", 5},
    {"4 sao - Tốt", 4},
    {"3 sao - Bình thường", 3},
    {"2 sao - Không hài lòng", 2},
    {"1 sao - Rất tệ", 1}
  ]

  schema "reviews" do
    field :rating, :integer
    field :comment, :string
    field :status, :string, default: "visible"

    belongs_to :product, MyStore.Catalog.Product
    belongs_to :user, MyStore.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def statuses, do: @statuses
  def rating_options, do: @rating_options

  def status_label("visible"), do: "Đang hiển thị"
  def status_label("hidden"), do: "Đã ẩn"
  def status_label(status), do: status

  def user_display_name(%__MODULE__{user: %{name: name, email: email}}) do
    if name in [nil, ""], do: email, else: name
  end

  def user_display_name(_review), do: "Khách hàng"

  @doc """
  Validates review content (rating and comment). Product/user/status are not
  cast from user input; they are assigned by the context.
  """
  def changeset(review, attrs \\ %{}) do
    review
    |> cast(attrs, [:rating, :comment])
    |> update_change(:comment, &trim/1)
    |> validate_required([:rating, :comment], message: "không được để trống")
    |> validate_inclusion(:rating, 1..5, message: "phải từ 1 đến 5 sao")
    |> validate_length(:comment, min: 3, message: "quá ngắn")
    |> validate_length(:comment, max: 2000, message: "quá dài")
    |> unique_constraint(:product_id,
      name: :reviews_product_id_user_id_index,
      message: "bạn đã đánh giá sản phẩm này rồi"
    )
    |> foreign_key_constraint(:product_id, message: "không tồn tại")
    |> foreign_key_constraint(:user_id, message: "không tồn tại")
  end

  @doc """
  Changeset used by admins to change moderation status.
  """
  def status_changeset(review, attrs \\ %{}) do
    review
    |> cast(attrs, [:status], empty_values: [])
    |> validate_required([:status], message: "không được để trống")
    |> validate_inclusion(:status, @statuses, message: "không hợp lệ")
  end

  defp trim(value) when is_binary(value), do: String.trim(value)
  defp trim(value), do: value
end
