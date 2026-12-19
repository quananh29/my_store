defmodule MyStore.Accounts.Token do
  @moduledoc """
  Minimal HS256 JSON Web Token implementation (port of the original
  Rails `JsonWebToken` helper). Tokens are valid for 30 minutes by default.
  """

  @default_ttl_seconds 30 * 60
  @dummy_secret "my_store_fallback_secret_key_base_do_not_use_in_production"

  @doc """
  Encodes a token for the given user id.

  Options:
    * `:exp` - unix timestamp (seconds) when the token expires
  """
  def encode(user_id, opts \\ []) when is_integer(user_id) do
    now = System.system_time(:second)
    exp = Keyword.get(opts, :exp, now + @default_ttl_seconds)

    header = %{"alg" => "HS256", "typ" => "JWT"}
    payload = %{"user_id" => user_id, "exp" => exp}

    signing_input =
      "#{base64url(Jason.encode!(header))}.#{base64url(Jason.encode!(payload))}"

    signature = sign(signing_input)
    "#{signing_input}.#{signature}"
  end

  @doc """
  Decodes and verifies a token.

  Returns `{:ok, user_id}`, `{:error, :expired}` or `{:error, :invalid}`.
  """
  def decode(token) when is_binary(token) do
    with [header_b64, payload_b64, signature_b64] <- String.split(token, "."),
         {:ok, header} <- decode_json(header_b64),
         %{"alg" => "HS256"} <- header,
         {:ok, signature} <- Base.url_decode64(signature_b64, padding: false),
         true <- Plug.Crypto.secure_compare(signature, raw_sign("#{header_b64}.#{payload_b64}")),
         {:ok, %{"user_id" => user_id, "exp" => exp}} when is_integer(user_id) and is_integer(exp) <-
           decode_json(payload_b64) do
      if exp > System.system_time(:second) do
        {:ok, user_id}
      else
        {:error, :expired}
      end
    else
      _ -> {:error, :invalid}
    end
  end

  def decode(_token), do: {:error, :invalid}

  defp decode_json(encoded) do
    with {:ok, json} <- Base.url_decode64(encoded, padding: false) do
      Jason.decode(json)
    end
  end

  defp base64url(value), do: Base.url_encode64(value, padding: false)

  defp sign(signing_input) do
    signing_input
    |> raw_sign()
    |> Base.url_encode64(padding: false)
  end

  defp raw_sign(signing_input) do
    :crypto.mac(:hmac, :sha256, secret(), signing_input)
  end

  defp secret do
    :my_store
    |> Application.get_env(MyStoreWeb.Endpoint, [])
    |> Keyword.get(:secret_key_base)
    |> case do
      secret when is_binary(secret) and byte_size(secret) > 0 -> secret
      _ -> @dummy_secret
    end
  end
end
