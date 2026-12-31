defmodule MyStore.Orders.Delivery do
  @moduledoc """
  Configurable delivery methods and their flat shipping fees.

  Methods are configured under `config :my_store, :delivery_methods` as a list
  of maps with `:id`, `:label`, `:description` and `:fee` keys. The first
  configured method is used as the default.
  """

  @default_methods [
    %{
      id: "standard",
      label: "Giao hàng tiêu chuẩn",
      description: "Nhận hàng trong 2–4 ngày làm việc",
      fee: "30000"
    },
    %{
      id: "express",
      label: "Giao hàng nhanh",
      description: "Nhận hàng trong 1 ngày làm việc",
      fee: "60000"
    }
  ]

  @doc """
  Returns the configured delivery methods normalized to atom-keyed maps with
  `Decimal` fees.
  """
  def methods do
    :my_store
    |> Application.get_env(:delivery_methods, @default_methods)
    |> Enum.map(&normalize_method/1)
  end

  def method_ids do
    Enum.map(methods(), & &1.id)
  end

  def default_method do
    List.first(methods())
  end

  def default_id do
    case default_method() do
      nil -> nil
      method -> method.id
    end
  end

  def get(id) when is_binary(id) do
    Enum.find(methods(), &(&1.id == id))
  end

  def get(_id), do: nil

  def valid?(id) when is_binary(id), do: Enum.any?(methods(), &(&1.id == id))
  def valid?(_id), do: false

  def fee(id) do
    case get(id) do
      nil -> Decimal.new(0)
      method -> method.fee
    end
  end

  def label(id) do
    case get(id) do
      nil -> to_string(id)
      method -> method.label
    end
  end

  def description(id) do
    case get(id) do
      nil -> ""
      method -> method.description
    end
  end

  defp normalize_method(method) do
    %{
      id: to_string(fetch(method, :id, "standard")),
      label: to_string(fetch(method, :label, "Giao hàng")),
      description: to_string(fetch(method, :description, "")),
      fee: to_decimal(fetch(method, :fee, "0"))
    }
  end

  defp fetch(method, key, default) when is_map(method) do
    Map.get(method, key, Map.get(method, to_string(key), default))
  end

  defp fetch(_method, _key, default), do: default

  defp to_decimal(%Decimal{} = fee), do: fee
  defp to_decimal(fee) when is_integer(fee), do: Decimal.new(fee)

  defp to_decimal(fee) when is_binary(fee) do
    case Decimal.parse(String.trim(fee)) do
      {decimal, ""} -> decimal
      _ -> Decimal.new(0)
    end
  end

  defp to_decimal(_fee), do: Decimal.new(0)
end
