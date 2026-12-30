import { useEffect, useState } from "react";
import { createRoot } from "react-dom/client";
import { Theme } from "@astryxdesign/core/theme";
import { neutralTheme } from "@astryxdesign/theme-neutral/built";
import { Button } from "@astryxdesign/core/Button";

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

const islands = {
  "theme-toggle": ThemeToggle,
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
