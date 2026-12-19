defmodule MyStoreWeb.PageController do
  use MyStoreWeb, :controller

  alias MyStore.Catalog
  alias MyStore.HomeContent

  def home(conn, _params) do
    render(conn, :home,
      page_title: "Trang chủ",
      recent_products: Catalog.list_recent_products(5),
      featured_phones: HomeContent.featured_phones(),
      featured_phone_categories: HomeContent.featured_phones_categories(),
      featured_phones_all: HomeContent.featured_phones_all(),
      smart_home_products: HomeContent.smart_home_products(),
      smart_home_categories: HomeContent.smart_home_categories(),
      smart_home_all: HomeContent.smart_home_all(),
      accessory_categories: HomeContent.accessory_categories(),
      accessory_all: HomeContent.accessory_all(),
      featured_accessories: HomeContent.featured_accessories(),
      featured_accessory_categories: HomeContent.featured_accessory_categories()
    )
  end
end
