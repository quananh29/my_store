# MyStore Roadmap

Mục tiêu: xây dựng một cửa hàng điện tử trực tuyến đầy đủ tính năng trên Elixir/Phoenix.

## Đã hoàn thành

- [x] **Ngày 1 — Storefront công khai & catalog**
  - Trang chủ công khai với hero tìm kiếm, danh mục, sản phẩm mới, sản phẩm giảm giá, thương hiệu.
  - `/catalog`: danh sách sản phẩm công khai, tìm kiếm theo tên, lọc theo danh mục/thương hiệu/khoảng giá, sắp xếp và phân trang.
  - `/products/:id`: trang chi tiết sản phẩm công khai với thông số, giá/giảm giá, tình trạng kho, sản phẩm cùng danh mục.
  - Tách khu vực quản trị sản phẩm sang `/admin/products` (yêu cầu đăng nhập); giữ nguyên JSON API + JWT.
- [x] **Ngày 2 — Giỏ hàng**
  - Thêm sản phẩm vào giỏ từ product card và trang chi tiết.
  - Trang `/cart`: xem giỏ, cập nhật số lượng, xoá từng sản phẩm, xoá toàn bộ.
  - Giỏ lưu trong session, badge số lượng trên header, cảnh báo sản phẩm hết hàng.
- [x] **Ngày 3 — Thanh toán & tạo đơn hàng**
  - Trang `/checkout`: form thông tin khách hàng, địa chỉ giao hàng, ghi chú, phương thức COD.
  - Tạo đơn hàng + `order_items` trong transaction, snapshot tên/giá sản phẩm tại thời điểm mua.
  - Kiểm tra tồn kho và trừ `stock_quantity` khi đặt hàng; xoá giỏ sau khi đặt thành công.
  - Quản trị sản phẩm có trường số lượng tồn kho.
- [x] **Ngày 4 — Trang xác nhận đơn hàng**
  - `/orders/:order_code`: hiển thị mã đơn, trạng thái, sản phẩm, số lượng, tổng tiền, thông tin nhận hàng và thanh toán COD.
  - Lưu mã đơn gần đây vào session cho khách; khách đã đăng nhập chỉ xem được đơn của mình.
  - Trang báo lỗi 404 thân thiện cho mã đơn không tồn tại hoặc không có quyền xem.
  - Sau khi đặt hàng chuyển thẳng tới trang xác nhận, giỏ hàng đã được xoá.
- [x] **Ngày 5 — Quản lý đơn hàng (Admin)**
  - `/admin/orders`: danh sách đơn có thống kê theo trạng thái, tab lọc trạng thái, tìm kiếm theo mã đơn/khách/email/SĐT và phân trang.
  - `/admin/orders/:id`: chi tiết đơn hàng, sản phẩm, tổng tiền, thông tin khách & giao hàng, thanh toán.
  - Cập nhật trạng thái theo quy trình: Chờ xác nhận → Đã xác nhận → Đang giao → Hoàn thành, hoặc Huỷ đơn.
  - Huỷ đơn hoàn lại tồn kho (idempotent, bỏ qua sản phẩm đã xoá).
  - Liên kết điều hướng giữa khu vực sản phẩm và đơn hàng.
- [x] **Ngày 6 — Phân quyền & lịch sử đơn hàng**
  - Thêm cột `role` cho users (`admin` / `customer`, mặc định `customer`, có check constraint).
  - Chỉ admin truy cập `/admin/products`, `/admin/orders`; khách thường bị chuyển về trang chủ kèm thông báo.
  - Header đổi link theo vai trò: admin thấy Quản trị/Đơn hàng, khách thấy “Đơn hàng của tôi”.
  - Khách đăng nhập xem lịch sử tại `/account/orders` và chi tiết `/account/orders/:order_code` (chỉ đơn của mình).
  - Trang 404 thân thiện khi xem đơn của người khác / đơn khách vãng lai / mã không tồn tại.
  - Seed `admin@mystore.vn` có role `admin`; khách đăng ký mới mặc định `customer`.

- [x] **Ngày 7 — Thông tin sản phẩm nâng cao**
  - Thêm cột `sku` (unique), `description`, `warranty_months` (mặc định 12) cho sản phẩm.
  - SKU được chuẩn hoá uppercase, validate định dạng/độ dài và chống trùng.
  - Form admin thêm/sửa có SKU, bảo hành, mô tả; trang admin hiển thị SKU/mô tả.
  - Trang chi tiết sản phẩm hiển thị SKU, bảo hành và mô tả; tìm kiếm catalog hỗ trợ cả SKU.
  - Seeds cập nhật SKU/mô tả/bảo hành thực tế cho 12 sản phẩm.

- [x] **Giao diện — Astryx React islands + Light/Dark mode**
  - Tích hợp React 19 + `@astryxdesign/core` + `@stylexjs/stylex` bằng esbuild, npm install trong `mix assets.setup`, Docker có Node.js/npm.
  - React island `theme-toggle` (Astryx `Button`) chuyển light/dark, lưu localStorage, fallback theo `prefers-color-scheme`, bootstrap trước khi render để tránh flash.
  - React island `product-gallery` (Astryx `Card`, `Badge`, `Button`) thay gallery ảnh sản phẩm, có fallback server-rendered.
  - Dark mode override cho các utility Tailwind trong core components và toàn bộ surface dùng token Astryx.
- [x] **Giao diện — Astryx Neutral Theme (Meta)**
  - Nghiên cứu Astryx (React 19 + StyleX, Beta, MIT) và tích hợp `@astryxdesign/theme-neutral` CSS tokens + font Figtree vào Phoenix HEEx.
  - Chuyển toàn bộ màu sắc, typography, radius, shadow, button/card/form/table/badge sang token Astryx neutral.
  - Tài liệu: `docs/ASTRYX_THEME.md`.
- [x] **Ngày 8 — Upload ảnh sản phẩm & gallery**
  - Bảng `product_images` (ảnh chính `position = 0`, gallery `position >= 1`).
  - Module `MyStore.Storage`: validate JPG/PNG/WEBP, tối đa 5MB, lưu file vào `priv/static/uploads/products` (cấu hình qua `UPLOAD_DIR`), xoá file an toàn.
  - Admin có thể upload/thay thế/xoá ảnh chính, upload nhiều ảnh gallery, xoá từng ảnh gallery.
  - Storefront hiển thị ảnh thật trên product card, trang chi tiết + gallery thumbnail đổi ảnh chính; fallback placeholder khi chưa có ảnh.
  - Xoá sản phẩm sẽ xoá luôn file ảnh đã lưu.

- [x] **Ngày 9 — Quản lý kho**
  - Bảng `stock_movements` (sản phẩm, đơn hàng, thay đổi số lượng, lý do, ghi chú) ghi nhận nhập/xuất/kiểm kê, bán hàng và hoàn kho khi huỷ đơn.
  - `/admin/inventory`: thống kê tổng sản phẩm/tồn kho/sắp hết hàng/hết hàng, tìm kiếm theo tên/SKU, lọc mức tồn kho, lịch sử biến động gần đây.
  - `/admin/inventory/:product_id`: điều chỉnh nhập kho, xuất kho (không vượt tồn hiện tại) hoặc kiểm kê; React island Astryx cho form điều chỉnh kèm fallback HEEx.
  - Cảnh báo “Sắp hết hàng”/“Hết hàng” trên danh sách sản phẩm admin và trang kho; chặn đặt hàng vượt tồn kho.
- [x] **Ngày 10 — Sổ địa chỉ & phương thức giao hàng**
  - Bảng `addresses` theo user (người nhận, SĐT, địa chỉ, mặc định); ràng buộc mỗi user có tối đa một địa chỉ mặc định.
  - `/account/addresses`: thêm/sửa/xoá địa chỉ, đặt mặc định; địa chỉ đầu tiên tự động mặc định, xoá địa chỉ mặc định sẽ chuyển mặc định sang địa chỉ kế tiếp.
  - Checkout hỗ trợ chọn địa chỉ đã lưu (prefill mặc định) hoặc nhập địa chỉ mới/khách vãng lai; chặn dùng địa chỉ của người khác.
  - Phương thức giao hàng cấu hình phí cố định trong `config/config.exs` (`standard` 30.000₫, `express` 60.000₫), cập nhật tổng tiền phía client và server.
  - Đơn hàng lưu snapshot `shipping_method`, `shipping_fee` và thông tin người nhận/địa chỉ; hiển thị ở xác nhận đơn, lịch sử đơn khách và chi tiết đơn admin.

- [x] **Ngày 11 — Đánh giá & xếp hạng sản phẩm**
  - Bảng `reviews` (sản phẩm, user, điểm 1–5, bình luận, trạng thái `visible`/`hidden`), ràng buộc mỗi user chỉ đánh giá một lần/sản phẩm và check constraint điểm/trạng thái.
  - Khách đã đăng nhập gửi đánh giá tại trang chi tiết sản phẩm, sửa/xoá đánh giá của mình; khách vãng lai được nhắc đăng nhập.
  - Điểm trung bình (làm tròn 1 chữ số) và số lượt đánh giá hiển thị trên thẻ sản phẩm, catalog và trang chi tiết; chỉ tính đánh giá đang hiển thị.
  - Admin `/admin/reviews`: thống kê, tìm kiếm theo sản phẩm/khách/nội dung, lọc trạng thái, ẩn/hiện đánh giá; đánh giá bị ẩn không còn hiển thị hoặc tính điểm ngoài storefront.

- [x] **Ngày 12 — Mã giảm giá & khuyến mãi**
  - Bảng `coupons` (code unique, loại `fixed`/`percent`, giá trị, đơn tối thiểu, max uses, used count, ngày hết hạn, active) kèm check constraints.
  - Admin CRUD tại `/admin/coupons`: thêm/sửa/xoá, bật/tắt, giới hạn lượt dùng và hạn sử dụng; trạng thái hoạt động/hết hạn/hết lượt/ngừng hoạt động.
  - Áp dụng/bỏ mã tại giỏ hàng và thanh toán (lưu session), kiểm tra mã không tồn tại, ngừng hoạt động, hết hạn, hết lượt, chưa đủ đơn tối thiểu với thông báo tiếng Việt rõ ràng.
  - Hỗ trợ giảm cố định hoặc phần trăm (tối đa bằng tạm tính); đơn hàng lưu `coupon_code`, `discount_amount` và hiển thị giảm giá ở xác nhận, lịch sử đơn khách và chi tiết admin.
  - Tăng `used_count` trong cùng transaction khi đặt hàng thành công (khoá dòng coupon, rollback nếu đơn thất bại); huỷ đơn không hoàn lượt dùng.

## Kế hoạch tiếp theo

- [ ] **Ngày 13 — Wishlist & so sánh sản phẩm** (#30).
- [ ] **Ngày 14 — Dashboard quản trị & báo cáo** (#31): doanh thu, đơn hàng gần đây, cảnh báo tồn kho thấp.
- [ ] **Ngày 15 — Tìm kiếm nâng cao & gợi ý sản phẩm** (#32): lọc theo thông số, gợi ý sản phẩm liên quan.
- [ ] **Ngày 16 — Thanh toán online** (#33): tích hợp VNPAY/MoMo sandbox.
- [ ] **Ngày 17 — Email thông báo** (#34): gửi email đơn hàng với Swoosh.
- [ ] **Ngày 18 — Mở rộng JSON API & tài liệu API** (#35).
- [ ] **Ngày 19 — Bảo mật, hiệu năng & hoàn thiện admin** (#36).
- [ ] **Ngày 20 — CI/CD, triển khai production & monitoring** (#37).
