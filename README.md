# MyStore — Quản lý cửa hàng (Phoenix / Elixir)

Ứng dụng quản lý cửa hàng đơn giản được viết lại từ bản Ruby on Rails sang **Elixir + Phoenix Framework**.

## Chức năng

- **Xác thực người dùng**: đăng ký, đăng nhập, đăng xuất, cài đặt tài khoản (đổi thông tin cá nhân / mật khẩu), xoá tài khoản.
- **Quản lý sản phẩm (CRUD)**: xem danh sách, tìm/xem chi tiết, thêm, sửa, xoá sản phẩm với đầy đủ trường dữ liệu của bản Rails cũ:
  - `product_name`, `category`, `brand`, `price`, `old_price`, `stock_status`, `new_status`, `screen_size`, `refresh_rate`, `ram`, `storage`, `installment`.
- **Trang chủ cửa hàng**: giữ nguyên nội dung/trình bày các khối sản phẩm nổi bật (điện thoại, nhà thông minh, phụ kiện) từ bản Rails, kèm khu vực sản phẩm mới trong cửa hàng lấy từ database.
- **JSON API + JWT** (port từ `JsonWebToken` / `JwtStrategy` cũ):
  - `POST /api/log-in` → trả về `access_token` (HS256, hết hạn sau 30 phút).
  - `GET/POST /api/products`, `GET/PUT/PATCH/DELETE /api/products/:id` với header `Authorization: Bearer <token>`.

## Yêu cầu

- Elixir `1.16+`, Erlang/OTP `27` (hoặc OTP tương thích)
- PostgreSQL `14+`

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

Có thể ghi đè bằng các biến môi trường:

| Biến | Mặc định (dev) |
| --- | --- |
| `POSTGRES_HOST` | `localhost` |
| `POSTGRES_PORT` | `5432` |
| `POSTGRES_USERNAME` | `postgres` |
| `POSTGRES_PASSWORD` | `postgres` |
| `POSTGRES_DATABASE` | `my_store_dev` (test: `my_store_test`) |

Ví dụ:

```bash
POSTGRES_USERNAME=myuser POSTGRES_PASSWORD=mypass mix setup
```

### Tài khoản mẫu (sau khi seed)

- Email: `admin@mystore.vn`
- Mật khẩu: `password123`

## Kiểm thử

```bash
mix test
```

(Migration cho test database được chạy tự động bởi alias `mix test`; cần PostgreSQL đang chạy với cấu hình như trên.)

## Cấu trúc chính

```
lib/my_store/
  accounts.ex              # Context tài khoản (đăng ký, đăng nhập, cài đặt)
  accounts/user.ex         # Schema + changeset User
  accounts/token.ex        # JWT HS256 (port từ JsonWebToken)
  catalog.ex               # Context sản phẩm (CRUD)
  catalog/product.ex       # Schema + changeset Product
  home_content.ex          # Nội dung tĩnh trang chủ (port từ app/views/base)
lib/my_store_web/
  router.ex                # Route web + API
  user_auth.ex             # Session auth (port từ Devise)
  api_auth.ex              # Bearer JWT plug (port từ JwtStrategy)
  controllers/             # Page, Product, UserSession, UserRegistration, UserSettings, Api::*
  components/layouts/      # Layout header/footer
  format.ex                # Format giá tiền / ngày giờ
priv/repo/migrations/      # users, products
priv/repo/seeds.exs        # Dữ liệu mẫu
assets/css/app.css         # Tailwind + CSS trang chủ/CRUD
```

## Ghi chú chuyển đổi từ Rails

- Devise → session cookie + `bcrypt_elixir` (`MyStoreWeb.UserAuth`).
- `app/models/product.rb` → `MyStore.Catalog.Product` (giữ nguyên tên cột/bảng `products`).
- `app/models/user.rb` → `MyStore.Accounts.User` (dùng `hashed_password` theo chuẩn Phoenix).
- `app/lib/json_web_token.rb` + `config/initializers/jwt_strategy.rb` → `MyStore.Accounts.Token` + `MyStoreWeb.ApiAuth`.
- `ActiveRecord` → `Ecto`; `ActionController`/ERB → Phoenix controllers/HEEx; `routes.rb` → `router.ex`.
- Toàn bộ code Ruby/Rails cũ đã được thay thế (lịch sử vẫn còn trong git).
