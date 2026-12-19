defmodule MyStore.Catalog do
  @moduledoc """
  The Catalog context. Provides CRUD operations for store products.
  """

  import Ecto.Query, warn: false

  alias MyStore.Repo
  alias MyStore.Catalog.Product

  def list_products do
    Repo.all(from p in Product, order_by: [desc: p.inserted_at, desc: p.id])
  end

  def list_recent_products(limit \\ 8) do
    Repo.all(
      from p in Product,
        order_by: [desc: p.inserted_at, desc: p.id],
        limit: ^limit
    )
  end

  def get_product(id), do: Repo.get(Product, id)
  def get_product!(id), do: Repo.get!(Product, id)

  def create_product(attrs \\ %{}) do
    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert()
  end

  def update_product(%Product{} = product, attrs) do
    product
    |> Product.changeset(attrs)
    |> Repo.update()
  end

  def delete_product(%Product{} = product), do: Repo.delete(product)

  def change_product(%Product{} = product, attrs \\ %{}) do
    Product.changeset(product, attrs)
  end
end
