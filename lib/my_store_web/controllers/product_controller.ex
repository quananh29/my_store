defmodule MyStoreWeb.ProductController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog
  alias MyStore.Catalog.Product
  alias MyStore.Storage

  def index(conn, _params) do
    products = Catalog.list_products()
    render(conn, :index, page_title: "Quản lý sản phẩm", products: products)
  end

  def new(conn, _params) do
    changeset = Catalog.change_product(%Product{})
    render(conn, :new, page_title: "Thêm sản phẩm", form: to_form(changeset, as: "product"))
  end

  def create(conn, %{"product" => product_params}) do
    main_upload = upload_param(product_params["main_image"])
    gallery_uploads = gallery_uploads(product_params["gallery_images"])

    case validate_uploads(main_upload, gallery_uploads) do
      :ok ->
        case Catalog.create_product(product_params) do
          {:ok, product} ->
            case save_uploaded_images(product, main_upload, gallery_uploads) do
              {:ok, product} ->
                conn
                |> put_flash(:info, "Đã thêm sản phẩm thành công.")
                |> redirect(to: ~p"/admin/products/#{product.id}")

              {:error, reason} ->
                conn
                |> put_flash(:error, "Không thể lưu ảnh: #{Storage.error_message(reason)}")
                |> redirect(to: ~p"/admin/products/#{product.id}/edit")
            end

          {:error, %Ecto.Changeset{} = changeset} ->
            conn
            |> put_flash(:error, "Không thể tạo sản phẩm. Vui lòng kiểm tra lại thông tin.")
            |> render(:new,
              page_title: "Thêm sản phẩm",
              form: to_form(changeset, as: "product")
            )
        end

      {:error, reason} ->
        changeset = Catalog.change_product(%Product{}, product_params)

        conn
        |> put_flash(:error, Storage.error_message(reason))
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
    main_upload = upload_param(product_params["main_image"])
    gallery_uploads = gallery_uploads(product_params["gallery_images"])
    remove_main? = product_params["remove_main_image"] in ["true", "on", "1"]
    remove_gallery_ids = List.wrap(product_params["remove_gallery_ids"])

    case validate_uploads(main_upload, gallery_uploads) do
      :ok ->
        case Catalog.update_product(product, product_params) do
          {:ok, product} ->
            case update_product_images(
                   product,
                   main_upload,
                   gallery_uploads,
                   remove_main?,
                   remove_gallery_ids
                 ) do
              {:ok, _product} ->
                conn
                |> put_flash(:info, "Đã cập nhật sản phẩm thành công.")
                |> redirect(to: ~p"/admin/products/#{product.id}")

              {:error, reason} ->
                conn
                |> put_flash(:error, "Không thể lưu ảnh: #{Storage.error_message(reason)}")
                |> redirect(to: ~p"/admin/products/#{product.id}/edit")
            end

          {:error, %Ecto.Changeset{} = changeset} ->
            product = Catalog.get_product_by_id!(id)

            conn
            |> put_flash(:error, "Không thể cập nhật sản phẩm. Vui lòng kiểm tra lại thông tin.")
            |> render(:edit,
              page_title: "Sửa sản phẩm",
              product: product,
              form: to_form(changeset, as: "product")
            )
        end

      {:error, reason} ->
        changeset = Catalog.change_product(product, product_params)

        conn
        |> put_flash(:error, Storage.error_message(reason))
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

  defp upload_param(%Plug.Upload{} = upload) do
    if upload.filename in [nil, ""], do: nil, else: upload
  end

  defp upload_param(_other), do: nil

  defp gallery_uploads(nil), do: []

  defp gallery_uploads(uploads) when is_list(uploads) do
    uploads
    |> Enum.map(&upload_param/1)
    |> Enum.reject(&is_nil/1)
  end

  defp gallery_uploads(upload) do
    case upload_param(upload) do
      nil -> []
      upload -> [upload]
    end
  end

  defp validate_uploads(main_upload, gallery_uploads) do
    [main_upload | gallery_uploads]
    |> Enum.reject(&is_nil/1)
    |> Storage.validate_images()
  end

  defp save_uploaded_images(product, main_upload, gallery_uploads) do
    with :ok <- put_main_image(product, main_upload),
         :ok <- append_gallery_images(product, gallery_uploads) do
      {:ok, Catalog.get_product!(product.id)}
    end
  end

  defp update_product_images(
         product,
         main_upload,
         gallery_uploads,
         remove_main?,
         remove_gallery_ids
       ) do
    with :ok <- replace_or_remove_main_image(product, main_upload, remove_main?),
         :ok <- remove_gallery_images(product, remove_gallery_ids),
         :ok <- append_gallery_images(product, gallery_uploads) do
      {:ok, Catalog.get_product!(product.id)}
    end
  end

  defp put_main_image(_product, nil), do: :ok

  defp put_main_image(product, upload) do
    case Catalog.replace_primary_image(product, upload) do
      {:ok, _image} -> :ok
      {:error, reason} -> {:error, normalize_upload_error(reason)}
    end
  end

  defp replace_or_remove_main_image(product, nil, true) do
    Catalog.delete_primary_image(product)
    :ok
  end

  defp replace_or_remove_main_image(_product, nil, false), do: :ok

  defp replace_or_remove_main_image(product, upload, _remove_main?) do
    put_main_image(product, upload)
  end

  defp remove_gallery_images(product, image_ids) do
    Catalog.delete_gallery_images(product, image_ids)
    :ok
  end

  defp append_gallery_images(product, uploads) do
    Enum.reduce_while(uploads, :ok, fn upload, :ok ->
      case Catalog.add_gallery_image(product, upload) do
        {:ok, _image} -> {:cont, :ok}
        {:error, reason} -> {:halt, {:error, normalize_upload_error(reason)}}
      end
    end)
  end

  defp normalize_upload_error(%Ecto.Changeset{}), do: :storage_failed
  defp normalize_upload_error(reason) when is_atom(reason), do: reason
  defp normalize_upload_error(_reason), do: :storage_failed
end
