defmodule MyStore.Accounts.TokenTest do
  use ExUnit.Case, async: true

  alias MyStore.Accounts.Token

  test "encodes and decodes a token" do
    token = Token.encode(42)
    assert is_binary(token)
    assert length(String.split(token, ".")) == 3
    assert {:ok, 42} = Token.decode(token)
  end

  test "token has the expected JWT header and payload" do
    token = Token.encode(7)
    [header, payload, _signature] = String.split(token, ".")

    assert Jason.decode!(Base.url_decode64!(header, padding: false)) == %{
             "alg" => "HS256",
             "typ" => "JWT"
           }

    decoded_payload = Jason.decode!(Base.url_decode64!(payload, padding: false))
    assert decoded_payload["user_id"] == 7
    assert is_integer(decoded_payload["exp"])
    assert decoded_payload["exp"] > System.system_time(:second)
  end

  test "returns :expired for an expired token" do
    token = Token.encode(1, exp: System.system_time(:second) - 10)
    assert {:error, :expired} = Token.decode(token)
  end

  test "returns :invalid for a tampered token" do
    token = Token.encode(1)
    [header, _payload, signature] = String.split(token, ".")

    tampered_payload =
      Base.url_encode64(Jason.encode!(%{"user_id" => 2, "exp" => 9_999_999_999}), padding: false)

    assert {:error, :invalid} = Token.decode("#{header}.#{tampered_payload}.#{signature}")
  end

  test "returns :invalid for malformed tokens" do
    assert {:error, :invalid} = Token.decode("not-a-token")
    assert {:error, :invalid} = Token.decode("a.b.c")
    assert {:error, :invalid} = Token.decode(nil)
  end
end
