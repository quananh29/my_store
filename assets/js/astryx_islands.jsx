import { useEffect, useState } from "react";
import { createRoot } from "react-dom/client";
import { Theme } from "@astryxdesign/core/theme";
import { neutralTheme } from "@astryxdesign/theme-neutral/built";
import { Button } from "@astryxdesign/core/Button";
import { Card } from "@astryxdesign/core/Card";
import { Badge } from "@astryxdesign/core/Badge";
import { TextInput } from "@astryxdesign/core/TextInput";
import { TextArea } from "@astryxdesign/core/TextArea";

const THEME_STORAGE_KEY = "my_store_theme";
const THEME_CHANGE_EVENT = "astryx-theme-change";

function currentDocumentMode() {
  if (typeof document === "undefined") return "light";
  return document.documentElement.dataset.theme === "dark" ? "dark" : "light";
}

function applyDocumentMode(mode) {
  document.documentElement.setAttribute("data-theme", mode);
  document.documentElement.setAttribute("data-astryx-theme", "neutral");
  window.dispatchEvent(new CustomEvent(THEME_CHANGE_EVENT, { detail: { mode } }));
}

function useAstryxMode() {
  const [mode, setMode] = useState(currentDocumentMode);

  useEffect(() => {
    const onChange = (event) => {
      const next = event.detail && event.detail.mode === "dark" ? "dark" : "light";
      setMode(next);
    };

    window.addEventListener(THEME_CHANGE_EVENT, onChange);
    return () => window.removeEventListener(THEME_CHANGE_EVENT, onChange);
  }, []);

  const toggleMode = () => {
    const next = currentDocumentMode() === "dark" ? "light" : "dark";

    try {
      window.localStorage.setItem(THEME_STORAGE_KEY, next);
    } catch (_error) {
      // localStorage can be unavailable in private mode; the toggle still works.
    }

    setMode(next);
    applyDocumentMode(next);
  };

  return [mode, toggleMode];
}

function ThemeToggle() {
  const [mode, toggleMode] = useAstryxMode();
  const isDark = mode === "dark";
  const label = isDark ? "Chuyển sang chế độ sáng" : "Chuyển sang chế độ tối";

  return (
    <Theme theme={neutralTheme} mode={mode}>
      <Button
        label={label}
        variant="secondary"
        size="sm"
        isIconOnly
        tooltip={label}
        icon={
          <span aria-hidden="true" className="theme-toggle-icon">
            {isDark ? "☀️" : "🌙"}
          </span>
        }
        onClick={toggleMode}
      />
    </Theme>
  );
}


function ProductGallery({ productName, images = [], badges = [] }) {
  const [mode] = useAstryxMode();
  const [activeIndex, setActiveIndex] = useState(0);
  const activeImage = images[activeIndex] || images[0];

  if (!activeImage) return null;

  return (
    <Theme theme={neutralTheme} mode={mode}>
      <div className="astryx-gallery-island">
        <Card padding={3} elevation="low" className="astryx-gallery-card">
          <div className="astryx-gallery-main">
            <img
              className="astryx-gallery-main-image"
              src={activeImage.src}
              alt={activeImage.alt || productName}
            />
          </div>
          {badges.length > 0 ? (
            <div className="astryx-gallery-badges">
              {badges.map((badge, index) => (
                <Badge
                  key={`${badge.label}-${index}`}
                  variant={badge.variant || "neutral"}
                  label={badge.label}
                />
              ))}
            </div>
          ) : null}
        </Card>

        {images.length > 1 ? (
          <div className="astryx-gallery-thumbs" role="group" aria-label="Ảnh sản phẩm">
            {images.map((image, index) => (
              <Button
                key={`${image.src}-${index}`}
                label={`Xem ảnh ${index + 1} của ${productName}`}
                variant={index === activeIndex ? "primary" : "secondary"}
                size="sm"
                className={
                  index === activeIndex
                    ? "astryx-gallery-thumb is-active"
                    : "astryx-gallery-thumb"
                }
                onClick={() => setActiveIndex(index)}
              >
                <img
                  className="astryx-gallery-thumb-image"
                  src={image.src}
                  alt={image.alt || productName}
                  loading="lazy"
                />
              </Button>
            ))}
          </div>
        ) : null}
      </div>
    </Theme>
  );
}


function StockAdjustmentForm({ action, csrfToken, initial = {}, errors = {} }) {
  const [mode] = useAstryxMode();
  const [reason, setReason] = useState(initial.reason || "import");
  const [quantity, setQuantity] = useState(initial.quantity || "");
  const [note, setNote] = useState(initial.note || "");

  return (
    <Theme theme={neutralTheme} mode={mode}>
      <form action={action} method="post" className="astryx-stock-form">
        <input type="hidden" name="_csrf_token" value={csrfToken || ""} />

        <div className="astryx-stock-grid">
          <div className="astryx-stock-field">
            <label htmlFor="adjustment-reason" className="filter-label">
              Loại điều chỉnh
            </label>
            <select
              id="adjustment-reason"
              name="adjustment[reason]"
              value={reason}
              onChange={(event) => setReason(event.target.value)}
              className="filter-select astryx-select"
            >
              <option value="import">Nhập kho</option>
              <option value="export">Xuất kho</option>
              <option value="correction">Điều chỉnh kiểm kê</option>
            </select>
            {errors.reason ? (
              <p className="astryx-stock-error">{errors.reason.join(" ")}</p>
            ) : null}
          </div>

          <div className="astryx-stock-field">
            <TextInput
              label="Số lượng"
              htmlName="adjustment[quantity]"
              type="text"
              value={quantity}
              onChange={setQuantity}
              isRequired
              placeholder="Ví dụ: 10"
              width="100%"
            />
            {errors.quantity ? (
              <p className="astryx-stock-error">{errors.quantity.join(" ")}</p>
            ) : null}
          </div>

          <div className="astryx-stock-field astryx-stock-note-field">
            <TextArea
              label="Ghi chú"
              htmlName="adjustment[note]"
              rows={3}
              value={note}
              onChange={setNote}
              placeholder="Ví dụ: Nhập lô hàng mới, kiểm kê cuối tháng..."
              width="100%"
            />
            {errors.note ? (
              <p className="astryx-stock-error">{errors.note.join(" ")}</p>
            ) : null}
          </div>
        </div>

        <div className="inventory-form-hint">
          <p>
            <strong>Nhập kho:</strong> cộng thêm số lượng vào tồn kho.
          </p>
          <p>
            <strong>Xuất kho:</strong> trừ số lượng khỏi tồn kho (không vượt quá tồn hiện tại).
          </p>
          <p>
            <strong>Điều chỉnh kiểm kê:</strong> đặt tồn kho bằng đúng số lượng thực tế sau kiểm
            kê.
          </p>
        </div>

        <div className="inventory-form-actions">
          <a href="/admin/inventory" className="btn-secondary">
            Huỷ
          </a>
          <Button type="submit" label="Áp dụng điều chỉnh" variant="primary" />
        </div>
      </form>
    </Theme>
  );
}

const islands = {
  "theme-toggle": ThemeToggle,
  "product-gallery": ProductGallery,
  "stock-adjustment-form": StockAdjustmentForm,
};

function readProps(element) {
  if (!element.dataset.props) return {};

  try {
    return JSON.parse(element.dataset.props);
  } catch (_error) {
    return {};
  }
}

export function mountAstryxIslands(root = document) {
  root.querySelectorAll("[data-astryx-island]").forEach((element) => {
    if (element.dataset.astryxMounted === "true") return;

    const Component = islands[element.dataset.astryxIsland];
    if (!Component) return;

    const props = readProps(element);
    element.dataset.astryxMounted = "true";
    element.replaceChildren();
    createRoot(element).render(<Component {...props} />);
  });
}

if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", () => mountAstryxIslands());
} else {
  mountAstryxIslands();
}
