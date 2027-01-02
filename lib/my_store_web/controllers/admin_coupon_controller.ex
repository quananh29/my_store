defmodule MyStoreWeb.AdminCouponController do
  use MyStoreWeb, :controller

  alias MyStore.Coupons
  alias MyStore.Coupons.Coupon

  def index(conn, _params) do
    coupons = Coupons.list_coupons()

    render(conn, :index,
      page_title: "Quản lý mã giảm giá",
      coupons: coupons
    )
  end

  def new(conn, _params) do
    changeset = Coupons.change_coupon(%Coupon{})

    render(conn, :new,
      page_title: "Thêm mã giảm giá",
      form: to_form(changeset, as: "coupon")
    )
  end

  def create(conn, %{"coupon" => coupon_params}) do
    case Coupons.create_coupon(coupon_params) do
      {:ok, coupon} ->
        conn
        |> put_flash(:info, "Đã thêm mã giảm giá #{coupon.code}.")
        |> redirect(to: ~p"/admin/coupons")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể tạo mã giảm giá. Vui lòng kiểm tra lại thông tin.")
        |> render(:new,
          page_title: "Thêm mã giảm giá",
          form: to_form(changeset, as: "coupon")
        )
    end
  end

  def create(conn, _params) do
    conn
    |> put_flash(:error, "Dữ liệu mã giảm giá không hợp lệ.")
    |> redirect(to: ~p"/admin/coupons/new")
  end

  def edit(conn, %{"id" => id}) do
    coupon = Coupons.get_coupon!(id)
    changeset = Coupons.change_coupon(coupon)

    render(conn, :edit,
      page_title: "Sửa mã giảm giá",
      coupon: coupon,
      form: to_form(changeset, as: "coupon")
    )
  end

  def update(conn, %{"id" => id, "coupon" => coupon_params}) do
    coupon = Coupons.get_coupon!(id)

    case Coupons.update_coupon(coupon, coupon_params) do
      {:ok, coupon} ->
        conn
        |> put_flash(:info, "Đã cập nhật mã giảm giá #{coupon.code}.")
        |> redirect(to: ~p"/admin/coupons")

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_flash(:error, "Không thể cập nhật mã giảm giá. Vui lòng kiểm tra lại thông tin.")
        |> render(:edit,
          page_title: "Sửa mã giảm giá",
          coupon: coupon,
          form: to_form(changeset, as: "coupon")
        )
    end
  end

  def update(conn, %{"id" => id}) do
    conn
    |> put_flash(:error, "Dữ liệu mã giảm giá không hợp lệ.")
    |> redirect(to: ~p"/admin/coupons/#{id}/edit")
  end

  def delete(conn, %{"id" => id}) do
    coupon = Coupons.get_coupon!(id)
    {:ok, _coupon} = Coupons.delete_coupon(coupon)

    conn
    |> put_flash(:info, "Đã xoá mã giảm giá.")
    |> redirect(to: ~p"/admin/coupons")
  end
end
