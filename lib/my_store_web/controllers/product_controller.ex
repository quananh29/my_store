defmodule MyStoreWeb.ProductController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog
  alias MyStore.Catalog.Product

  def index(conn, _params) do
    products = Catalog.list_products()
    render(conn, :index, page_title: "Quản lý sản phẩm", products: products)
  end

  def new(conn, _params) do
    changeset = Catalog.change_product(%Product{})
    render(conn, :new, page_title: "Thêm sản phẩm", form: to_form(changeset, as: "product"))
  end

  def create(conn, %{"product" => product_params}) do
    case Catalog.create_product(product_params) do
      {:ok, product} ->
        conn
        |> put_flash(:info, "Đã thêm sản phẩm thành công.")
        |> redirect(to: ~p"/admin/products/#{product}")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể tạo sản phẩm. Vui lòng kiểm tra lại thông tin.")
        |> render(:new,
          page_title: "Thêm sản phẩm",
          form: to_form(changeset, as: "product")
        )
    end
  end

  def show(conn, %{"id" => id}) do
    product = Catalog.get_product_by_id!(id)
    render(conn, :show, page_title: product.product_name, product: product)
  end

  def edit(conn, %{"id" => id}) do
    product = Catalog.get_product_by_id!(id)
    changeset = Catalog.change_product(product)

    render(conn, :edit,
      page_title: "Sửa sản phẩm",
      product: product,
      form: to_form(changeset, as: "product")
    )
  end

  def update(conn, %{"id" => id, "product" => product_params}) do
    product = Catalog.get_product_by_id!(id)

    case Catalog.update_product(product, product_params) do
      {:ok, product} ->
        conn
        |> put_flash(:info, "Đã cập nhật sản phẩm thành công.")
        |> redirect(to: ~p"/admin/products/#{product}")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể cập nhật sản phẩm. Vui lòng kiểm tra lại thông tin.")
        |> render(:edit,
          page_title: "Sửa sản phẩm",
          product: product,
          form: to_form(changeset, as: "product")
        )
    end
  end

  def delete(conn, %{"id" => id}) do
    product = Catalog.get_product_by_id!(id)
    {:ok, _product} = Catalog.delete_product(product)

    conn
    |> put_flash(:info, "Đã xoá sản phẩm.")
    |> redirect(to: ~p"/admin/products")
  end
end
