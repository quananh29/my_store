# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :my_store,
  ecto_repos: [MyStore.Repo],
  generators: [timestamp_type: :utc_datetime],
  upload_dir: Path.expand("../priv/static/uploads/products", __DIR__),
  delivery_methods: [
    %{
      id: "standard",
      label: "Giao hàng tiêu chuẩn",
      description: "Nhận hàng trong 2–4 ngày làm việc",
      fee: "30000"
    },
    %{
      id: "express",
      label: "Giao hàng nhanh",
      description: "Nhận hàng trong 1 ngày làm việc",
      fee: "60000"
    }
  ]

# Configures the endpoint
config :my_store, MyStoreWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: MyStoreWeb.ErrorHTML, json: MyStoreWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: MyStore.PubSub,
  live_view: [signing_salt: "96rTXlgr"]

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.17.11",
  my_store: [
    args:
      ~w(js/app.js --bundle --minify --target=es2020 --jsx=automatic --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "3.4.3",
  my_store: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/app.css
    ),
    cd: Path.expand("../assets", __DIR__)
  ]

# Configures Elixir's Logger
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :bcrypt_elixir, log_rounds: 10

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
