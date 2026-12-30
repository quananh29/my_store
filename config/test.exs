import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :my_store, MyStore.Repo,
  username: System.get_env("POSTGRES_USERNAME", "postgres"),
  password: System.get_env("POSTGRES_PASSWORD", "postgres"),
  hostname: System.get_env("POSTGRES_HOST", "localhost"),
  port: String.to_integer(System.get_env("POSTGRES_PORT", "5432")),
  database:
    System.get_env("POSTGRES_DATABASE") || "my_store_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# Use a low bcrypt cost in tests to keep the suite fast.
config :bcrypt_elixir, log_rounds: 4

# Keep test uploads out of the repository static directory.
config :my_store, :upload_dir, Path.expand("../tmp/test_uploads/products", __DIR__)

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :my_store, MyStoreWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "01PvZ+pvtNvDhy5BKp7R6JOED7I21jXHwbf17uQGUQCwPoDvPnSTEvLm02VOklCs",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true
