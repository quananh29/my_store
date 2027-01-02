defmodule MyStore.Coupons do
  @moduledoc """
  Discount coupon context: coupon CRUD, validation and discount calculation.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Coupons.Coupon

  @doc """
  Lists all coupons newest first for the admin area.
  """
  def list_coupons do
    Repo.all(from c in Coupon, order_by: [desc: c.inserted_at, desc: c.id])
  end

  def get_coupon(id) do
    case parse_id(id) do
      nil -> nil
      coupon_id -> Repo.get(Coupon, coupon_id)
    end
  end

  def get_coupon!(id) do
    get_coupon(id) || raise Ecto.NoResultsError, queryable: Coupon
  end

  def get_coupon_by_code(code) do
    normalized = Coupon.normalize_code(code)
    if normalized == "", do: nil, else: Repo.get_by(Coupon, code: normalized)
  end

  def change_coupon(%Coupon{} = coupon, attrs \\ %{}) do
    Coupon.changeset(coupon, attrs)
  end

  def create_coupon(attrs \\ %{}) do
    %Coupon{}
    |> Coupon.changeset(attrs)
    |> Repo.insert()
  end

  def update_coupon(%Coupon{} = coupon, attrs) do
    coupon
    |> Coupon.changeset(attrs)
    |> Repo.update()
  end

  def delete_coupon(%Coupon{} = coupon), do: Repo.delete(coupon)

  @doc """
  Validates a coupon code for a given order subtotal without locking the
  coupon row. Returns `{:ok, %{coupon: coupon, code: code, discount: amount}}`
  or `{:error, reason}`.
  """
  def validate(code, subtotal, today \\ Date.utc_today()) do
    normalized = Coupon.normalize_code(code)

    if normalized == "" do
      {:error, :blank}
    else
      case get_coupon_by_code(normalized) do
        nil ->
          {:error, :not_found}

        %Coupon{} = coupon ->
          with {:ok, discount} <- validate_coupon(coupon, subtotal, today) do
            {:ok, %{coupon: coupon, code: coupon.code, discount: discount}}
          end
      end
    end
  end

  @doc """
  Checks coupon eligibility against a subtotal and computes the discount.
  Pure function (no database access), useful for tests and calculations.
  """
  def validate_coupon(%Coupon{} = coupon, subtotal, today \\ Date.utc_today()) do
    cond do
      not coupon.active ->
        {:error, :inactive}

      expired?(coupon, today) ->
        {:error, :expired}

      exhausted?(coupon) ->
        {:error, :exhausted}

      below_minimum?(coupon, subtotal) ->
        {:error, {:below_minimum, coupon.min_order_amount}}

      true ->
        {:ok, calculate_discount(coupon, subtotal)}
    end
  end

  @doc """
  Locks the coupon row inside a transaction, validates it, increments usage
  and returns the discount details. Used by order placement so max uses cannot
  be exceeded concurrently and usage rolls back if the order fails.
  """
  def apply_for_order(repo, code, subtotal, today \\ Date.utc_today()) do
    normalized = Coupon.normalize_code(code)

    if normalized == "" do
      {:error, :blank}
    else
      coupon =
        repo.one(
          from c in Coupon,
            where: c.code == ^normalized,
            lock: "FOR UPDATE"
        )

      case coupon do
        nil ->
          {:error, :not_found}

        %Coupon{} = coupon ->
          with {:ok, discount} <- validate_coupon(coupon, subtotal, today) do
            updated =
              coupon
              |> Ecto.Changeset.change(used_count: coupon.used_count + 1)
              |> repo.update!()

            {:ok, %{coupon: updated, code: updated.code, discount: discount}}
          end
      end
    end
  end

  @doc """
  Computes the discount amount for a coupon against a subtotal, capped at the
  subtotal so an order total never becomes negative.
  """
  def calculate_discount(%Coupon{} = coupon, subtotal) do
    subtotal = to_decimal(subtotal)

    discount =
      case coupon.discount_type do
        "percent" ->
          subtotal
          |> Decimal.mult(coupon.value)
          |> Decimal.div(100)
          |> Decimal.round(2)

        _fixed ->
          coupon.value
      end

    discount
    |> Decimal.round(2)
    |> min_decimal(subtotal)
    |> max_decimal(Decimal.new(0))
  end

  def error_message(:blank), do: "Vui lòng nhập mã giảm giá."
  def error_message(:not_found), do: "Mã giảm giá không tồn tại."
  def error_message(:inactive), do: "Mã giảm giá đã ngừng hoạt động."
  def error_message(:expired), do: "Mã giảm giá đã hết hạn."
  def error_message(:exhausted), do: "Mã giảm giá đã hết lượt sử dụng."

  def error_message({:below_minimum, amount}) do
    "Đơn hàng tối thiểu #{format_amount(amount)} để áp dụng mã giảm giá."
  end

  def error_message(_reason), do: "Mã giảm giá không hợp lệ."

  def expired?(%Coupon{expires_at: nil}, _today), do: false
  def expired?(%Coupon{expires_at: expires_at}, today), do: Date.compare(expires_at, today) == :lt

  def exhausted?(%Coupon{max_uses: nil}), do: false

  def exhausted?(%Coupon{max_uses: max_uses, used_count: used_count}),
    do: used_count >= max_uses

  defp below_minimum?(%Coupon{min_order_amount: min_amount}, subtotal) do
    Decimal.compare(to_decimal(subtotal), to_decimal(min_amount)) == :lt
  end

  defp to_decimal(%Decimal{} = value), do: value
  defp to_decimal(value) when is_integer(value), do: Decimal.new(value)
  defp to_decimal(value) when is_binary(value), do: Decimal.new(value)
  defp to_decimal(_value), do: Decimal.new(0)

  defp min_decimal(%Decimal{} = first, %Decimal{} = second) do
    if Decimal.compare(first, second) == :gt, do: second, else: first
  end

  defp max_decimal(%Decimal{} = first, %Decimal{} = second) do
    if Decimal.compare(first, second) == :lt, do: second, else: first
  end

  defp format_amount(%Decimal{} = amount) do
    amount
    |> Decimal.round(0)
    |> Decimal.to_integer()
    |> Integer.to_string()
    |> String.reverse()
    |> String.graphemes()
    |> Enum.chunk_every(3)
    |> Enum.map_join(".", &Enum.join/1)
    |> String.reverse()
    |> Kernel.<>("₫")
  end

  defp parse_id(id) when is_integer(id) and id > 0, do: id

  defp parse_id(id) when is_binary(id) do
    case Integer.parse(String.trim(id)) do
      {integer, ""} when integer > 0 -> integer
      _ -> nil
    end
  end

  defp parse_id(_id), do: nil
end
