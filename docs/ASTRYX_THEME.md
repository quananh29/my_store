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

## 3. Quyết định tích hợp cho MyStore (Phoenix)

MyStore là ứng dụng **Phoenix server-rendered HEEx + Tailwind/custom CSS**, không dùng React runtime. Việc thay toàn bộ UI bằng React components của Astryx sẽ cần thêm React islands/rewrite view — chưa cần thiết ở giai đoạn này.

Thay vào đó, đã tích hợp **Astryx Neutral Theme chính thức** ở tầng token/CSS/font và chuyển toàn bộ giao diện sang ngôn ngữ thiết kế Astryx:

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

- MyStore **chưa nhúng React 19 / StyleX runtime** nên chưa dùng trực tiếp các component JS của Astryx (`<Button>`, `<Table>`, `<AppShell>`...). Các component HEEx hiện tại được style bằng chính token/theme Astryx.
- Nếu muốn dùng React components Astryx thật sự:
  1. Thêm React 19 + `@astryxdesign/core` + theme package vào `assets/`.
  2. Tạo các React island (mount từ `assets/js/app.js`) hoặc chuyển trang sang client-side/React.
  3. Bọc `<Theme theme={neutralTheme}>` và dùng component Astryx.
- Muốn đổi sang theme khác (butter/matcha/stone...): tải `dist/theme.css` + fonts của package tương ứng, đổi import và `data-astryx-theme="<slug>"`.
- Token màu của theme-neutral là neutral (đen/trắng/xám) theo đúng bản official; có thể tuỳ biến accent bằng cách override token `--color-accent`, `--color-on-accent` nếu muốn giữ màu thương hiệu riêng.

## 5. Tài nguyên tham khảo

- Getting started: <https://astryx.atmeta.com/docs/getting-started>
- Theming: <https://astryx.atmeta.com/docs/theme>
- Themes: <https://astryx.atmeta.com/themes>
- Repository & license: <https://github.com/meta/astryx>
