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

## Kế hoạch tiếp theo

- [ ] **Tài khoản khách hàng**: phân quyền admin/customer, lịch sử đơn hàng của tôi.
- [ ] **Quản lý đơn hàng**: danh sách/chi tiết/cập nhật trạng thái đơn cho quản trị viên.
- [ ] **Tài khoản khách hàng**: lịch sử đơn hàng, phân quyền admin/customer.
- [ ] **Hình ảnh & mô tả sản phẩm**: upload ảnh, mô tả chi tiết, SKU, thương hiệu/danh mục động.
- [ ] **Đánh giá sản phẩm**: khách đánh giá, xếp hạng sao.
- [ ] **Mã giảm giá / khuyến mãi**: voucher, flash sale.
- [ ] **Dashboard quản trị**: doanh thu, đơn hàng gần đây, cảnh báo tồn kho thấp.
- [ ] **Tìm kiếm nâng cao & gợi ý**: lọc theo thông số, sản phẩm liên quan thông minh.
