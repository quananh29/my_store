defmodule MyStoreWeb.Api.ProductController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog

  def index(conn, _params) do
    products = Catalog.list_products()
    json(conn, %{data: Enum.map(products, &serialize/1)})
  end

  def show(conn, %{"id" => id}) do
    case Catalog.get_product(id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "not_found"})

      product ->
        json(conn, %{data: serialize(product)})
    end
  end

  def create(conn, params) do
    case Catalog.create_product(product_params(params)) do
      {:ok, product} ->
        conn
        |> put_status(:created)
        |> json(%{data: serialize(product)})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: errors_to_map(changeset)})
    end
  end

  def update(conn, %{"id" => id} = params) do
    case Catalog.get_product(id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "not_found"})

      product ->
        case Catalog.update_product(product, product_params(params)) do
          {:ok, product} ->
            json(conn, %{data: serialize(product)})

          {:error, changeset} ->
            conn
            |> put_status(:unprocessable_entity)
            |> json(%{errors: errors_to_map(changeset)})
        end
    end
  end

  def delete(conn, %{"id" => id}) do
    case Catalog.get_product(id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "not_found"})

      product ->
        {:ok, _product} = Catalog.delete_product(product)
        send_resp(conn, :no_content, "")
    end
  end

  defp product_params(%{"product" => params}) when is_map(params), do: params
  defp product_params(params) when is_map(params), do: Map.drop(params, ["id"])

  defp serialize(product) do
    %{
      id: product.id,
      product_name: product.product_name,
      description: product.description,
      sku: product.sku,
      warranty_months: product.warranty_months,
      category: product.category,
      price: decimal_string(product.price),
      old_price: decimal_string(product.old_price),
      stock_status: product.stock_status,
      new_status: product.new_status,
      screen_size: product.screen_size,
      refresh_rate: product.refresh_rate,
      ram: product.ram,
      storage: product.storage,
      installment: product.installment,
      brand: product.brand,
      inserted_at: iso8601(product.inserted_at),
      updated_at: iso8601(product.updated_at)
    }
  end

  defp iso8601(nil), do: nil
  defp iso8601(%DateTime{} = dt), do: DateTime.to_iso8601(dt)

  defp decimal_string(%Decimal{} = value) do
    string = value |> Decimal.round(2) |> Decimal.to_string(:normal)

    case String.split(string, ".") do
      [_integer, fraction] when byte_size(fraction) == 2 -> string
      [_integer, fraction] -> string <> String.duplicate("0", 2 - byte_size(fraction))
      [_integer] -> string <> ".00"
    end
  end

  defp errors_to_map(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Regex.replace(~r"%{(\w+)}", msg, fn _, key ->
        opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
      end)
    end)
  end
end
