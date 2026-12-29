defmodule MyStoreWeb.Api.ProductControllerTest do
  use MyStoreWeb.ConnCase

  alias MyStore.Accounts.Token
  alias MyStore.Catalog

  setup do
    user = user_fixture()
    %{user: user, auth_conn: build_auth_conn(user)}
  end

  defp build_auth_conn(user) do
    token = Token.encode(user.id)

    build_conn()
    |> put_req_header("accept", "application/json")
    |> put_req_header("authorization", "Bearer #{token}")
  end

  @create_attrs %{
    "product_name" => "API Phone 256GB",
    "sku" => "API-PHONE-256",
    "description" => "API description",
    "warranty_months" => 12,
    "category" => 1,
    "brand" => 1,
    "price" => "1000000",
    "old_price" => "1200000",
    "stock_status" => 0,
    "new_status" => 1,
    "ram" => 8,
    "storage" => 256,
    "installment" => true
  }

  test "GET /api/products returns all products", %{auth_conn: conn} do
    product = product_fixture(%{product_name: "API Product A"})

    conn = get(conn, ~p"/api/products")
    %{"data" => [data]} = json_response(conn, 200)
    assert data["id"] == product.id
    assert data["product_name"] == "API Product A"
    assert data["price"] == "1000000.00"
    assert data["sku"] == product.sku
    assert data["description"] == "Mô tả sản phẩm mẫu"
    assert data["warranty_months"] == 12
  end

  test "GET /api/products/:id returns a product", %{auth_conn: conn} do
    product = product_fixture(%{product_name: "API Product B"})

    conn = get(conn, ~p"/api/products/#{product.id}")
    assert %{"data" => data} = json_response(conn, 200)
    assert data["product_name"] == "API Product B"
  end

  test "POST /api/products creates a product", %{auth_conn: conn} do
    conn = post(conn, ~p"/api/products", %{"product" => @create_attrs})
    assert %{"data" => data} = json_response(conn, 201)
    assert data["product_name"] == "API Phone 256GB"
    assert data["sku"] == "API-PHONE-256"
    assert data["description"] == "API description"
    assert data["warranty_months"] == 12
    assert data["price"] == "1000000.00"
    created = Catalog.get_product!(data["id"])
    assert created.product_name == "API Phone 256GB"
    assert created.sku == "API-PHONE-256"
    assert created.warranty_months == 12
  end

  test "POST /api/products accepts top-level params", %{auth_conn: conn} do
    conn = post(conn, ~p"/api/products", @create_attrs)
    assert %{"data" => data} = json_response(conn, 201)
    assert data["product_name"] == "API Phone 256GB"
  end

  test "POST /api/products returns validation errors", %{auth_conn: conn} do
    conn = post(conn, ~p"/api/products", %{"product" => %{"product_name" => ""}})
    assert %{"errors" => errors} = json_response(conn, 422)
    assert errors["product_name"]
  end

  test "PUT /api/products/:id updates a product", %{auth_conn: conn} do
    product = product_fixture()

    conn =
      put(conn, ~p"/api/products/#{product.id}", %{
        "product" => %{"product_name" => "API Updated", "price" => "2000000"}
      })

    assert %{"data" => data} = json_response(conn, 200)
    assert data["product_name"] == "API Updated"
    assert data["price"] == "2000000.00"
    assert Decimal.equal?(Catalog.get_product!(product.id).price, Decimal.new("2000000.00"))
  end

  test "PUT /api/products/:id returns validation errors", %{auth_conn: conn} do
    product = product_fixture()

    conn =
      put(conn, ~p"/api/products/#{product.id}", %{"product" => %{"product_name" => ""}})

    assert %{"errors" => errors} = json_response(conn, 422)
    assert errors["product_name"]
  end

  test "DELETE /api/products/:id deletes a product", %{auth_conn: conn} do
    product = product_fixture()
    conn = delete(conn, ~p"/api/products/#{product.id}")
    assert response(conn, 204) == ""
    refute Catalog.get_product(product.id)
  end

  test "returns 401 without a bearer token", %{conn: conn} do
    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> get(~p"/api/products")

    assert json_response(conn, 401) == %{"error" => "unauthorized"}
  end

  test "returns 401 with an invalid token", %{conn: conn} do
    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("authorization", "Bearer invalid.token.value")
      |> get(~p"/api/products")

    assert json_response(conn, 401) == %{"error" => "unauthorized"}
  end

  test "returns 401 with an expired token", %{conn: conn, user: user} do
    token = Token.encode(user.id, exp: System.system_time(:second) - 10)

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")
      |> get(~p"/api/products")

    assert json_response(conn, 401) == %{
             "error" => "session_time_out",
             "require_refresh" => true
           }
  end

  test "returns 404 for an unknown product", %{auth_conn: conn} do
    conn = get(conn, ~p"/api/products/999999")
    assert json_response(conn, 404) == %{"error" => "not_found"}
  end
end
