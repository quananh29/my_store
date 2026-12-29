defmodule MyStore.CatalogFixtures do
  @moduledoc """
  This module defines test helpers for creating entities via the `MyStore.Catalog` context.
  """

  alias MyStore.Catalog

  def unique_product_name, do: "Sản phẩm #{System.unique_integer([:positive])}"

  def unique_sku, do: "SKU-#{System.unique_integer([:positive])}"

  def valid_product_attributes(attrs \\ %{}) do
    Enum.into(attrs, %{
      product_name: unique_product_name(),
      sku: unique_sku(),
      description: "Mô tả sản phẩm mẫu",
      warranty_months: 12,
      category: 1,
      brand: 1,
      price: "1000000",
      old_price: "1200000",
      stock_status: 0,
      stock_quantity: 100,
      new_status: 1,
      screen_size: ~s(6.7"),
      refresh_rate: "120Hz",
      ram: 8,
      storage: 256,
      installment: true
    })
  end

  def product_fixture(attrs \\ %{}) do
    {:ok, product} =
      attrs
      |> valid_product_attributes()
      |> Catalog.create_product()

    product
  end
end
