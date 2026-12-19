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
