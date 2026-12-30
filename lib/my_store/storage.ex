defmodule MyStore.Storage do
  @moduledoc """
  Local image storage for product uploads.

  Uploaded files are copied into a configurable directory (by default
  `priv/static/uploads/products`) and served from `/uploads/products/...`.
  """

  @allowed_extensions ~w(.jpg .jpeg .png .webp)
  @allowed_content_types ~w(image/jpeg image/jpg image/png image/webp)
  @max_file_size 5 * 1024 * 1024

  def allowed_extensions, do: @allowed_extensions
  def max_file_size, do: @max_file_size

  def upload_dir do
    Application.get_env(
      :my_store,
      :upload_dir,
      Path.join([:code.priv_dir(:my_store), "static", "uploads", "products"])
    )
  end

  def validate_image(%Plug.Upload{} = upload) do
    cond do
      upload.filename in [nil, ""] or upload.path in [nil, ""] ->
        {:error, :missing_file}

      not File.exists?(upload.path) ->
        {:error, :missing_file}

      Path.extname(String.downcase(upload.filename)) not in @allowed_extensions ->
        {:error, :invalid_extension}

      upload.content_type not in @allowed_content_types ->
        {:error, :invalid_content_type}

      File.stat!(upload.path).size == 0 ->
        {:error, :empty_file}

      File.stat!(upload.path).size > @max_file_size ->
        {:error, :file_too_large}

      true ->
        {:ok, upload}
    end
  end

  def validate_image(_upload), do: {:error, :missing_file}

  def validate_images(uploads) when is_list(uploads) do
    Enum.reduce_while(uploads, :ok, fn upload, :ok ->
      case validate_image(upload) do
        {:ok, _upload} -> {:cont, :ok}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  def validate_images(_uploads), do: :ok

  def store_image(%Plug.Upload{} = upload) do
    with {:ok, upload} <- validate_image(upload) do
      extension = upload.filename |> Path.extname() |> String.downcase()
      filename = "#{Base.url_encode64(:crypto.strong_rand_bytes(12), padding: false)}#{extension}"
      directory = upload_dir()
      File.mkdir_p!(directory)

      case File.cp(upload.path, Path.join(directory, filename)) do
        :ok -> {:ok, "/uploads/products/#{filename}"}
        {:error, _reason} -> {:error, :storage_failed}
      end
    end
  end

  def store_image(_upload), do: {:error, :missing_file}

  def delete_image("/uploads/products/" <> filename) do
    safe_filename = Path.basename(filename)
    File.rm(Path.join(upload_dir(), safe_filename))
    :ok
  end

  def delete_image(_file_path), do: :ok

  def error_message(:missing_file), do: "Vui lòng chọn tệp ảnh."
  def error_message(:invalid_extension), do: "Định dạng ảnh không hỗ trợ (chỉ JPG, PNG, WEBP)."
  def error_message(:invalid_content_type), do: "Loại tệp không phải là ảnh hợp lệ."
  def error_message(:empty_file), do: "Tệp ảnh rỗng."
  def error_message(:file_too_large), do: "Ảnh vượt quá dung lượng tối đa 5MB."
  def error_message(:storage_failed), do: "Không thể lưu ảnh. Vui lòng thử lại."
  def error_message(_reason), do: "Ảnh không hợp lệ."
end
