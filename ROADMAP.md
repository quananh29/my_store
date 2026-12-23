# MyStore Roadmap

Mục tiêu: xây dựng một cửa hàng điện tử trực tuyến đầy đủ tính năng trên Elixir/Phoenix.

## Đã hoàn thành

- [x] **Ngày 1 — Storefront công khai & catalog**
  - Trang chủ công khai với hero tìm kiếm, danh mục, sản phẩm mới, sản phẩm giảm giá, thương hiệu.
  - `/catalog`: danh sách sản phẩm công khai, tìm kiếm theo tên, lọc theo danh mục/thương hiệu/khoảng giá, sắp xếp và phân trang.
  - `/products/:id`: trang chi tiết sản phẩm công khai với thông số, giá/giảm giá, tình trạng kho, sản phẩm cùng danh mục.
  - Tách khu vực quản trị sản phẩm sang `/admin/products` (yêu cầu đăng nhập); giữ nguyên JSON API + JWT.

## Kế hoạch tiếp theo

- [ ] **Giỏ hàng**: thêm/xem/cập nhật số lượng/xoá sản phẩm, lưu giỏ trong session.
- [ ] **Đặt hàng & thanh toán**: form thông tin khách hàng, tạo đơn hàng, trừ tồn kho, trang xác nhận đơn.
- [ ] **Quản lý đơn hàng**: danh sách/chi tiết/cập nhật trạng thái đơn cho quản trị viên.
- [ ] **Tài khoản khách hàng**: lịch sử đơn hàng, phân quyền admin/customer.
- [ ] **Hình ảnh & mô tả sản phẩm**: upload ảnh, mô tả chi tiết, SKU, thương hiệu/danh mục động.
- [ ] **Đánh giá sản phẩm**: khách đánh giá, xếp hạng sao.
- [ ] **Mã giảm giá / khuyến mãi**: voucher, flash sale.
- [ ] **Dashboard quản trị**: doanh thu, đơn hàng gần đây, cảnh báo tồn kho thấp.
- [ ] **Tìm kiếm nâng cao & gợi ý**: lọc theo thông số, sản phẩm liên quan thông minh.
