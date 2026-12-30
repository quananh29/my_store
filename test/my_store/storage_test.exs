defmodule MyStore.StorageTest do
  use ExUnit.Case, async: false

  import MyStore.UploadFixtures

  alias MyStore.Storage

  setup do
    File.rm_rf!(Storage.upload_dir())
    on_exit(fn -> File.rm_rf!(Storage.upload_dir()) end)
    :ok
  end

  describe "validate_image/1" do
    test "accepts valid jpg, png and webp uploads" do
      for filename <- ["photo.jpg", "photo.jpeg", "photo.png", "photo.webp"] do
        upload = upload_fixture(filename)
        assert {:ok, ^upload} = Storage.validate_image(upload)
      end
    end

    test "rejects an unsupported extension" do
      upload = upload_fixture("document.txt")
      assert {:error, :invalid_extension} = Storage.validate_image(upload)
    end

    test "rejects a non-image content type" do
      upload = upload_fixture("photo.jpg", content_type: "text/plain")
      assert {:error, :invalid_content_type} = Storage.validate_image(upload)
    end

    test "rejects an empty file" do
      upload = upload_fixture("empty.jpg", content: "")
      assert {:error, :empty_file} = Storage.validate_image(upload)
    end

    test "rejects files larger than 5MB" do
      upload = upload_fixture("huge.jpg", content: :binary.copy(<<0>>, 5 * 1024 * 1024 + 1))
      assert {:error, :file_too_large} = Storage.validate_image(upload)
    end

    test "rejects missing files and non-upload values" do
      missing = %Plug.Upload{
        path: "/does/not/exist.jpg",
        filename: "x.jpg",
        content_type: "image/jpeg"
      }

      assert {:error, :missing_file} = Storage.validate_image(missing)
      assert {:error, :missing_file} = Storage.validate_image(nil)
      assert {:error, :missing_file} = Storage.validate_image("not-an-upload")
    end
  end

  describe "validate_images/1" do
    test "returns :ok for an empty list and valid uploads" do
      assert :ok = Storage.validate_images([])
      assert :ok = Storage.validate_images([upload_fixture("a.jpg"), upload_fixture("b.png")])
    end

    test "returns the first validation error" do
      uploads = [upload_fixture("a.jpg"), upload_fixture("b.txt"), upload_fixture("c.png")]
      assert {:error, :invalid_extension} = Storage.validate_images(uploads)
    end
  end

  describe "store_image/1 and delete_image/1" do
    test "stores a validated upload in the configured directory and serves a public path" do
      upload = upload_fixture("phone.png")
      assert {:ok, "/uploads/products/" <> filename} = Storage.store_image(upload)
      assert String.ends_with?(filename, ".png")

      stored_path = Path.join(Storage.upload_dir(), filename)
      assert File.exists?(stored_path)
      assert File.read!(stored_path) == File.read!(upload.path)

      assert :ok = Storage.delete_image("/uploads/products/#{filename}")
      refute File.exists?(stored_path)
    end

    test "does not store invalid uploads" do
      upload = upload_fixture("bad.txt")
      assert {:error, :invalid_extension} = Storage.store_image(upload)
      refute File.exists?(Storage.upload_dir())
    end

    test "delete_image/1 ignores unrelated paths" do
      assert :ok = Storage.delete_image("/some/other/path.jpg")
      assert :ok = Storage.delete_image(nil)
    end
  end

  test "error messages are user friendly" do
    assert Storage.error_message(:invalid_extension) =~ "Định dạng ảnh"
    assert Storage.error_message(:invalid_content_type) =~ "không phải là ảnh"
    assert Storage.error_message(:empty_file) =~ "rỗng"
    assert Storage.error_message(:file_too_large) =~ "5MB"
    assert Storage.error_message(:missing_file) =~ "chọn tệp ảnh"
    assert Storage.error_message(:unknown) =~ "không hợp lệ"
  end
end
