defmodule MyStoreWeb.Format do
  @moduledoc """
  Small formatting helpers used in HTML templates.
  """

  def price(nil), do: "—"

  def price(%Decimal{} = value) do
    value
    |> Decimal.round(0)
    |> Decimal.to_integer()
    |> format_integer()
    |> Kernel.<>("₫")
  end

  def price(value) when is_integer(value), do: format_integer(value) <> "₫"
  def price(value) when is_binary(value), do: value

  @doc """
  Returns the discount percentage when `old_price` is greater than `price`.
  """
  def discount_percent(%Decimal{} = price, %Decimal{} = old_price) do
    if Decimal.compare(old_price, price) == :gt and Decimal.compare(old_price, 0) == :gt do
      percent = round((1 - Decimal.to_float(price) / Decimal.to_float(old_price)) * 100)
      if percent > 0, do: percent, else: nil
    end
  end

  def discount_percent(_price, _old_price), do: nil

  def datetime(nil), do: "—"

  def datetime(%DateTime{} = dt) do
    dt
    |> DateTime.truncate(:second)
    |> Calendar.strftime("%d/%m/%Y %H:%M")
  end

  defp format_integer(value) do
    value
    |> Integer.to_string()
    |> String.reverse()
    |> String.graphemes()
    |> Enum.chunk_every(3)
    |> Enum.map_join(".", &Enum.join/1)
    |> String.reverse()
  end
end
