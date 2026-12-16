/** 演示里用到的图标组件。尺寸由调用处给，颜色跟随 currentColor。
 *  16 个标准 SF Symbol 从 _sf-generated import（官方 SVG，自动生成）；
 *  8 个 App 特有 / sf-symbols 包里没有的组件手写实现。
 */
export type IconProps = { size?: number; className?: string; color?: string };

// SF Symbol 官方 SVG（自动生成，勿手改）
export {
  IconHourglass,
  IconDownload,
  IconStop,
  IconBellSlash,
  IconChart,
  IconCheck,
  IconDoc,
  IconPlaylist,
  IconBackward,
  IconForward,
  IconPauseBars,
  IconPlay,
  IconRoute,
  IconWifi,
  IconSearch,
  IconChevron,
} from "./_sf-generated";

const base = (size: number, className?: string) => ({
  width: size,
  height: size,
  viewBox: "0 0 16 16",
  fill: "none",
  className,
  "aria-hidden": true as const,
});

// ─── 手写组件（App 特有 / sf-symbols 无对应符号） ───

/** 外设鼠标图标（App: computermouse，sf-symbols 旧版无此符号）。 */
export function IconMouse({ size = 15, className }: IconProps) {
  return (
    <svg {...base(size, className)} fill="currentColor">
      <rect x="4.4" y="1.4" width="7.2" height="13.2" rx="3.6" />
      <rect x="7.7" y="3.8" width="0.6" height="3.2" fill="#000" fillOpacity="0.3" />
    </svg>
  );
}

/** 「已复制」圆岛：板夹轮廓 + 右下角绿色对勾（App 自定义 Glyph）。 */
export function IconCopied() {
  return (
    <svg width={32} height={32} viewBox="0 0 32 32" fill="none" aria-hidden="true">
      <g transform="translate(8.5 7.5)" stroke="#fff" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
        <rect x="1.8" y="3.74" width="11.4" height="12.58" rx="2.1" />
        <rect x="4.05" y="0.68" width="6.9" height="3.06" rx="0.86" />
      </g>
      <g transform="translate(20 21)">
        <circle cx="5.5" cy="5.5" r="5.5" fill="#6ffb85" />
        <path d="m3.3 5.7 1.5 1.5 3.1-3.4" stroke="#000" strokeWidth="1.3" strokeLinecap="round" strokeLinejoin="round" />
      </g>
    </svg>
  );
}

/** 会议 App 图标：16pt 黑色圆角方块 + 白色摄像机 + 右下角绿点。 */
export function IconMeetingApp() {
  return (
    <svg width={16} height={16} viewBox="0 0 16 16" fill="none" aria-hidden="true">
      <rect width="16" height="16" rx="4" fill="#000" />
      <rect x="3.5" y="5" width="6" height="6" rx="1.4" fill="#fff" />
      <path d="M9.9 7.2 12.5 5.4v5.2L9.9 8.8a.4.4 0 0 1 0-.6Z" fill="#fff" />
      <circle cx="13" cy="13" r="1.5" fill="#30d158" />
    </svg>
  );
}

/** 取色器（sf-symbols 旧版只有 eyedropper.full/halffull，没有纯 outline）。 */
export function IconEyedropper({ size = 15, className }: IconProps) {
  return (
    <svg {...base(size, className)} fill="currentColor">
      <path d="m10.4 2.4 3.2 3.2-4.2 4.2-3.2-3.2Z" />
      <path d="m2.6 11.4c-.7.7-1 1.7-1.2 2.6-.1.5.2.8.7.7.9-.1 1.8-.5 2.5-1.2L6 11.5 4.3 9.8Z" />
      <path d="M8.2 8.8 9.5 7.5l2.7 2.7-1.3 1.3a1.3 1.3 0 0 1-1.9 0Z" fill="#000" fillOpacity="0.3" />
    </svg>
  );
}

/** MacBook（sf-symbols 旧版无 laptopcomputer）。 */
export function IconLaptop({ size = 15, className, color }: IconProps) {
  return (
    <svg {...base(size, className)} fill={color ?? "currentColor"}>
      <path d="M2.8 3.2h10.4a.9.9 0 0 1 .9.9v6.2H1.9V4.1a.9.9 0 0 1 .9-.9Z" />
      <path d="M1.2 11.4h13.6a.5.5 0 0 1 .5.6c-.2.8-.9 1.3-1.7 1.3H2.4c-.8 0-1.5-.5-1.7-1.3a.5.5 0 0 1 .5-.6Z" />
    </svg>
  );
}

/** RAM 芯片（sf-symbols 旧版无 memorychip.fill）。 */
export function IconMemory({ size = 16, className }: IconProps) {
  return (
    <svg {...base(size, className)} fill="currentColor">
      <rect x="3.6" y="3.6" width="8.8" height="8.8" rx="1.3" />
      <path
        d="M5.4 1.4v1.6M8 1.4v1.6M10.6 1.4v1.6M5.4 13v1.6M8 13v1.6M10.6 13v1.6M1.4 5.4H3M1.4 8H3M1.4 10.6H3M13 5.4h1.6M13 8h1.6M13 10.6h1.6"
        stroke="currentColor"
        strokeWidth="1.1"
        strokeLinecap="round"
      />
    </svg>
  );
}

/** 下载完成面板右侧的白色对勾圆环（App 自定义）。 */
export function IconCheckRing({ size = 46, className }: IconProps) {
  return (
    <svg width={size} height={size} viewBox="0 0 46 46" fill="none" className={className} aria-hidden="true">
      <circle cx="23" cy="23" r="20" stroke="#fff" strokeWidth="2.5" />
      <path d="m15.6 23.6 5 5 9.9-10.8" stroke="#fff" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

/** 菜单栏装饰图标：Apple 标志。 */
export function IconApple({ size = 13 }: IconProps) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
      <path d="M17.05 20.28c-.98.95-2.05.8-3.08.35-1.09-.46-2.09-.48-3.24 0-1.44.62-2.2.44-3.06-.35C2.79 15.25 3.51 7.59 9.05 7.31c1.35.07 2.29.74 3.08.8 1.18-.24 2.31-.93 3.57-.84 1.51.12 2.65.72 3.4 1.8-3.12 1.87-2.38 5.98.48 7.13-.57 1.5-1.31 3-2.13 4.08zM12.03 7.25c-.15-2.23 1.66-4.07 3.74-4.25.29 2.58-2.34 4.5-3.74 4.25z" />
    </svg>
  );
}

/** 菜单栏装饰图标：系统电量条。 */
export function IconBattery({ size = 22 }: IconProps) {
  return (
    <svg width={size} height={size * 0.56} viewBox="0 0 25 14" fill="none" aria-hidden="true">
      <rect x="0.6" y="0.9" width="21" height="12.2" rx="3.4" stroke="currentColor" strokeOpacity="0.55" strokeWidth="1.1" />
      <rect x="2.3" y="2.6" width="17.6" height="8.8" rx="1.9" fill="currentColor" />
      <path d="M23.2 4.8v4.4a1.9 1.9 0 0 0 0-4.4Z" fill="currentColor" fillOpacity="0.55" />
    </svg>
  );
}

/** 菜单栏装饰图标：控制中心。 */
export function IconControlCenter({ size = 15 }: IconProps) {
  return (
    <svg {...base(size)} stroke="currentColor" strokeWidth="1.3" strokeLinecap="round">
      <rect x="1.6" y="3.4" width="12.8" height="4" rx="2" />
      <rect x="1.6" y="8.6" width="12.8" height="4" rx="2" />
      <circle cx="11.6" cy="5.4" r="1.3" fill="currentColor" stroke="none" />
      <circle cx="4.4" cy="10.6" r="1.3" fill="currentColor" stroke="none" />
    </svg>
  );
}

/** 专辑封面占位（App 自定义渐变底 + 音符；badge 为展开态右下角的来源 App 图标）。 */
export function Artwork({ size, badge = false }: { size: number; badge?: boolean }) {
  return (
    <span className="it-art" style={{ width: size, height: size, borderRadius: size * 0.22 }}>
      <svg viewBox="0 0 16 16" width="100%" height="100%" fill="none" aria-hidden="true">
        <path
          d="M6.2 11.4a1.5 1.5 0 1 1-1-1.4V4.6l6-1.3v5.9a1.5 1.5 0 1 1-1-1.4V5.1l-4 .9v5.4Z"
          fill="#fff"
          fillOpacity="0.92"
        />
      </svg>
      {badge && (
        <span className="it-art__badge">
          <svg viewBox="0 0 16 16" width="62%" height="62%" fill="none" aria-hidden="true">
            <path
              d="M6.2 11.4a1.5 1.5 0 1 1-1-1.4V4.6l6-1.3v5.9a1.5 1.5 0 1 1-1-1.4V5.1l-4 .9v5.4Z"
              fill="#fff"
            />
          </svg>
        </span>
      )}
    </span>
  );
}
