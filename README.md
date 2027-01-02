# MyStore — Quản lý cửa hàng (Phoenix / Elixir)

Ứng dụng cửa hàng điện tử được viết lại từ bản Ruby on Rails sang **Elixir + Phoenix Framework**.

## Chức năng

- **Storefront công khai**:
  - Trang chủ `/`: hero tìm kiếm, danh mục sản phẩm, sản phẩm mới nhất, sản phẩm đang giảm giá, thương hiệu nổi bật.
  - Catalog `/catalog`: tìm kiếm theo tên, lọc theo danh mục/thương hiệu/khoảng giá, sắp xếp (mới nhất, giá tăng/giảm, tên A-Z) và phân trang.
  - Chi tiết sản phẩm `/products/:id`: giá, giảm giá, thông số kỹ thuật, tình trạng kho, sản phẩm cùng danh mục.
- **Giỏ hàng** (`/cart`, session-based): thêm sản phẩm từ card/chi tiết, cập nhật số lượng, xoá sản phẩm, xoá toàn bộ, badge số lượng trên header, cảnh báo hàng không khả dụng.
- **Thanh toán & đơn hàng** (`/checkout`): form thông tin khách hàng, địa chỉ giao hàng, ghi chú, thanh toán COD; tạo đơn hàng + `order_items` trong transaction, snapshot giá/tên sản phẩm, kiểm tra và trừ tồn kho, xoá giỏ sau khi đặt thành công.
- **Sổ địa chỉ & phương thức giao hàng**: khách đã đăng nhập quản lý địa chỉ nhận hàng tại `/account/addresses` (thêm/sửa/xoá, chọn mặc định); checkout hỗ trợ chọn địa chỉ đã lưu hoặc nhập địa chỉ khách vãng lai; chọn phương thức giao hàng cấu hình phí cố định (`standard` 30.000₫ / `express` 60.000₫, chỉnh trong `config/config.exs`), lưu snapshot phương thức/phí/địa chỉ và cộng phí vào tổng đơn.
- **Đánh giá sản phẩm**: khách đã đăng nhập đánh giá 1 lần/sản phẩm (1–5 sao + nhận xét), sửa/xoá đánh giá của mình; điểm trung bình và số lượt đánh giá hiển thị trên thẻ sản phẩm, catalog và trang chi tiết; admin quản lý và ẩn/hiện đánh giá không phù hợp tại `/admin/reviews`.
- **Mã giảm giá & khuyến mãi**: admin quản lý mã giảm giá tại `/admin/coupons` (cố định hoặc phần trăm, đơn tối thiểu, giới hạn lượt dùng, ngày hết hạn, bật/tắt); khách áp dụng/bỏ mã tại giỏ hàng hoặc thanh toán với thông báo lỗi rõ ràng; đơn hàng lưu snapshot mã và số tiền giảm, tự động tăng lượt dùng khi đặt hàng thành công.
- **Xác nhận đơn hàng** (`/orders/:order_code`): trang thành công hiển thị mã đơn, trạng thái, sản phẩm, tổng tiền, thông tin nhận hàng/thanh toán; khách xem đơn vừa đặt qua session, khách đăng nhập xem đơn của mình; trang 404 thân thiện khi không tìm thấy.
- **Quản lý đơn hàng (Admin)** (`/admin/orders`, yêu cầu quyền **admin**): thống kê số đơn theo trạng thái, lọc trạng thái, tìm kiếm theo mã đơn/tên/email/SĐT, phân trang; xem chi tiết; cập nhật trạng thái theo quy trình và hoàn tồn kho khi huỷ đơn.
- **Quản trị sản phẩm (CRUD)** tại `/admin/products` (yêu cầu quyền **admin**): thêm/sửa/xoá sản phẩm với đầy đủ trường dữ liệu (`product_name`, `sku`, `description`, `warranty_months`, `category`, `brand`, `price`, `old_price`, `stock_status`, `stock_quantity`, `new_status`, `screen_size`, `refresh_rate`, `ram`, `storage`, `installment`); SKU duy nhất, chuẩn hoá uppercase; tìm kiếm catalog theo tên hoặc SKU.
- **Chi tiết sản phẩm nâng cao**: hiển thị SKU, thời hạn bảo hành và mô tả chi tiết sản phẩm; API JSON trả thêm `sku`, `description`, `warranty_months`.
- **Quản lý kho (Admin)** (`/admin/inventory`, yêu cầu quyền **admin**): theo dõi tồn kho, thống kê tổng sản phẩm/tổng tồn/sắp hết hàng/hết hàng, tìm kiếm theo tên/SKU, lọc mức tồn kho; điều chỉnh nhập kho/xuất kho/kiểm kê kèm ghi chú; lịch sử biến động tồn kho (`stock_movements`) ghi nhận cả khi đặt hàng và huỷ đơn; cảnh báo sắp hết hàng trên trang sản phẩm và kho.
- **Ảnh sản phẩm & gallery**: admin upload/thay thế/xoá ảnh chính và ảnh gallery (JPG/PNG/WEBP, tối đa 5MB); lưu local tại `priv/static/uploads/products` (có thể đặt `UPLOAD_DIR`); product card/trang chi tiết hiển thị ảnh thật kèm gallery thumbnail, fallback placeholder khi chưa có ảnh.
- **Giao diện Astryx (Meta) + React 19 islands**:
  - Dùng chính thức token/CSS/font của `@astryxdesign/theme-neutral` (Astryx Beta, MIT), Figtree font, palette neutral, radius/shadow/typography tokens.
  - **React islands thật** dùng `@astryxdesign/core` (`Button`, `Card`, `Badge`, `TextInput`, `TextArea`): chuyển **Light/Dark mode** trên header (lưu localStorage, theo `prefers-color-scheme`), gallery sản phẩm ở trang chi tiết và form điều chỉnh tồn kho.
  - Hỗ trợ **dark mode toàn giao diện** bằng token Astryx `light-dark()` + override tương thích; bootstrap theme trong `<head>` tránh nháy giao diện.
  - Chi tiết nghiên cứu & tích hợp: [docs/ASTRYX_THEME.md](docs/ASTRYX_THEME.md).
- **Xác thực & phân quyền**: đăng ký, đăng nhập, đăng xuất, cài đặt tài khoản (đổi thông tin/mật khẩu), xoá tài khoản; vai trò `admin` / `customer` (mặc định `customer`, không tự nâng quyền từ form).
- **Lịch sử đơn hàng khách hàng** (`/account/orders`, `/account/orders/:order_code`): khách đã đăng nhập xem danh sách đơn của mình, trạng thái, tổng tiền, chi tiết sản phẩm/thông tin nhận hàng; 404 thân thiện khi xem đơn không thuộc tài khoản.
- **JSON API + JWT**:
  - `POST /api/log-in` → trả về `access_token` (HS256, hết hạn sau 30 phút).
  - `GET/POST /api/products`, `GET/PUT/PATCH/DELETE /api/products/:id` với header `Authorization: Bearer <token>`.

Xem lộ trình phát triển tại [ROADMAP.md](ROADMAP.md).

## Yêu cầu

- Elixir `1.16+`, Erlang/OTP `27` (hoặc OTP tương thích)
- PostgreSQL `14+`
- Node.js + npm (cho React/Astryx packages trong `assets/`; `mix setup` tự chạy `npm install`)

## Cài đặt & chạy

```bash
# Cài dependencies, tạo database, chạy migration, seed dữ liệu mẫu và build assets
mix setup

# Chạy server ở http://localhost:4000
mix phx.server
```

Hoặc chạy bằng Docker Compose (app ở `http://localhost:3005`):

```bash
docker compose up --build
```

### Biến môi trường database

Mặc định (development): `localhost:5432`, user/password `postgres`/`postgres`, database `my_store_dev`.

| Biến | Mặc định (dev) |
| --- | --- |
| `POSTGRES_HOST` | `localhost` |
| `POSTGRES_PORT` | `5432` |
| `POSTGRES_USERNAME` | `postgres` |
| `POSTGRES_PASSWORD` | `postgres` |
| `POSTGRES_DATABASE` | `my_store_dev` (test: `my_store_test`) |

### Tài khoản mẫu (sau khi seed)

- Admin: `admin@mystore.vn` / `password123`
- Khách hàng mới đăng ký mặc định có vai trò `customer`; có thể đổi role trong DB/console khi cần.

Catalog mẫu gồm 12 sản phẩm thuộc 4 danh mục (điện thoại, máy tính bảng, phụ kiện, nhà thông minh).

## Kiểm thử

```bash
mix test
```

## Cấu trúc chính

```
lib/my_store/
  accounts.ex              # Context tài khoản (đăng ký, đăng nhập, cài đặt, phân quyền)
  accounts/user.ex         # Schema + changeset User (role admin/customer)
  accounts/token.ex        # JWT HS256 (port từ JsonWebToken)
  cart.ex                  # Giỏ hàng: thêm/cập nhật/xoá, tính tạm tính từ DB
  addresses.ex             # Context sổ địa chỉ khách hàng: CRUD, mặc định, phạm vi theo user
  addresses/address.ex     # Schema + changeset Address (người nhận, SĐT, địa chỉ, mặc định)
  orders.ex                # Context đơn hàng: đặt hàng, phí ship, tìm/lọc/phân trang, cập nhật trạng thái + hoàn kho
  orders/delivery.ex       # Phương thức giao hàng cấu hình + phí cố định (standard/express)
  orders/order.ex          # Schema + changeset Order (khách hàng, trạng thái, shipping_method, tổng tiền)
  reviews.ex               # Context đánh giá: tạo/sửa/xoá, thống kê điểm, kiểm duyệt admin
  reviews/review.ex        # Schema + changeset Review (rating 1-5, bình luận, trạng thái visible/hidden)
  coupons.ex               # Context mã giảm giá: CRUD, validate, tính giảm giá, tăng lượt dùng trong transaction
  coupons/coupon.ex        # Schema + changeset Coupon (code, loại giảm, giá trị, min, max uses, hạn, active)
  orders/order_item.ex     # Schema OrderItem (snapshot sản phẩm)
  storage.ex               # Validate/lưu/xoá ảnh upload local (JPG/PNG/WEBP, max 5MB)
  inventory.ex             # Context kho: điều chỉnh tồn kho, lịch sử biến động, thống kê/cảnh báo tồn thấp
  inventory/stock_movement.ex # Schema StockMovement (sản phẩm, đơn hàng, thay đổi, lý do, ghi chú)
  inventory/stock_adjustment.ex # Embedded schema validate form điều chỉnh kho
  catalog.ex               # Context sản phẩm: CRUD, tìm kiếm/lọc/sắp xếp/phân trang
  catalog/product.ex       # Schema + changeset Product (ảnh chính/gallery helpers)
  catalog/product_image.ex # Schema ProductImage (file_path, position)
lib/my_store_web/
  router.ex                # Route storefront công khai, admin, auth, API
  user_auth.ex             # Session auth (port từ Devise)
  cart_session.ex          # Plug nạp/ghi giỏ hàng trong session
  order_session.ex         # Lưu mã đơn gần đây trong session cho khách
  api_auth.ex              # Bearer JWT plug (port từ JwtStrategy)
  components/
    store_components.ex    # Product card, helper catalog dùng chung
    layouts/               # Layout header/footer
  controllers/
    page_controller.ex     # Trang chủ storefront
    catalog_controller.ex  # Catalog công khai + chi tiết sản phẩm
    cart_controller.ex     # Giỏ hàng (session)
    checkout_controller.ex # Thanh toán & tạo đơn hàng
    order_controller.ex    # Xem xác nhận đơn hàng theo mã đơn
    account_order_controller.ex # Lịch sử đơn hàng của khách đăng nhập
    admin_order_controller.ex # Quản trị danh sách/chi tiết/cập nhật trạng thái đơn
    product_controller.ex  # CRUD quản trị (/admin/products)
    api/                   # JSON API
  format.ex                # Format giá tiền, ngày giờ, phần trăm giảm giá
priv/repo/migrations/      # users, products, orders, order_items, product details, product_images
priv/repo/seeds.exs        # Dữ liệu mẫu (12 sản phẩm + admin)
docs/ASTRYX_THEME.md       # Nghiên cứu Astryx & ghi chú tích hợp theme
assets/css/app.css         # Tailwind + Astryx theme tokens + CSS storefront/admin
assets/vendor/astryx/      # Astryx theme-neutral CSS + license (vendored)
priv/static/fonts/astryx/  # Figtree woff2 fonts + license
```
