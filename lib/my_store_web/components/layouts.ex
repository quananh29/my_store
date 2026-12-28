defmodule MyStoreWeb.Layouts do
  @moduledoc """
  This module holds different layouts used by your application.

  See the `layouts` directory for all templates available.
  The "root" layout is a skeleton rendered as part of the
  application router. The "app" layout is set as the default
  layout on both `use MyStoreWeb, :controller` and
  `use MyStoreWeb, :live_view`.
  """
  use MyStoreWeb, :html

  embed_templates "layouts/*"

  def user_label(nil), do: ""

  def user_label(%{name: name, email: email}) do
    if name in [nil, ""], do: email, else: name
  end

  def admin_user?(%{role: "admin"}), do: true
  def admin_user?(_user), do: false
end
