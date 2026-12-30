defmodule MyStoreWeb.AstryxThemeTest do
  use MyStoreWeb.ConnCase

  test "root layout opts into the astryx neutral light theme", %{conn: conn} do
    response = conn |> get(~p"/") |> html_response(200)

    assert response =~ ~s(data-astryx-theme="neutral")
    assert response =~ ~s(data-theme="light")
  end

  test "vendored astryx neutral theme css and Figtree fonts are present" do
    theme_path = "assets/vendor/astryx/theme-neutral/theme.css"
    assert File.exists?(theme_path)

    theme_css = File.read!(theme_path)
    assert theme_css =~ ~s([data-astryx-theme="neutral"])
    assert theme_css =~ "--color-background-surface"
    assert theme_css =~ "--radius-element"

    app_css = File.read!("assets/css/app.css")
    assert app_css =~ ~s(@import "../vendor/astryx/theme-neutral/theme.css")
    assert app_css =~ "var(--color-accent)"
    assert app_css =~ "var(--font-family-body)"

    for weight <- ~w(400 500 600 700) do
      assert File.exists?("priv/static/fonts/astryx/figtree-latin-#{weight}-normal.woff2")
    end

    assert File.exists?("priv/static/fonts/astryx/figtree.LICENSE.txt")
    assert File.exists?("assets/vendor/astryx/LICENSE.txt")
  end

  test "footer keeps a dark background with white text in both themes" do
    app_css = File.read!("assets/css/app.css")

    assert app_css =~ """
           .footer-dark {
             background-color: #0a1317;
             color: #ffffff;
           }

           .footer-dark h3,
           .footer-dark .footer-about-text,
           .footer-dark .footer-social > a {
             color: #ffffff;
           }
           """
  end

  test "Figtree font files are served statically", %{conn: conn} do
    conn = get(conn, "/fonts/astryx/figtree-latin-400-normal.woff2")

    assert conn.status == 200
    assert byte_size(conn.resp_body) > 1000
  end
end
