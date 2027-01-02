defmodule MyStore.Orders.Order do
  use Ecto.Schema
  import Ecto.Changeset

  @statuses ~w(pending confirmed shipping completed cancelled)
  @payment_methods ~w(cod)

  @status_transitions %{
    "pending" => ["confirmed", "cancelled"],
    "confirmed" => ["shipping", "cancelled"],
    "shipping" => ["completed", "cancelled"],
    "completed" => [],
    "cancelled" => []
  }

  schema "orders" do
    field :order_code, :string
    field :status, :string, default: "pending"
    field :customer_name, :string
    field :customer_email, :string
    field :customer_phone, :string
    field :shipping_address, :string
    field :note, :string
    field :payment_method, :string, default: "cod"
    field :shipping_method, :string, default: "standard"
    field :subtotal, :decimal, default: 0
    field :shipping_fee, :decimal, default: 0
    field :coupon_code, :string
    field :discount_amount, :decimal, default: 0
    field :total, :decimal, default: 0

    belongs_to :user, MyStore.Accounts.User
    has_many :items, MyStore.Orders.OrderItem

    timestamps(type: :utc_datetime)
  end

  def statuses, do: @statuses
  def payment_methods, do: @payment_methods

  def status_options do
    Enum.map(@statuses, fn status -> {status_label(status), status} end)
  end

  @doc """
  Returns the statuses an order may transition to from the given status.
  """
  def allowed_next_statuses(status), do: Map.get(@status_transitions, status, [])

  @doc """
  Returns the current status plus the statuses it may transition to,
  preserving the current status first.
  """
  def selectable_statuses(status) do
    [status | allowed_next_statuses(status)]
    |> Enum.uniq()
  end

  @doc """
  Checks whether moving between two statuses is allowed. Staying on the same
  status is treated as a no-op.
  """
  def transition_allowed?(from, to) do
    from in @statuses and to in @statuses and
      (from == to or to in allowed_next_statuses(from))
  end

  def status_label("pending"), do: "Chờ xác nhận"
  def status_label("confirmed"), do: "Đã xác nhận"
  def status_label("shipping"), do: "Đang giao hàng"
  def status_label("completed"), do: "Hoàn thành"
  def status_label("cancelled"), do: "Đã huỷ"
  def status_label(status), do: status

  def payment_method_label("cod"), do: "Thanh toán khi nhận hàng (COD)"
  def payment_method_label(method), do: method

  def shipping_method_label(method) do
    case MyStore.Orders.Delivery.get(method) do
      nil -> to_string(method)
      delivery_method -> delivery_method.label
    end
  end

  @doc """
  Validates customer/shipping details for checkout.

  Options:
    * `:user_id` - associate the order with a logged-in user
  """
  def checkout_changeset(order, attrs, opts \\ []) do
    order
    |> cast(attrs, [
      :customer_name,
      :customer_email,
      :customer_phone,
      :shipping_address,
      :note,
      :payment_method,
      :shipping_method
    ])
    |> put_user_id(Keyword.get(opts, :user_id))
    |> validate_required(
      [
        :customer_name,
        :customer_email,
        :customer_phone,
        :shipping_address,
        :payment_method,
        :shipping_method
      ],
      message: "không được để trống"
    )
    |> update_change(:customer_email, &normalize_email/1)
    |> validate_format(:customer_email, ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/,
      message: "không đúng định dạng"
    )
    |> validate_format(:customer_phone, ~r/^[0-9+\-\s().]+$/, message: "không hợp lệ")
    |> validate_length(:customer_name, min: 2, message: "quá ngắn")
    |> validate_length(:customer_name, max: 100, message: "quá dài")
    |> validate_length(:customer_phone, min: 8, message: "quá ngắn")
    |> validate_length(:customer_phone, max: 20, message: "quá dài")
    |> validate_length(:shipping_address, min: 5, message: "quá ngắn")
    |> validate_length(:shipping_address, max: 300, message: "quá dài")
    |> validate_length(:note, max: 1000, message: "quá dài")
    |> validate_inclusion(:payment_method, @payment_methods, message: "không được hỗ trợ")
    |> validate_inclusion(:shipping_method, MyStore.Orders.Delivery.method_ids(),
      message: "không được hỗ trợ"
    )
    |> put_change(:status, "pending")
  end

  @doc """
  Returns a changeset for updating the status of an existing order.
  """
  def status_changeset(order, attrs \\ %{}) do
    order
    |> cast(attrs, [:status], empty_values: [])
    |> validate_required([:status], message: "không được để trống")
    |> validate_change(:status, fn :status, value ->
      if is_binary(value) and String.trim(value) == "" do
        [status: "không được để trống"]
      else
        []
      end
    end)
    |> validate_inclusion(:status, @statuses, message: "không hợp lệ")
  end

  defp put_user_id(changeset, nil), do: changeset
  defp put_user_id(changeset, user_id), do: put_change(changeset, :user_id, user_id)

  defp normalize_email(email) do
    email |> String.trim() |> String.downcase()
  end
end
