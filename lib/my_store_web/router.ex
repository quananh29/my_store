defmodule MyStoreWeb.Router do
  use MyStoreWeb, :router

  import MyStoreWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {MyStoreWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_user
    plug MyStoreWeb.CartSession
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :api_auth do
    plug MyStoreWeb.ApiAuth
  end

  scope "/", MyStoreWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/catalog", CatalogController, :index
    get "/products/:id", CatalogController, :show
    get "/cart", CartController, :show
    post "/cart/coupon", CartController, :apply_coupon
    delete "/cart/coupon", CartController, :remove_coupon
    post "/cart/items", CartController, :add
    put "/cart/items/:product_id", CartController, :update
    delete "/cart/items/:product_id", CartController, :remove
    delete "/cart", CartController, :clear
    get "/checkout", CheckoutController, :new
    post "/checkout", CheckoutController, :create
    get "/orders/:order_code", OrderController, :show
  end

  scope "/", MyStoreWeb do
    pipe_through [:browser, :redirect_if_user_is_authenticated]

    get "/users/register", UserRegistrationController, :new
    post "/users/register", UserRegistrationController, :create
    get "/users/log-in", UserSessionController, :new
    post "/users/log-in", UserSessionController, :create
  end

  scope "/", MyStoreWeb do
    pipe_through [:browser, :require_authenticated_user]

    get "/users/settings", UserSettingsController, :edit
    put "/users/settings", UserSettingsController, :update
    delete "/users/settings", UserSettingsController, :delete
    delete "/users/log-out", UserSessionController, :delete
  end

  scope "/admin", MyStoreWeb do
    pipe_through [:browser, :require_admin_user]

    resources "/products", ProductController
    resources "/orders", AdminOrderController, only: [:index, :show, :update]
    get "/inventory", AdminInventoryController, :index
    get "/inventory/:product_id", AdminInventoryController, :show
    post "/inventory/:product_id/adjust", AdminInventoryController, :adjust
    get "/reviews", AdminReviewController, :index
    put "/reviews/:id/hide", AdminReviewController, :hide
    put "/reviews/:id/unhide", AdminReviewController, :unhide
    resources "/coupons", AdminCouponController, except: [:show]
  end

  scope "/", MyStoreWeb do
    pipe_through [:browser, :require_authenticated_user]

    post "/products/:product_id/reviews", ReviewController, :create
    get "/products/:product_id/reviews/:id/edit", ReviewController, :edit
    put "/products/:product_id/reviews/:id", ReviewController, :update
    delete "/products/:product_id/reviews/:id", ReviewController, :delete
  end

  scope "/account", MyStoreWeb do
    pipe_through [:browser, :require_authenticated_user]

    get "/orders", AccountOrderController, :index
    get "/orders/:order_code", AccountOrderController, :show
    get "/addresses", AccountAddressController, :index
    get "/addresses/new", AccountAddressController, :new
    post "/addresses", AccountAddressController, :create
    get "/addresses/:id/edit", AccountAddressController, :edit
    put "/addresses/:id", AccountAddressController, :update
    delete "/addresses/:id", AccountAddressController, :delete
    post "/addresses/:id/default", AccountAddressController, :default
  end

  scope "/api", MyStoreWeb.Api, as: :api do
    pipe_through :api

    post "/log-in", SessionController, :create
  end

  scope "/api", MyStoreWeb.Api, as: :api do
    pipe_through [:api, :api_auth]

    resources "/products", ProductController, except: [:new, :edit]
  end
end
