defmodule MyStore.UploadFixtures do
  @moduledoc """
  Helpers for creating temporary `%Plug.Upload{}` image uploads in tests.
  """

  @content_types %{
    ".jpg" => "image/jpeg",
    ".jpeg" => "image/jpeg",
    ".png" => "image/png",
    ".webp" => "image/webp"
  }

  def upload_fixture(filename \\ "product.jpg", opts \\ []) do
    extension = filename |> Path.extname() |> String.downcase()

    content_type =
      Keyword.get(
        opts,
        :content_type,
        Map.get(@content_types, extension, "application/octet-stream")
      )

    content =
      Keyword.get(
        opts,
        :content,
        "fake image content #{System.unique_integer([:positive])}"
      )

    path =
      Path.join(
        System.tmp_dir!(),
        "my_store_upload_#{System.unique_integer([:positive])}#{extension}"
      )

    File.write!(path, content)

    ExUnit.Callbacks.on_exit(fn -> File.rm(path) end)

    %Plug.Upload{path: path, filename: filename, content_type: content_type}
  end
end
