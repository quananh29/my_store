defmodule MyStoreWeb.ProductImageControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Catalog
  alias MyStore.Catalog.Product
  alias MyStore.Storage

  @product_attrs %{
    "product_name" => "Image Phone 256GB",
    "sku" => "IMG-PHONE-256",
    "description" => "Điện thoại có ảnh sản phẩm",
    "warranty_months" => "12",
    "category" => "1",
    "brand" => "1",
    "price" => "1000000",
    "old_price" => "1200000",
    "stock_status" => "0",
    "stock_quantity" => "10",
    "new_status" => "1",
    "screen_size" => "6.7\"",
    "refresh_rate" => "120Hz",
    "ram" => "8",
    "storage" => "256",
    "installment" => "true"
  }

  setup do
    File.rm_rf!(Storage.upload_dir())
    on_exit(fn -> File.rm_rf!(Storage.upload_dir()) end)
    :ok
  end

  setup :register_and_log_in_admin

  defp stored_path(public_path) do
    Path.join(Storage.upload_dir(), Path.basename(public_path))
  end

  defp create_product_with_images(conn, main_upload, gallery_uploads \\ []) do
    params =
      Map.merge(@product_attrs, %{
        "main_image" => main_upload,
        "gallery_images" => gallery_uploads
      })

    post(conn, ~p"/admin/products", %{"product" => params})
  end

  describe "creating products with images" do
    test "uploads a main image and gallery images and renders them everywhere", %{conn: conn} do
      main = upload_fixture("main.jpg")
      gallery_one = upload_fixture("side.png")
      gallery_two = upload_fixture("back.webp")

      conn = create_product_with_images(conn, main, [gallery_one, gallery_two])
      assert %{id: id} = redirected_params(conn)
      assert redirected_to(conn) == ~p"/admin/products/#{id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã thêm sản phẩm"

      product = Catalog.get_product!(id)
      assert length(product.images) == 3

      primary = Product.primary_image(product)
      assert primary.position == 0
      assert String.starts_with?(primary.file_path, "/uploads/products/")
      assert File.exists?(stored_path(primary.file_path))

      gallery = Product.gallery_images(product)
      assert Enum.map(gallery, & &1.position) == [1, 2]
      assert Enum.all?(gallery, &String.starts_with?(&1.file_path, "/uploads/products/"))
      assert Enum.all?(gallery, &File.exists?(stored_path(&1.file_path)))

      admin_show = conn |> get(~p"/admin/products/#{id}") |> html_response(200)
      assert admin_show =~ primary.file_path
      assert admin_show =~ hd(gallery).file_path

      edit_response = conn |> get(~p"/admin/products/#{id}/edit") |> html_response(200)
      assert edit_response =~ primary.file_path
      assert edit_response =~ hd(gallery).file_path
      assert edit_response =~ "remove_main_image"
      assert edit_response =~ "remove_gallery_ids"
      assert edit_response =~ "Ảnh chính hiện tại"

      public_detail = build_conn() |> get(~p"/products/#{id}") |> html_response(200)
      assert public_detail =~ primary.file_path
      assert public_detail =~ hd(gallery).file_path
      assert public_detail =~ "product-main-image"
      assert public_detail =~ "detail-gallery-thumb"

      catalog_response = build_conn() |> get(~p"/catalog") |> html_response(200)
      assert catalog_response =~ primary.file_path
    end

    test "uses placeholder fallback when a product has no images", %{conn: _conn} do
      product = product_fixture(%{product_name: "No Image Product"})

      detail_response = build_conn() |> get(~p"/products/#{product.id}") |> html_response(200)
      assert detail_response =~ "detail-placeholder"
      refute detail_response =~ "product-main-image"

      catalog_response = build_conn() |> get(~p"/catalog") |> html_response(200)
      assert catalog_response =~ "product-placeholder"
    end

    test "rejects invalid main image upload before creating a product", %{conn: conn} do
      invalid = upload_fixture("document.txt")

      conn = create_product_with_images(conn, invalid)

      response = html_response(conn, 200)
      assert response =~ "Định dạng ảnh không hỗ trợ"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Định dạng ảnh"
      assert Catalog.list_products() == []
      refute File.exists?(Storage.upload_dir())
    end

    test "rejects invalid gallery image content type", %{conn: conn} do
      invalid = upload_fixture("not-image.jpg", content_type: "text/plain")

      conn = create_product_with_images(conn, upload_fixture("main.jpg"), [invalid])

      response = html_response(conn, 200)
      assert response =~ "Loại tệp không phải là ảnh hợp lệ"
      assert Catalog.list_products() == []
    end
  end

  describe "updating product images" do
    test "replaces the primary image and adds a new gallery image", %{conn: conn} do
      old_main = upload_fixture("old-main.jpg")
      old_gallery = upload_fixture("old-gallery.png")
      conn = create_product_with_images(conn, old_main, [old_gallery])
      assert %{id: id} = redirected_params(conn)

      product = Catalog.get_product!(id)
      old_primary = Product.primary_image(product)
      old_gallery_image = hd(Product.gallery_images(product))
      assert File.exists?(stored_path(old_primary.file_path))

      new_main = upload_fixture("new-main.png")
      new_gallery = upload_fixture("new-gallery.webp")

      params =
        Map.merge(@product_attrs, %{
          "product_name" => "Image Phone Updated",
          "main_image" => new_main,
          "gallery_images" => [new_gallery]
        })

      conn = put(conn, ~p"/admin/products/#{id}", %{"product" => params})
      assert redirected_to(conn) == ~p"/admin/products/#{id}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Đã cập nhật sản phẩm"

      updated = Catalog.get_product!(id)
      new_primary = Product.primary_image(updated)
      assert new_primary.file_path != old_primary.file_path
      assert File.exists?(stored_path(new_primary.file_path))
      refute File.exists?(stored_path(old_primary.file_path))

      galleries = Product.gallery_images(updated)
      assert length(galleries) == 2
      assert Enum.any?(galleries, &(&1.id == old_gallery_image.id))
      assert File.exists?(stored_path(old_gallery_image.file_path))
      assert Enum.count(galleries, &(&1.file_path != old_gallery_image.file_path)) == 1
      assert Enum.all?(galleries, &File.exists?(stored_path(&1.file_path)))
    end

    test "removes the primary image and selected gallery images", %{conn: conn} do
      conn =
        create_product_with_images(conn, upload_fixture("main.jpg"), [
          upload_fixture("gallery-1.png"),
          upload_fixture("gallery-2.webp")
        ])

      assert %{id: id} = redirected_params(conn)
      product = Catalog.get_product!(id)
      primary = Product.primary_image(product)
      [gallery_one, gallery_two] = Product.gallery_images(product)

      params =
        Map.put(@product_attrs, "remove_main_image", "true")
        |> Map.put("remove_gallery_ids", [Integer.to_string(gallery_one.id)])

      conn = put(conn, ~p"/admin/products/#{id}", %{"product" => params})
      assert redirected_to(conn) == ~p"/admin/products/#{id}"

      updated = Catalog.get_product!(id)
      refute Product.primary_image(updated)
      assert [remaining_gallery] = Product.gallery_images(updated)
      assert remaining_gallery.id == gallery_two.id

      refute File.exists?(stored_path(primary.file_path))
      refute File.exists?(stored_path(gallery_one.file_path))
      assert File.exists?(stored_path(gallery_two.file_path))

      public_detail = build_conn() |> get(~p"/products/#{id}") |> html_response(200)
      assert public_detail =~ "detail-placeholder"
      refute public_detail =~ "product-main-image"
      assert public_detail =~ gallery_two.file_path
    end

    test "rejects invalid uploads during update and keeps existing data", %{conn: conn} do
      conn = create_product_with_images(conn, upload_fixture("main.jpg"))
      assert %{id: id} = redirected_params(conn)
      existing = Catalog.get_product!(id)
      existing_primary = Product.primary_image(existing)

      invalid = upload_fixture("bad.txt")

      params =
        @product_attrs
        |> Map.put("product_name", "Should Not Change")
        |> Map.put("main_image", invalid)

      conn = put(conn, ~p"/admin/products/#{id}", %{"product" => params})
      response = html_response(conn, 200)

      assert response =~ "Định dạng ảnh không hỗ trợ"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Định dạng ảnh"
      reloaded = Catalog.get_product!(id)
      assert reloaded.product_name == existing.product_name
      assert Product.primary_image(reloaded).file_path == existing_primary.file_path
      assert File.exists?(stored_path(existing_primary.file_path))
    end
  end

  describe "deleting products with images" do
    test "removes stored image files when a product is deleted", %{conn: conn} do
      conn =
        create_product_with_images(conn, upload_fixture("main.jpg"), [
          upload_fixture("gallery.png")
        ])

      assert %{id: id} = redirected_params(conn)
      product = Catalog.get_product!(id)
      paths = Enum.map(product.images, & &1.file_path)
      assert Enum.all?(paths, &File.exists?(stored_path(&1)))

      conn = delete(conn, ~p"/admin/products/#{id}")
      assert redirected_to(conn) == ~p"/admin/products"
      refute Catalog.get_product(id)
      assert Enum.all?(paths, &(not File.exists?(stored_path(&1))))
    end
  end
end
