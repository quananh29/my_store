defmodule MyStoreWeb.ConnCase do
  @moduledoc """
  This module defines the test case to be used by
  tests that require setting up a connection.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      # The default endpoint for testing
      @endpoint MyStoreWeb.Endpoint

      use MyStoreWeb, :verified_routes

      # Import conveniences for testing with connections
      import Plug.Conn
      import Phoenix.ConnTest
      import MyStore.AccountsFixtures
      import MyStore.AddressFixtures
      import MyStore.CatalogFixtures
      import MyStore.CouponFixtures
      import MyStore.ReviewFixtures
      import MyStore.UploadFixtures
      import MyStoreWeb.ConnCase
    end
  end

  setup tags do
    MyStore.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end

  @doc """
  Creates a user and puts their id in the test session.
  """
  def register_and_log_in_user(%{conn: conn}) do
    user = MyStore.AccountsFixtures.user_fixture()
    conn = Phoenix.ConnTest.init_test_session(conn, %{user_id: user.id})
    %{conn: conn, user: user}
  end

  @doc """
  Creates an admin user and puts their id in the test session.
  """
  def register_and_log_in_admin(%{conn: conn}) do
    admin = MyStore.AccountsFixtures.admin_user_fixture()
    conn = Phoenix.ConnTest.init_test_session(conn, %{user_id: admin.id})
    %{conn: conn, user: admin}
  end
end
