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

## Kế hoạch tiếp theo

- [ ] **Vận chuyển**: sổ địa chỉ khách hàng, phương thức giao hàng, phí ship.
- [ ] **Đánh giá sản phẩm**: khách đánh giá, xếp hạng sao.
- [ ] **Mã giảm giá / khuyến mãi**: voucher, flash sale.
- [ ] **Dashboard quản trị**: doanh thu, đơn hàng gần đây, cảnh báo tồn kho thấp.
- [ ] **Tìm kiếm nâng cao & gợi ý**: lọc theo thông số, sản phẩm liên quan thông minh.
