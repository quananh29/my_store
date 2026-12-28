defmodule MyStoreWeb.PageHTML do
  use MyStoreWeb, :html

  embed_templates "page_html/*"

  def admin_user?(%{role: "admin"}), do: true
  def admin_user?(_user), do: false
end
