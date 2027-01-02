defmodule MyStoreWeb.StoreComponents do
  @moduledoc """
  Shared UI components and helpers for the public storefront and catalog.
  """
  use Phoenix.Component
  use MyStoreWeb, :verified_routes

  import Phoenix.Controller, only: [get_csrf_token: 0]
  import MyStoreWeb.Format

  alias MyStore.Catalog.Product

  @doc """
  Renders a product card linking to the public product detail page.
  """
  attr :product, Product, required: true

  def store_product_card(assigns) do
    assigns =
      assigns
      |> assign(
        :discount,
        discount_percent(assigns.product.price, assigns.product.old_price)
      )
      |> assign(:primary_image, Product.primary_image(assigns.product))

    ~H"""
    <div class="tmpl-item-product">
      <div class="c-item">
        <.link
          href={~p"/products/#{@product.id}"}
          class="product-image-link"
          aria-label={"Xem #{@product.product_name}"}
        >
          <div class="product-image">
            <img
              :if={@primary_image}
              class="img-responsive img-prd product-photo"
              src={@primary_image.file_path}
              width="170"
              height="170"
              loading="lazy"
              alt={@product.product_name}
            />
            <div :if={is_nil(@primary_image)} class="product-placeholder">
              <span>{product_initial(@product.product_name)}</span>
            </div>
            <div class="box-absolute">
              <div :if={@discount} class="discount-box">-{@discount}%</div>
              <div :if={@product.new_status == 1} class="installment-box">Mới</div>
            </div>
          </div>
        </.link>

        <p class="product-meta">
          {Product.brand_label(@product.brand)} · {Product.category_label(@product.category)}
        </p>

        <.link href={~p"/products/#{@product.id}"} class="product-name">
          {@product.product_name}
        </.link>

        <.rating_summary
          average={@product.rating_average}
          count={@product.review_count}
          compact
        />

        <div class="product-tech">
          <span :if={@product.screen_size}>{@product.screen_size}</span>
          <span :if={@product.refresh_rate}>{@product.refresh_rate}</span>
          <span :if={@product.ram}>{@product.ram}GB RAM</span>
          <span :if={@product.storage}>{@product.storage}GB</span>
        </div>

        <div class="product-price">
          <span class="price">{price(@product.price)}</span>
          <del
            :if={
              @product.old_price &&
                Decimal.compare(@product.old_price, Decimal.new(0)) == :gt &&
                Decimal.compare(@product.old_price, @product.price) == :gt
            }
            class="price-old"
          >
            {price(@product.old_price)}
          </del>
        </div>

        <div class="product-status">
          <span class={[
            "stock-tag",
            @product.stock_status == 0 && "stock-in",
            @product.stock_status == 1 && "stock-out",
            @product.stock_status == 2 && "stock-coming"
          ]}>
            {Product.stock_status_label(@product.stock_status)}
          </span>
          <span :if={@product.installment}>Trả góp 0%</span>
        </div>

        <div class="product-card-footer">
          <.link href={~p"/products/#{@product.id}"} class="card-detail-link">
            Xem chi tiết &rarr;
          </.link>

          <form
            :if={@product.stock_status == 0}
            action={~p"/cart/items"}
            method="post"
            class="card-add-cart-form"
          >
            <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
            <input type="hidden" name="product_id" value={@product.id} />
            <input type="hidden" name="quantity" value="1" />
            <button type="submit" class="btn-add-cart">Thêm vào giỏ</button>
          </form>

          <span :if={@product.stock_status != 0} class="btn-add-cart disabled">
            {Product.stock_status_label(@product.stock_status)}
          </span>
        </div>
      </div>
    </div>
    """
  end

  @doc """
  Renders a compact rating summary with stars, average and review count.
  """
  attr :average, :float, default: nil
  attr :count, :integer, default: 0
  attr :compact, :boolean, default: false

  def rating_summary(assigns) do
    assigns =
      assigns
      |> assign(:stars, star_string(assigns.average))
      |> assign(:average_label, format_average(assigns.average))

    ~H"""
    <div class={["rating-summary", @compact && "rating-summary-compact"]}>
      <span class="rating-stars" aria-hidden="true">{@stars}</span>
      <span :if={@count > 0} class="rating-text">
        {@average_label}/5 ({@count} đánh giá)
      </span>
      <span :if={@count == 0} class="rating-text">Chưa có đánh giá</span>
    </div>
    """
  end

  def star_string(nil), do: "☆☆☆☆☆"

  def star_string(value) when is_number(value) do
    filled = value |> round() |> max(0) |> min(5)
    String.duplicate("★", filled) <> String.duplicate("☆", 5 - filled)
  end

  def star_string(_value), do: "☆☆☆☆☆"

  def format_average(nil), do: "0.0"
  def format_average(value) when is_float(value), do: :erlang.float_to_binary(value, decimals: 1)
  def format_average(value) when is_integer(value), do: "#{value}.0"
  def format_average(_value), do: "0.0"

  @doc """
  Renders the coupon apply/remove box used on cart and checkout pages.

  `coupon` is the resolved map from `MyStoreWeb.CouponSession.resolve/2`.
  """
  attr :coupon, :map, required: true
  attr :return_to, :string, required: true
  attr :input_id, :string, default: "coupon-code"

  def coupon_box(assigns) do
    ~H"""
    <div class="coupon-box">
      <%= if @coupon.coupon do %>
        <div class="coupon-applied">
          <div class="coupon-applied-info">
            <span class="coupon-label">Mã giảm giá</span>
            <strong class="coupon-code">{@coupon.code}</strong>
          </div>
          <span class="coupon-discount">-{price(@coupon.discount)}</span>
          <form action={~p"/cart/coupon"} method="post" class="coupon-remove-form">
            <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
            <input type="hidden" name="_method" value="delete" />
            <input type="hidden" name="return_to" value={@return_to} />
            <button type="submit" class="btn-sm btn-danger">Bỏ mã</button>
          </form>
        </div>
      <% else %>
        <form action={~p"/cart/coupon"} method="post" class="coupon-apply-form">
          <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
          <input type="hidden" name="return_to" value={@return_to} />
          <label for={@input_id} class="filter-label">Mã giảm giá</label>
          <div class="coupon-input-row">
            <input
              id={@input_id}
              type="text"
              name="code"
              value={@coupon.code || ""}
              class="filter-input"
              placeholder="Nhập mã giảm giá"
              autocomplete="off"
            />
            <button type="submit" class="btn-sm">Áp dụng</button>
          </div>
        </form>

        <p :if={@coupon.error} class="coupon-error" role="alert">{@coupon.error}</p>

        <form
          :if={@coupon.code}
          action={~p"/cart/coupon"}
          method="post"
          class="coupon-remove-form"
        >
          <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
          <input type="hidden" name="_method" value="delete" />
          <input type="hidden" name="return_to" value={@return_to} />
          <button type="submit" class="btn-sm btn-danger">Bỏ mã</button>
        </form>
      <% end %>
    </div>
    """
  end

  @doc """
  Builds a `/catalog` URL preserving active filters and setting the page.
  """
  def catalog_path(filters \\ %{}, page \\ 1) do
    filters = filters || %{}

    params =
      filters
      |> Enum.reject(fn {key, value} ->
        key in ["page", :page] or value in [nil, ""]
      end)
      |> Enum.map(fn {key, value} -> {to_string(key), to_string(value)} end)
      |> maybe_put_page(page)

    case params do
      [] -> ~p"/catalog"
      _ -> "/catalog?" <> URI.encode_query(params)
    end
  end

  def category_icon(1), do: "📱"
  def category_icon(2), do: "📟"
  def category_icon(3), do: "🎧"
  def category_icon(4), do: "🏠"
  def category_icon(_), do: "🛍️"

  def product_initial(nil), do: "?"

  def product_initial(name) do
    name
    |> to_string()
    |> String.trim()
    |> String.first()
    |> case do
      nil -> "?"
      character -> String.upcase(character)
    end
  end

  defp maybe_put_page(params, page) when page in [nil, 1], do: params

  defp maybe_put_page(params, page) when is_integer(page) and page > 1 do
    [{"page", Integer.to_string(page)} | params]
  end

  defp maybe_put_page(params, page) do
    maybe_put_page(params, String.to_integer(to_string(page)))
  rescue
    ArgumentError -> params
  end
end
