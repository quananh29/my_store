defmodule MyStore.Orders.DeliveryTest do
  use ExUnit.Case, async: false

  alias MyStore.Orders.Delivery

  test "returns configured delivery methods with flat Decimal fees" do
    methods = Delivery.methods()

    assert Enum.map(methods, & &1.id) == ["standard", "express"]
    assert Delivery.method_ids() == ["standard", "express"]
    assert Delivery.default_id() == "standard"
    assert Delivery.default_method().label == "Giao hàng tiêu chuẩn"
    assert Decimal.equal?(Delivery.fee("standard"), Decimal.new("30000"))
    assert Decimal.equal?(Delivery.fee("express"), Decimal.new("60000"))
  end

  test "looks up labels, descriptions and validates method ids" do
    assert Delivery.valid?("standard")
    assert Delivery.valid?("express")
    refute Delivery.valid?("drone")
    refute Delivery.valid?(nil)
    refute Delivery.valid?(:standard)

    assert Delivery.get("express").label == "Giao hàng nhanh"
    assert Delivery.get("express").description == "Nhận hàng trong 1 ngày làm việc"
    assert Delivery.get("drone") == nil
    assert Delivery.get(nil) == nil

    assert Delivery.label("standard") == "Giao hàng tiêu chuẩn"
    assert Delivery.label("unknown") == "unknown"
    assert Delivery.description("standard") == "Nhận hàng trong 2–4 ngày làm việc"
    assert Delivery.description("unknown") == ""
    assert Decimal.equal?(Delivery.fee("unknown"), Decimal.new(0))
  end

  test "supports configurable methods and fees" do
    original = Application.get_env(:my_store, :delivery_methods)
    on_exit(fn -> Application.put_env(:my_store, :delivery_methods, original) end)

    Application.put_env(:my_store, :delivery_methods, [
      %{id: "pickup", label: "Tự lấy", description: "Nhận tại cửa hàng", fee: "0"},
      %{id: "same_day", label: "Trong ngày", description: "Giao nội thành", fee: 45000}
    ])

    assert Delivery.method_ids() == ["pickup", "same_day"]
    assert Delivery.default_id() == "pickup"
    assert Decimal.equal?(Delivery.fee("pickup"), Decimal.new(0))
    assert Decimal.equal?(Delivery.fee("same_day"), Decimal.new(45000))
    refute Delivery.valid?("standard")
  end
end
