# Astryx Theme Integration — MyStore

Tài liệu nghiên cứu và ghi chú tích hợp **Astryx** (Meta Open Source design system) vào giao diện MyStore (Phoenix/Elixir).

## 1. Astryx là gì?

- Website: <https://astryx.atmeta.com/>
- GitHub: <https://github.com/meta/astryx>
- Giấy phép: MIT (Meta Platforms, Inc.)
- Trạng thái tại thời điểm nghiên cứu (12/2026): **Beta**, phiên bản npm `0.7.36`.
- Định vị: design system mã nguồn mở của Meta, phát triển nội bộ ~8 năm, dùng trong 13.000+ ứng dụng.
- Công nghệ gốc: **React 19+** và **StyleX**, phân phối kèm CSS dựng sẵn (`reset.css`, `astryx.css`, `theme.css`, `fonts.css`) và CLI `@astryxdesign/cli`.
- Thành phần: 150–200+ component accessible (Button, Input, Table, AppShell, Modal...), templates, CLI, tài liệu cho AI agent.
- Theme chính thức: `neutral`, `butter`, `chocolate`, `gothic`, `matcha`, `stone`, `y2k`.

## 2. Cơ chế theme của Astryx

- Theme là tập **CSS custom properties** (`--color-*`, `--font-*`, `--text-*`, `--radius-*`, `--shadow-*`, `--spacing-*`), không phải đổi source component.
- Hỗ trợ light/dark bằng `light-dark(...)` và thuộc tính `data-theme="light" | "dark"`; có thể theo OS (`color-scheme`).
- Token được scope theo `[data-astryx-theme="<slug>"]` (dùng `@scope` và cascade layers `reset`, `astryx-base`, `astryx-theme`).
- Có thể dùng theme CSS độc lập với React: chỉ cần import `theme.css` + fonts và đặt `data-astryx-theme` trên `<html>`, sau đó dùng `var(--color-...)`, `var(--radius-...)` trong CSS thường.

## 3. Tích hợp cho MyStore (Phoenix + React islands)

MyStore là ứng dụng **Phoenix server-rendered HEEx + Tailwind/custom CSS**. Để dùng React components Astryx thật sự mà vẫn giữ kiến trúc Phoenix, đã tích hợp theo mô hình **React islands**:

- Thêm `assets/package.json` + lock: `react@19`, `react-dom@19`, `@astryxdesign/core@0.7.36`, `@astryxdesign/theme-neutral@0.7.36`, `@stylexjs/stylex`.
- `mix assets.setup` chạy thêm `npm install` trong `assets/`; Dockerfile cài `nodejs`/`npm`.
- `esbuild` bật `--jsx=automatic`, bundle `assets/js/astryx_islands.jsx` cùng `app.js`.
- Vendor **Astryx core CSS** (`reset.css`, `astryx.css`) và **theme-neutral** CSS trong `assets/vendor/astryx/`.
  - `astryx.css` được unwrap khỏi `@layer astryx-base` (giữ nguyên nội dung, thêm ghi chú) để tương thích cascade với Tailwind v3 preflight; `reset.css` vẫn ở `@layer reset`.
- **React islands đã triển khai thật**:
  1. `theme-toggle` (trong header): dùng Astryx `Button` để chuyển **light/dark mode**, lưu `localStorage("my_store_theme")`, fallback theo `prefers-color-scheme`, đồng bộ `html[data-theme]` + phát event cho mọi island.
  2. `product-gallery` (trang chi tiết sản phẩm): dùng Astryx `Card`, `Badge`, `Button` cho ảnh chính, badge giảm giá/hàng mới và thumbnail gallery; dữ liệu truyền qua `data-props` JSON, vẫn giữ fallback server-rendered khi chưa có JS.
- **Dark/Light mode**: inline bootstrap script trong `<head>` đặt `data-theme` trước khi CSS render để tránh flash; CSS dark-mode overrides cho các utility Tailwind dùng trong core components; toàn bộ token Astryx (`light-dark(...)`) tự đổi theo `color-scheme`.

Bên cạnh đó, **Astryx Neutral Theme chính thức** đã được tích hợp ở tầng token/CSS/font cho toàn bộ giao diện:

- Vendor `@astryxdesign/theme-neutral@0.7.36/dist/theme.css` tại `assets/vendor/astryx/theme-neutral/theme.css` (kèm `LICENSE.txt` MIT).
- Import theme + font vào `assets/css/app.css`:
  - `@import "../vendor/astryx/theme-neutral/theme.css";`
  - `@import "./astryx_fonts.css";`
- Font **Figtree** (woff2, latin + latin-ext, weight 400–700) được vendor tại `priv/static/fonts/astryx/` kèm license.
- `<html>` trong root layout đặt:
  ```html
  <html lang="vi" data-astryx-theme="neutral" data-theme="light">
  ```
- Chuyển palette/typography/radius/shadow/spacing của giao diện sang token Astryx:
  - Surface/background: `--color-background-body`, `--color-background-surface`, `--color-background-muted`
  - Text/border: `--color-text-primary`, `--color-text-secondary`, `--color-border`, `--color-border-emphasized`
  - Accent/buttons: `--color-accent`, `--color-on-accent`, `--color-accent-muted`
  - Status: các cặp `--color-background-*`, `--color-text-*`, `--color-border-*` cho green/red/yellow/blue
  - Typography: `--font-family-body`, `--font-family-heading`, `--text-body-size`
  - Radius/shadow: `--radius-element`, `--radius-container`, `--radius-page`, `--radius-full`, `--shadow-low/med/high`
- Các bề mặt chính đã áp dụng: header, hero, product cards, catalog, chi tiết sản phẩm, giỏ hàng, checkout, xác nhận đơn, tài khoản khách, toàn bộ trang admin, bảng biểu, form, badge, pagination, footer.

## 4. Giới hạn hiện tại & hướng phát triển

- Các React island hiện tại: `theme-toggle`, `product-gallery`. Phần còn lại của UI vẫn là HEEx/CSS dùng chung token Astryx (chưa chuyển toàn bộ trang sang React).
- Muốn thêm Astryx component mới: tạo component trong `assets/js/astryx_islands.jsx`, import subpath cụ thể (vd. `@astryxdesign/core/Table`), đăng ký vào object `islands`, rồi đặt `<div data-astryx-island="ten-island" data-props={...}>` trong HEEx.
- Có thể mở rộng dần: filter/sort catalog, bảng admin, giỏ hàng/checkout thành React islands nếu muốn.
- Muốn đổi sang theme khác (butter/matcha/stone...): tải `dist/theme.css` + fonts của package tương ứng, đổi import và `data-astryx-theme="<slug>"`.
- Token màu của theme-neutral là neutral (đen/trắng/xám) theo đúng bản official; có thể tuỳ biến accent bằng cách override token `--color-accent`, `--color-on-accent` nếu muốn giữ màu thương hiệu riêng.
- Bundle React + Astryx ~675KB (minified, trước gzip); có thể tách island theo route sau này nếu cần tối ưu thêm.

## 5. Tài nguyên tham khảo

- Getting started: <https://astryx.atmeta.com/docs/getting-started>
- Theming: <https://astryx.atmeta.com/docs/theme>
- Themes: <https://astryx.atmeta.com/themes>
- Repository & license: <https://github.com/meta/astryx>
