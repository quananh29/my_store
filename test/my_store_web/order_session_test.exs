defmodule MyStoreWeb.OrderSessionTest do
  use ExUnit.Case, async: true

  import Plug.Test

  alias MyStoreWeb.OrderSession

  defp empty_conn do
    conn(:get, "/") |> init_test_session(%{})
  end

  test "remembers and checks recent order codes" do
    conn = OrderSession.remember_order(empty_conn(), "MS261226-ABCDEF")

    assert OrderSession.order_codes(conn) == ["MS261226-ABCDEF"]
    assert OrderSession.recent_order?(conn, "MS261226-ABCDEF")
    refute OrderSession.recent_order?(conn, "MS261226-000000")
  end

  test "deduplicates and keeps only the ten most recent order codes" do
    conn =
      Enum.reduce(1..12, empty_conn(), fn index, acc ->
        OrderSession.remember_order(
          acc,
          "MS261226-#{String.pad_leading(to_string(index), 6, "0")}"
        )
      end)

    codes = OrderSession.order_codes(conn)
    assert length(codes) == 10
    assert hd(codes) == "MS261226-000012"
    refute "MS261226-000001" in codes
    refute "MS261226-000002" in codes

    conn = OrderSession.remember_order(conn, "MS261226-000012")
    assert length(OrderSession.order_codes(conn)) == 10
    assert Enum.count(OrderSession.order_codes(conn), &(&1 == "MS261226-000012")) == 1
  end

  test "recent_order?/2 returns false for invalid input" do
    refute OrderSession.recent_order?(empty_conn(), nil)
  end
end
