defmodule MyStoreWeb.AstryxReactIslandsTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Catalog
  alias MyStore.Storage

  setup do
    File.rm_rf!(Storage.upload_dir())
    on_exit(fn -> File.rm_rf!(Storage.upload_dir()) end)
    :ok
  end

  test "root layout bootstraps theme mode and renders theme toggle island", %{conn: conn} do
    response = conn |> get(~p"/") |> html_response(200)

    assert response =~ ~s(data-astryx-theme="neutral")
    assert response =~ ~s(data-theme="light")
    assert response =~ "my_store_theme"
    assert response =~ "prefers-color-scheme: dark"
    assert response =~ ~s(data-astryx-island="theme-toggle")
    assert response =~ "theme-toggle-island"
  end

  test "source assets include astryx react runtime, dependencies and dark mode styles" do
    package = File.read!("assets/package.json") |> Jason.decode!()

    assert package["dependencies"]["@astryxdesign/core"] == "0.7.36"
    assert package["dependencies"]["@astryxdesign/theme-neutral"] == "0.7.36"
    assert package["dependencies"]["react"]
    assert package["dependencies"]["react-dom"]

    islands = File.read!("assets/js/astryx_islands.jsx")
    assert islands =~ ~s(@astryxdesign/core/theme)
    assert islands =~ ~s(@astryxdesign/theme-neutral/built)
    assert islands =~ ~s(@astryxdesign/core/Button)
    assert islands =~ ~s(@astryxdesign/core/Card)
    assert islands =~ ~s(@astryxdesign/core/Badge)
    assert islands =~ "mountAstryxIslands"

    app_js = File.read!("assets/js/app.js")
    assert app_js =~ ~s(import "./astryx_islands.jsx")

    app_css = File.read!("assets/css/app.css")
    assert app_css =~ ~s(@import "../vendor/astryx/core/reset.css")
    assert app_css =~ ~s(@import "../vendor/astryx/core/astryx.css")
    assert app_css =~ ~s(html[data-theme="dark"])
    assert app_css =~ ".theme-toggle-island"
    assert File.exists?("assets/vendor/astryx/core/astryx.css")
    assert File.exists?("assets/vendor/astryx/core/reset.css")
  end

  test "product detail mounts product-gallery island with image data when images exist", %{
    conn: conn
  } do
    product = product_fixture(%{product_name: "Gallery Island Phone"})
    upload = upload_fixture("gallery-island.jpg")

    assert {:ok, image} = Catalog.replace_primary_image(product, upload)

    response =
      conn
      |> get(~p"/products/#{product.id}")
      |> html_response(200)

    assert response =~ ~s(data-astryx-island="product-gallery")
    assert response =~ image.file_path

    selector = ~s([data-astryx-island="product-gallery"])
    document = Floki.parse_document!(response)
    [{_tag, _attrs, _children}] = Floki.find(document, selector)

    [encoded_props] = Floki.attribute(document, selector, "data-props")

    props = Jason.decode!(encoded_props)

    assert props["productName"] == "Gallery Island Phone"
    assert Enum.any?(props["images"], &(&1["src"] == image.file_path))
  end

  test "product detail keeps server placeholder without gallery island when no images", %{
    conn: conn
  } do
    product = product_fixture(%{product_name: "No Gallery Island Phone"})

    response =
      conn
      |> get(~p"/products/#{product.id}")
      |> html_response(200)

    refute response =~ ~s(data-astryx-island="product-gallery")
    assert response =~ "detail-placeholder"
  end
end
