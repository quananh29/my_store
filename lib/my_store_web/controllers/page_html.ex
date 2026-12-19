defmodule MyStoreWeb.PageHTML do
  use MyStoreWeb, :html

  import MyStoreWeb.Format

  alias MyStore.Catalog.Product

  embed_templates "page_html/*"

  attr :title, :string, required: true
  attr :categories, :list, default: []
  attr :all, :any, default: nil

  def section_title(assigns) do
    ~H"""
    <div class="title-block">
      <h2>{@title}</h2>
      <div class="list-cat">
        <a
          :for={{name, url} <- @categories}
          title={name}
          class="item-cat"
          href={url}
          target="_blank"
          rel="noopener noreferrer"
        >
          <span>{name}</span>
        </a>
        <a
          :if={@all}
          title={@title}
          class="item-all"
          href={elem(@all, 0)}
          target={if String.starts_with?(elem(@all, 0), "/"), do: "_self", else: "_blank"}
          rel="noopener noreferrer"
        >
          Xem tất cả <b :if={elem(@all, 1)}>{elem(@all, 1)}</b> sản phẩm
        </a>
      </div>
    </div>
    """
  end

  attr :category, :map, required: true

  def category_tile(assigns) do
    ~H"""
    <a class="b-item-cat" href={@category.url} target="_blank" rel="noopener noreferrer">
      <img
        src={@category.image}
        alt={@category.name}
        class="img-responsive"
        loading="lazy"
      />
      <div>
        <p class="name-cat">{@category.name}</p>
        <p class="link-cat">Xem tất cả &rarr;</p>
      </div>
    </a>
    """
  end

  attr :product, :map, required: true

  def product_card(assigns) do
    ~H"""
    <div class="tmpl-item-product">
      <div class="c-item">
        <a href={@product.url} target="_blank" rel="noopener noreferrer">
          <div class="product-image">
            <img
              class="img-responsive img-prd"
              src={@product.image}
              width="170"
              height="170"
              loading="lazy"
              alt={@product.name}
            />
            <div class="box-absolute">
              <div :if={@product.discount} class="discount-box">{@product.discount}</div>
              <div :if={@product.installment} class="installment-box">{@product.installment}</div>
            </div>
          </div>
        </a>
        <a
          href={@product.url}
          target="_blank"
          rel="noopener noreferrer"
          class="product-name"
        >
          {@product.name}
        </a>
        <div :if={@product.variants != []} class="list-type">
          <span
            :for={{variant, index} <- Enum.with_index(@product.variants)}
            class={["a-same", index == 0 && "active"]}
          >
            {variant}
          </span>
        </div>
        <div :if={@product.tech != []} class="product-tech">
          <span :for={{tooltip, value} <- @product.tech} title={tooltip}>{value}</span>
        </div>
        <div class="product-price">
          <span class="price">{@product.price}</span>
          <del :if={@product.old_price} class="price-old">{@product.old_price}</del>
        </div>
        <div class="product-status">
          <span :for={status <- @product.statuses}>{status}</span>
          <div class="product-rate">
            <span class="star-rating">★ {@product.rating}</span>
          </div>
        </div>
      </div>
    </div>
    """
  end

  attr :product, Product, required: true

  def db_product_card(assigns) do
    ~H"""
    <div class="tmpl-item-product">
      <div class="c-item">
        <a href={~p"/products/#{@product.id}"}>
          <div class="product-image">
            <div class="product-placeholder">
              <span>{String.first(@product.product_name || "?")}</span>
            </div>
            <div class="box-absolute">
              <div :if={@product.new_status == 1} class="installment-box">Mới</div>
            </div>
          </div>
        </a>
        <a href={~p"/products/#{@product.id}"} class="product-name">
          {@product.product_name}
        </a>
        <div class="list-type">
          <span class="a-same active">{Product.category_label(@product.category)}</span>
          <span class="a-same">{Product.brand_label(@product.brand)}</span>
        </div>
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
                Decimal.compare(@product.old_price, Decimal.new(0)) == :gt
            }
            class="price-old"
          >
            {price(@product.old_price)}
          </del>
        </div>
        <div class="product-status">
          <span>{Product.stock_status_label(@product.stock_status)}</span>
          <span :if={@product.installment}>Trả góp 0%</span>
        </div>
      </div>
    </div>
    """
  end
end
