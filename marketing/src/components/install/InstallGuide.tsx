import { useEffect, useLayoutEffect, useRef, useState, type CSSProperties, type PointerEvent } from "react";
import { useI18n } from "../../i18n";
import { applicationsFolderName, fillSystemFolders } from "../../lib/systemFolders";
import "./install.css";

const APP_ICON = `${import.meta.env.BASE_URL}app-icon-512.png`;
const RETURN_DELAY_MS = 320;

/** 「应用程序」文件夹：蓝色文件夹 + A 字样。 */
function FolderIcon() {
  return (
    <svg viewBox="0 0 96 80" aria-hidden="true">
      <defs>
        <linearGradient id="dmg-folder-front" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#8fd4ff" />
          <stop offset="1" stopColor="#3a9df0" />
        </linearGradient>
      </defs>
      <path d="M6 13a6 6 0 0 1 6-6h21l8 8h43a6 6 0 0 1 6 6v9H6Z" fill="#5fb4f4" />
      <rect x="6" y="20" width="84" height="54" rx="7" fill="url(#dmg-folder-front)" />
      <path d="M6 27a7 7 0 0 1 7-7h70a7 7 0 0 1 7 7v3H6Z" fill="#fff" fillOpacity="0.22" />
      <text x="48" y="60" textAnchor="middle" className="dmg__folder-mark">
        A
      </text>
    </svg>
  );
}

/** macOS 风格的箭头指针。 */
function PointerIcon() {
  return (
    <svg viewBox="0 0 20 24" aria-hidden="true">
      <path
        d="M2.2 1.8v17.1l4.6-4.2 3 6.7 2.9-1.3-3-6.6h6.3Z"
        fill="#111"
        stroke="#fff"
        strokeWidth="1.5"
        strokeLinejoin="round"
      />
    </svg>
  );
}

/** 安装引导页：DMG 窗口示意 + 循环拖拽演示；也可以自己把图标拖进「应用程序」。 */
export function InstallGuide() {
  const { dict } = useI18n();
  const d = dict.install;
  // 文件夹名取系统里的真实名字（中文 Mac「应用程序」/ 英文 Mac Applications），不跟站点语言走。
  const folderName = applicationsFolderName();
  const bodyRef = useRef<HTMLDivElement>(null);
  const appRef = useRef<HTMLDivElement>(null);
  const folderRef = useRef<HTMLDivElement>(null);
  const origin = useRef<{ x: number; y: number } | null>(null);
  const timer = useRef<number | null>(null);
  const [dragging, setDragging] = useState(false);
  const [returning, setReturning] = useState(false);
  const [offset, setOffset] = useState({ x: 0, y: 0 });
  const [over, setOver] = useState(false);
  const [dropped, setDropped] = useState(false);
  const [distance, setDistance] = useState(0);

  // 循环演示的行程 = 左槽图标中心到右槽文件夹中心的水平距离（offsetLeft 不受拖拽 transform 影响）。
  useLayoutEffect(() => {
    const body = bodyRef.current;
    const app = appRef.current;
    const folder = folderRef.current;
    if (!body || !app || !folder) return;
    const update = () =>
      setDistance(folder.offsetLeft + folder.offsetWidth / 2 - (app.offsetLeft + app.offsetWidth / 2));
    update();
    const observer = new ResizeObserver(update);
    observer.observe(body);
    return () => observer.disconnect();
  }, []);

  useEffect(
    () => () => {
      if (timer.current !== null) window.clearTimeout(timer.current);
    },
    [],
  );

  const overFolder = (x: number, y: number) => {
    const folder = folderRef.current;
    if (!folder) return false;
    const rect = folder.getBoundingClientRect();
    return x >= rect.left && x <= rect.right && y >= rect.top && y <= rect.bottom;
  };

  const onPointerDown = (event: PointerEvent<HTMLDivElement>) => {
    if (dropped || origin.current) return;
    if (timer.current !== null) window.clearTimeout(timer.current);
    event.currentTarget.setPointerCapture(event.pointerId);
    origin.current = { x: event.clientX, y: event.clientY };
    setReturning(false);
    setDragging(true);
    setOffset({ x: 0, y: 0 });
  };

  const onPointerMove = (event: PointerEvent<HTMLDivElement>) => {
    if (!origin.current) return;
    setOffset({ x: event.clientX - origin.current.x, y: event.clientY - origin.current.y });
    const app = appRef.current;
    if (!app) return;
    const rect = app.getBoundingClientRect();
    setOver(overFolder(rect.left + rect.width / 2, rect.top + rect.height / 2));
  };

  const onPointerEnd = (event: PointerEvent<HTMLDivElement>) => {
    const start = origin.current;
    if (!start) return;
    origin.current = null;
    if (event.currentTarget.hasPointerCapture(event.pointerId)) {
      event.currentTarget.releasePointerCapture(event.pointerId);
    }
    const app = appRef.current;
    const rect = app?.getBoundingClientRect();
    const hit =
      event.type === "pointerup" && !!rect && overFolder(rect.left + rect.width / 2, rect.top + rect.height / 2);
    setOver(false);
    if (hit) {
      // 落在文件夹上：图标停在文件夹处缩小淡出。
      setOffset({ x: event.clientX - start.x, y: event.clientY - start.y });
      setDropped(true);
      setDragging(false);
      return;
    }
    // 没放到文件夹上：图标回到原位，随后恢复循环演示。
    setOffset({ x: 0, y: 0 });
    setReturning(true);
    timer.current = window.setTimeout(() => {
      setReturning(false);
      setDragging(false);
    }, RETURN_DELAY_MS);
  };

  const appStyle: CSSProperties | undefined = dragging
    ? { transform: `translate(${offset.x}px, ${offset.y}px)` }
    : dropped
      ? { transform: `translate(${offset.x}px, ${offset.y}px) scale(0.45)` }
      : undefined;

  return (
    <main className="install">
      <div className="wrap">
        <header className="install__head">
          <h1>{d.title}</h1>
          <p>{fillSystemFolders(d.lead)}</p>
        </header>

        <div
          className="dmg"
          data-dragging={dragging || undefined}
          data-returning={returning || undefined}
          data-over={over || undefined}
          data-dropped={dropped || undefined}
          style={{ "--drag": `${distance}px` } as CSSProperties}
        >
          <div className="dmg__bar">
            <span className="dmg__lights">
              <i />
              <i />
              <i />
            </span>
            <span className="dmg__title">Ridge</span>
          </div>
          <div className="dmg__body" ref={bodyRef}>
            <div className="dmg__slot">
              <div
                className="dmg__app"
                ref={appRef}
                style={appStyle}
                role="button"
                tabIndex={dropped ? -1 : 0}
                aria-label={fillSystemFolders(d.dragHint)}
                aria-disabled={dropped || undefined}
                onPointerDown={onPointerDown}
                onPointerMove={onPointerMove}
                onPointerUp={onPointerEnd}
                onPointerCancel={onPointerEnd}
                onKeyDown={(event) => {
                  if (dropped || (event.key !== "Enter" && event.key !== " ")) return;
                  event.preventDefault();
                  setOffset({ x: distance, y: 0 });
                  setDropped(true);
                }}
              >
                <span className="dmg__icon">
                  <img src={APP_ICON} alt="" width={112} height={112} draggable={false} />
                  <i className="dmg__pointer">
                    <PointerIcon />
                  </i>
                </span>
                <span className="dmg__label">Ridge</span>
              </div>
            </div>
            <svg className="dmg__arrow" viewBox="0 0 48 24" aria-hidden="true">
              <path d="M2 12h40M32 3l10 9-10 9" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round" />
            </svg>
            <div className="dmg__slot" ref={folderRef}>
              <div className="dmg__folder">
                <FolderIcon />
                <i className="dmg__check">
                  <svg viewBox="0 0 16 16" aria-hidden="true">
                    <circle cx="8" cy="8" r="8" fill="#30d158" />
                    <path d="m4.6 8.3 2.3 2.3 4.5-4.8" fill="none" stroke="#fff" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
                  </svg>
                </i>
              </div>
              <span className="dmg__label">{folderName}</span>
            </div>
          </div>
        </div>
        <p className="install__status" role="status">
          {dropped ? fillSystemFolders(d.dropped) : fillSystemFolders(d.dragHint)}
        </p>

        <ol className="install__steps">
          {d.steps.map((step) => (
            <li key={step.title}>
              <h2>{fillSystemFolders(step.title)}</h2>
              <p>{fillSystemFolders(step.body)}</p>
            </li>
          ))}
        </ol>

        <a className="install__back" href="#top">
          {d.back}
        </a>
      </div>
    </main>
  );
}
