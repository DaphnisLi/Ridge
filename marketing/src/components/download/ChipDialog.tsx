import { useEffect, useRef } from "react";
import { createPortal } from "react-dom";
import type { Chip } from "../../config/downloads";
import { useI18n } from "../../i18n";
import { IconApple, IconDownload } from "../island/icons";
import { ChipArt } from "./ChipArt";

type Props = {
  open: boolean;
  onClose: () => void;
  onPick: (chip: Chip) => void;
};

const FOCUSABLE = 'button:not([disabled]), [href], [tabindex]:not([tabindex="-1"])';

/** 芯片选择弹窗：判断不出芯片时让用户自己选，选中即下载。Esc / 点遮罩关闭，Tab 在弹窗内循环。 */
export function ChipDialog({ open, onClose, onPick }: Props) {
  const { dict } = useI18n();
  const d = dict.dialog;
  const panelRef = useRef<HTMLDivElement>(null);
  const firstCardRef = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!open) return;
    const opener = document.activeElement instanceof HTMLElement ? document.activeElement : null;
    firstCardRef.current?.focus();
    const overflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        event.preventDefault();
        onClose();
        return;
      }
      if (event.key !== "Tab") return;
      const panel = panelRef.current;
      if (!panel) return;
      const items = panel.querySelectorAll<HTMLElement>(FOCUSABLE);
      if (!items.length) return;
      const first = items[0];
      const last = items[items.length - 1];
      const active = document.activeElement;
      if (event.shiftKey && (active === first || !panel.contains(active))) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && (active === last || !panel.contains(active))) {
        event.preventDefault();
        first.focus();
      }
    };
    document.addEventListener("keydown", onKeyDown);
    return () => {
      document.removeEventListener("keydown", onKeyDown);
      document.body.style.overflow = overflow;
      opener?.focus();
    };
  }, [open, onClose]);

  if (!open) return null;

  return createPortal(
    <div
      className="dlg"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget) onClose();
      }}
    >
      <div className="dlg__panel" role="dialog" aria-modal="true" aria-labelledby="chip-dialog-title" ref={panelRef}>
        <button type="button" className="dlg__close" onClick={onClose} aria-label={d.close}>
          <svg viewBox="0 0 16 16" width="12" height="12" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" aria-hidden="true">
            <path d="m3.5 3.5 9 9m0-9-9 9" />
          </svg>
        </button>
        <h2 className="dlg__title" id="chip-dialog-title">
          {d.title}
        </h2>
        <p className="dlg__lead">{d.lead}</p>

        <div className="dlg__cards">
          <button type="button" className="chip-card" onClick={() => onPick("apple")} ref={firstCardRef}>
            <ChipArt kind="apple" />
            <span className="chip-card__title">{d.apple.title}</span>
            <span className="chip-card__detail">{d.apple.detail}</span>
            <span className="chip-card__cta">
              <IconDownload size={14} />
              {dict.nav.download}
            </span>
          </button>
          <button type="button" className="chip-card" onClick={() => onPick("intel")}>
            <ChipArt kind="intel" />
            <span className="chip-card__title">{d.intel.title}</span>
            <span className="chip-card__detail">{d.intel.detail}</span>
            <span className="chip-card__cta">
              <IconDownload size={14} />
              {dict.nav.download}
            </span>
          </button>
        </div>

        <div className="dlg__how">
          <div className="dlg__how-text">
            <h3>{d.how.title}</h3>
            <ol className="how-steps">
              <li>
                <span>
                  <IconApple size={13} />
                  {d.how.menu}
                </span>
              </li>
              <li>
                <span>{d.how.about}</span>
              </li>
              <li>
                <span>{d.how.chip}</span>
              </li>
            </ol>
            <p>{d.how.note}</p>
          </div>
          <div className="about" aria-hidden="true">
            <div className="about__bar">
              <span className="about__lights">
                <i />
                <i />
                <i />
              </span>
              <span className="about__title">{d.about.title}</span>
            </div>
            <div className="about__row is-focus">
              <span>{d.about.chip}</span>
              <b>Apple M2 Pro</b>
            </div>
            <div className="about__row">
              <span>{d.about.memory}</span>
              <b>16 GB</b>
            </div>
          </div>
        </div>
      </div>
    </div>,
    document.body,
  );
}
