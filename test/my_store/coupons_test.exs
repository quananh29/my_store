defmodule MyStore.CouponsTest do
  use MyStore.DataCase

  alias MyStore.Coupons
  alias MyStore.Coupons.Coupon
  alias MyStore.Orders
  alias MyStore.Orders.Order

  @order_attrs %{
    "customer_name" => "Nguyễn Văn A",
    "customer_email" => "customer@example.com",
    "customer_phone" => "0901234567",
    "shipping_address" => "123 Đường Lê Lợi, Quận 1, TP.HCM",
    "note" => "Giao giờ hành chính",
    "payment_method" => "cod"
  }

  describe "coupon CRUD" do
    test "creates a coupon with normalized code and defaults" do
      attrs =
        valid_coupon_attributes(%{
          "code" => "  sale10  ",
          "discount_type" => "percent",
          "value" => "10",
          "min_order_amount" => "200000",
          "max_uses" => "5",
          "expires_at" => "2027-12-31"
        })

      assert {:ok, %Coupon{} = coupon} = Coupons.create_coupon(attrs)
      assert coupon.code == "SALE10"
      assert coupon.discount_type == "percent"
      assert Decimal.equal?(coupon.value, Decimal.new("10"))
      assert Decimal.equal?(coupon.min_order_amount, Decimal.new("200000"))
      assert coupon.max_uses == 5
      assert coupon.used_count == 0
      assert coupon.expires_at == ~D[2027-12-31]
      assert coupon.active == true
    end

    test "allows unlimited uses and no expiry" do
      attrs = valid_coupon_attributes(%{"max_uses" => "", "expires_at" => ""})

      assert {:ok, coupon} = Coupons.create_coupon(attrs)
      assert coupon.max_uses == nil
      assert coupon.expires_at == nil
      assert coupon.active == true
    end

    test "validates coupon fields" do
      assert {:error, %Ecto.Changeset{} = changeset} =
               Coupons.create_coupon(%{
                 "code" => "",
                 "discount_type" => "bogus",
                 "value" => "0",
                 "min_order_amount" => "-1",
                 "max_uses" => "0"
               })

      errors = errors_on(changeset)
      assert "không được để trống" in errors.code
      assert "không hợp lệ" in errors.discount_type
      assert "phải lớn hơn 0" in errors.value
      assert "phải lớn hơn hoặc bằng 0" in errors.min_order_amount
      assert "phải lớn hơn 0" in errors.max_uses

      assert {:error, short} = Coupons.create_coupon(valid_coupon_attributes(%{"code" => "AB"}))
      assert "quá ngắn" in errors_on(short).code

      assert {:error, bad_code} =
               Coupons.create_coupon(valid_coupon_attributes(%{"code" => "SALE 10!"}))

      assert "chỉ gồm chữ, số, gạch ngang hoặc gạch dưới" in errors_on(bad_code).code

      assert {:error, too_long} =
               Coupons.create_coupon(
                 valid_coupon_attributes(%{"code" => String.duplicate("A", 31)})
               )

      assert "quá dài" in errors_on(too_long).code

      assert {:error, percent} =
               Coupons.create_coupon(
                 valid_coupon_attributes(%{"discount_type" => "percent", "value" => "101"})
               )

      assert "phần trăm không được vượt quá 100" in errors_on(percent).value
    end

    test "enforces unique code" do
      coupon = coupon_fixture(%{"code" => "UNIQUE10"})

      assert {:error, changeset} =
               Coupons.create_coupon(valid_coupon_attributes(%{"code" => coupon.code}))

      assert "đã tồn tại" in errors_on(changeset).code
    end

    test "prevents max uses below used count" do
      coupon = coupon_fixture(%{"max_uses" => "5"})
      coupon = coupon |> Ecto.Changeset.change(used_count: 3) |> Repo.update!()

      assert {:error, changeset} = Coupons.update_coupon(coupon, %{"max_uses" => "2"})
      assert "không được nhỏ hơn số lượt đã sử dụng" in errors_on(changeset).max_uses
    end

    test "updates and deletes coupons" do
      coupon = coupon_fixture()

      assert {:ok, updated} =
               Coupons.update_coupon(coupon, %{
                 "code" => "updated20",
                 "discount_type" => "percent",
                 "value" => "20",
                 "active" => "false"
               })

      assert updated.code == "UPDATED20"
      assert updated.discount_type == "percent"
      assert updated.active == false

      assert {:ok, deleted} = Coupons.delete_coupon(updated)
      assert deleted.id == updated.id
      assert Coupons.get_coupon(updated.id) == nil
    end

    test "lookups handle malformed ids and case-insensitive codes" do
      coupon = coupon_fixture(%{"code" => "LOOKUP10"})

      assert Coupons.get_coupon(coupon.id).id == coupon.id
      assert Coupons.get_coupon(to_string(coupon.id)).id == coupon.id
      assert Coupons.get_coupon("bad") == nil
      assert Coupons.get_coupon("999999") == nil

      assert_raise Ecto.NoResultsError, fn -> Coupons.get_coupon!("bad") end
      assert_raise Ecto.NoResultsError, fn -> Coupons.get_coupon!(999_999) end

      assert Coupons.get_coupon_by_code("  lookup10 ").id == coupon.id
      assert Coupons.get_coupon_by_code("") == nil
      assert Coupons.get_coupon_by_code(nil) == nil

      other = coupon_fixture(%{"code" => "NEWEST10"})
      assert Enum.map(Coupons.list_coupons(), & &1.id) == [other.id, coupon.id]
    end

    test "change_coupon/2 builds a changeset and label helpers work" do
      assert %Ecto.Changeset{} = Coupons.change_coupon(%Coupon{})
      assert Coupon.normalize_code(" sale10 ") == "SALE10"
      assert Coupon.normalize_code(nil) == ""
      assert Coupon.discount_type_label("fixed") == "Số tiền cố định"
      assert Coupon.discount_type_label("percent") == "Phần trăm"
      assert Coupon.discount_type_label("other") == "other"
      assert length(Coupon.discount_type_options()) == 2
    end
  end

  describe "validating and calculating coupons" do
    test "fixed coupon discounts by value and is capped at subtotal" do
      coupon = coupon_fixture(%{"discount_type" => "fixed", "value" => "100000"})

      assert {:ok, %{code: code, discount: discount}} =
               Coupons.validate("  #{String.downcase(coupon.code)}  ", Decimal.new("500000"))

      assert code == coupon.code
      assert Decimal.equal?(discount, Decimal.new("100000"))

      big = coupon_fixture(%{"discount_type" => "fixed", "value" => "900000"})

      assert {:ok, %{discount: capped}} = Coupons.validate(big.code, Decimal.new("200000"))
      assert Decimal.equal?(capped, Decimal.new("200000"))
    end

    test "percent coupon calculates percentage discount" do
      coupon = coupon_fixture(%{"discount_type" => "percent", "value" => "15"})

      assert {:ok, %{discount: discount}} =
               Coupons.validate(coupon.code, Decimal.new("300000"))

      assert Decimal.equal?(discount, Decimal.new("45000.00"))
    end

    test "rejects blank, unknown, inactive, expired and exhausted coupons" do
      assert {:error, :blank} = Coupons.validate("", Decimal.new("100000"))
      assert {:error, :blank} = Coupons.validate("   ", Decimal.new("100000"))
      assert {:error, :not_found} = Coupons.validate("NOPE", Decimal.new("100000"))

      inactive = coupon_fixture(%{"active" => "false"})
      assert {:error, :inactive} = Coupons.validate(inactive.code, Decimal.new("100000"))

      yesterday = Date.add(Date.utc_today(), -1)

      expired =
        coupon_fixture(%{"expires_at" => Date.to_iso8601(yesterday)})

      assert {:error, :expired} = Coupons.validate(expired.code, Decimal.new("100000"))

      today = coupon_fixture(%{"expires_at" => Date.to_iso8601(Date.utc_today())})
      assert {:ok, _result} = Coupons.validate(today.code, Decimal.new("100000"))

      no_expiry = coupon_fixture(%{"expires_at" => ""})
      assert {:ok, _result} = Coupons.validate(no_expiry.code, Decimal.new("100000"))

      exhausted = coupon_fixture(%{"max_uses" => "1"})
      exhausted = exhausted |> Ecto.Changeset.change(used_count: 1) |> Repo.update!()
      assert {:error, :exhausted} = Coupons.validate(exhausted.code, Decimal.new("100000"))

      unlimited = coupon_fixture(%{"max_uses" => ""})
      unlimited = unlimited |> Ecto.Changeset.change(used_count: 999) |> Repo.update!()
      assert {:ok, _result} = Coupons.validate(unlimited.code, Decimal.new("100000"))
    end

    test "enforces minimum order amount" do
      coupon = coupon_fixture(%{"min_order_amount" => "200000"})

      assert {:error, {:below_minimum, min_amount}} =
               Coupons.validate(coupon.code, Decimal.new("150000"))

      assert Decimal.equal?(min_amount, Decimal.new("200000"))

      assert {:ok, _result} = Coupons.validate(coupon.code, Decimal.new("200000"))
    end

    test "validate_coupon/3 and calculate_discount/2 work on structs" do
      coupon = %Coupon{
        code: "PCT200",
        discount_type: "percent",
        value: Decimal.new("200"),
        min_order_amount: Decimal.new("0"),
        max_uses: nil,
        used_count: 0,
        active: true,
        expires_at: nil
      }

      assert {:ok, discount} = Coupons.validate_coupon(coupon, Decimal.new("100000"))
      assert Decimal.equal?(discount, Decimal.new("100000"))

      fixed = %Coupon{coupon | discount_type: "fixed", value: Decimal.new("50000")}
      assert Decimal.equal?(Coupons.calculate_discount(fixed, "80000"), Decimal.new("50000"))
    end

    test "formats clear error messages" do
      assert Coupons.error_message(:blank) == "Vui lòng nhập mã giảm giá."
      assert Coupons.error_message(:not_found) == "Mã giảm giá không tồn tại."
      assert Coupons.error_message(:inactive) == "Mã giảm giá đã ngừng hoạt động."
      assert Coupons.error_message(:expired) == "Mã giảm giá đã hết hạn."
      assert Coupons.error_message(:exhausted) == "Mã giảm giá đã hết lượt sử dụng."

      assert Coupons.error_message({:below_minimum, Decimal.new("200000")}) ==
               "Đơn hàng tối thiểu 200.000₫ để áp dụng mã giảm giá."

      assert Coupons.error_message(:unknown) == "Mã giảm giá không hợp lệ."
    end

    test "apply_for_order locks, increments usage and enforces max uses" do
      coupon = coupon_fixture(%{"max_uses" => "2", "value" => "100000"})

      assert {:ok, first} =
               Coupons.apply_for_order(Repo, coupon.code, Decimal.new("500000"))

      assert first.code == coupon.code
      assert Decimal.equal?(first.discount, Decimal.new("100000"))
      assert Repo.get!(Coupon, coupon.id).used_count == 1

      assert {:ok, _second} =
               Coupons.apply_for_order(Repo, coupon.code, Decimal.new("500000"))

      assert Repo.get!(Coupon, coupon.id).used_count == 2

      assert {:error, :exhausted} =
               Coupons.apply_for_order(Repo, coupon.code, Decimal.new("500000"))

      assert Repo.get!(Coupon, coupon.id).used_count == 2
      assert {:error, :blank} = Coupons.apply_for_order(Repo, "", Decimal.new("1"))
      assert {:error, :not_found} = Coupons.apply_for_order(Repo, "NOPE", Decimal.new("1"))
    end
  end

  describe "placing orders with coupons" do
    test "stores coupon code, discount amount and total for a fixed coupon" do
      product = product_fixture(%{price: "1000000", stock_quantity: 5})
      coupon = coupon_fixture(%{"discount_type" => "fixed", "value" => "100000"})

      assert {:ok, %Order{} = order} =
               Orders.place_order(%{to_string(product.id) => 1}, @order_attrs,
                 coupon_code: coupon.code
               )

      assert order.subtotal |> Decimal.equal?(Decimal.new("1000000"))
      assert Decimal.equal?(order.shipping_fee, Decimal.new("30000"))
      assert order.coupon_code == coupon.code
      assert Decimal.equal?(order.discount_amount, Decimal.new("100000"))
      assert Decimal.equal?(order.total, Decimal.new("930000"))
      assert Repo.get!(Coupon, coupon.id).used_count == 1
    end

    test "supports percent coupons and lowercase codes" do
      product = product_fixture(%{price: "500000", stock_quantity: 5})
      coupon = coupon_fixture(%{"discount_type" => "percent", "value" => "10"})

      assert {:ok, order} =
               Orders.place_order(%{to_string(product.id) => 2}, @order_attrs,
                 coupon_code: String.downcase(coupon.code)
               )

      assert Decimal.equal?(order.subtotal, Decimal.new("1000000"))
      assert order.coupon_code == coupon.code
      assert Decimal.equal?(order.discount_amount, Decimal.new("100000"))
      assert Decimal.equal?(order.total, Decimal.new("930000"))
      assert Repo.get!(Coupon, coupon.id).used_count == 1
    end

    test "exhausted coupons reject the order without extra usage" do
      product = product_fixture(%{price: "500000", stock_quantity: 5})
      coupon = coupon_fixture(%{"max_uses" => "1", "value" => "50000"})

      assert {:ok, _first} =
               Orders.place_order(%{to_string(product.id) => 1}, @order_attrs,
                 coupon_code: coupon.code
               )

      assert {:error, {:invalid_coupon, :exhausted}} =
               Orders.place_order(%{to_string(product.id) => 1}, @order_attrs,
                 coupon_code: coupon.code
               )

      assert Repo.aggregate(Order, :count) == 1
      assert Repo.get!(Coupon, coupon.id).used_count == 1
    end

    test "expired, inactive, unknown and below-minimum coupons reject the order" do
      product = product_fixture(%{price: "100000", stock_quantity: 5})
      cart = %{to_string(product.id) => 1}

      expired =
        coupon_fixture(%{"expires_at" => Date.to_iso8601(Date.add(Date.utc_today(), -1))})

      inactive = coupon_fixture(%{"active" => "false"})
      minimum = coupon_fixture(%{"min_order_amount" => "500000"})

      assert {:error, {:invalid_coupon, :expired}} =
               Orders.place_order(cart, @order_attrs, coupon_code: expired.code)

      assert {:error, {:invalid_coupon, :inactive}} =
               Orders.place_order(cart, @order_attrs, coupon_code: inactive.code)

      assert {:error, {:invalid_coupon, :not_found}} =
               Orders.place_order(cart, @order_attrs, coupon_code: "MISSING")

      assert {:error, {:invalid_coupon, {:below_minimum, min_amount}}} =
               Orders.place_order(cart, @order_attrs, coupon_code: minimum.code)

      assert Decimal.equal?(min_amount, Decimal.new("500000"))
      assert Repo.aggregate(Order, :count) == 0
      assert Repo.get!(Coupon, expired.id).used_count == 0
      assert Repo.get!(Coupon, inactive.id).used_count == 0
      assert Repo.get!(Coupon, minimum.id).used_count == 0
    end

    test "a failed order does not consume coupon usage" do
      product = product_fixture(%{price: "1000000", stock_quantity: 1})
      coupon = coupon_fixture(%{"max_uses" => "5"})

      assert {:error, {:invalid_cart, {:insufficient_stock, _, 1}}} =
               Orders.place_order(%{to_string(product.id) => 2}, @order_attrs,
                 coupon_code: coupon.code
               )

      assert Repo.aggregate(Order, :count) == 0
      assert Repo.get!(Coupon, coupon.id).used_count == 0
    end
  end
end
