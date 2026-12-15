import { useEffect, useState } from "react";
import { formatClock, useI18n } from "../../i18n";
import { IconApple, IconBattery, IconChevron, IconControlCenter, IconSearch, IconWifi } from "../island/icons";
import type { IslandMode } from "../island/IslandDemo";

type Props = {
  mode: IslandMode;
  /** 逻辑分辨率（pt）。 */
  width: number;
  height: number;
  scale: number;
};

const FILES = [
  { name: "Proposal.pdf", tone: "pdf" },
  { name: "Budget.xlsx", tone: "sheet" },
  { name: "Photos", tone: "folder" },
  { name: "Notes.txt", tone: "text" },
  { name: "Archive.zip", tone: "zip" },
  { name: "Slides.key", tone: "key" },
  { name: "Design", tone: "folder" },
  { name: "Backup", tone: "disk" },
];

const DOCK = [
  "#58b6ff, #1f6fe5",
  "#5fe0a2, #17a568",
  "#ffc35c, #f08a1c",
  "#ff8fb8, #e0407c",
  "#b79bff, #7a4be0",
  "#a9b4c2, #5f6b7a",
  "#f1f3f6, #b9bfc9",
];

function Menubar() {
  const { dict, lang } = useI18n();
  const [now, setNow] = useState(() => new Date());
  useEffect(() => {
    const timer = window.setInterval(() => setNow(new Date()), 30000);
    return () => window.clearInterval(timer);
  }, []);

  return (
    <div className="menubar">
      <div className="menubar__group">
        <span className="menubar__apple">
          <IconApple size={13} />
        </span>
        <span className="menubar__app">{dict.desktop.finder}</span>
        {dict.desktop.menus.map((item) => (
          <span key={item}>{item}</span>
        ))}
      </div>
      <div className="menubar__group">
        <IconWifi size={15} />
        <IconBattery size={23} />
        <IconControlCenter size={15} />
        <IconSearch size={14} />
        <span className="menubar__clock">{formatClock(lang, now)}</span>
      </div>
    </div>
  );
}

function FinderWindow() {
  const { dict } = useI18n();
  return (
    <div className="finder">
      <div className="finder__titlebar">
        <span className="finder__lights">
          <i />
          <i />
          <i />
        </span>
        <span className="finder__nav">
          <IconChevron size={11} className="is-back" />
          <IconChevron size={11} />
        </span>
        <span className="finder__title">{dict.desktop.sidebar[0]}</span>
        <span className="finder__search">
          <IconSearch size={11} />
        </span>
      </div>
      <div className="finder__body">
        <div className="finder__sidebar">
          {dict.desktop.sidebar.map((item, index) => (
            <div className={`finder__item${index === 0 ? " is-active" : ""}`} key={item}>
              <i className={`finder__glyph finder__glyph--${index}`} />
              {item}
            </div>
          ))}
        </div>
        <div className="finder__main">
          <div className="finder__grid">
            {FILES.map((file, index) => (
              <div className={`finder__tile${index === 0 ? " is-active" : ""}`} key={file.name}>
                <i className={`finder__file finder__file--${file.tone}`} />
                <span>{file.name}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}

function DesktopIcons() {
  const { dict } = useI18n();
  return (
    <div className="desk-icons">
      <div className="desk-icon">
        <i className="desk-icon__art desk-icon__art--folder" />
        <span>{dict.desktop.icons[0]}</span>
      </div>
      <div className="desk-icon">
        <i className="desk-icon__art desk-icon__art--doc" />
        <span>{dict.desktop.icons[1]}</span>
      </div>
    </div>
  );
}

function Dock() {
  return (
    <div className="dock">
      {DOCK.map((tone) => (
        <i className="dock__tile" key={tone} style={{ background: `linear-gradient(180deg, ${tone})` }} />
      ))}
    </div>
  );
}

/** 模拟的 macOS 桌面：壁纸、菜单栏、窗口、桌面图标与程序坞。全部按逻辑分辨率绘制后整体缩放。 */
export function DesktopScreen({ mode, width, height, scale }: Props) {
  return (
    <div className="desk" style={{ width, height, transform: `scale(${scale})` }} aria-hidden="true">
      <div className={`desk__wallpaper desk__wallpaper--${mode}`} />
      <Menubar />
      <DesktopIcons />
      <FinderWindow />
      <Dock />
    </div>
  );
}
