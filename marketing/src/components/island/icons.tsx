/** 演示里用到的线性 / 填充图标。尺寸由调用处给，颜色跟随 currentColor。 */
type IconProps = { size?: number; className?: string; color?: string };

const base = (size: number, className?: string) => ({
  width: size,
  height: size,
  viewBox: "0 0 16 16",
  fill: "none",
  className,
  "aria-hidden": true as const,
});

export function IconMouse({ size = 15, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.35" strokeLinecap="round">
      <rect x="4.4" y="1.6" width="7.2" height="12.8" rx="3.6" />
      <path d="M8 4.3v2.4" />
    </svg>
  );
}

export function IconHourglass({ size = 14, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.4" strokeLinecap="round" strokeLinejoin="round">
      <path d="M4 1.8h8M4 14.2h8" />
      <path d="M4.8 1.8c0 3 2.2 3.6 3.2 6.2 1-2.6 3.2-3.2 3.2-6.2" />
      <path d="M4.8 14.2c0-3 2.2-3.6 3.2-6.2 1 2.6 3.2 3.2 3.2 6.2" />
    </svg>
  );
}

export function IconDownload({ size = 14, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round">
      <path d="M8 2.2v7.6M4.6 6.8 8 10.2l3.4-3.4M3.4 13.6h9.2" />
    </svg>
  );
}

/** 「已复制」圆岛内容：板夹轮廓 15 × 17 + 右下角绿色对勾（App 的 SingleClipboardGlyph）。 */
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

export function IconEyedropper({ size = 15, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.3" strokeLinecap="round" strokeLinejoin="round">
      <path d="m9.6 3.4 3 3M8.5 4.5l3 3-5.6 5.6-3 .8.8-3 4.8-4.4Z" />
      <path d="m10.2 2.8 1.5-1.5 3 3-1.5 1.5" />
    </svg>
  );
}

export function IconStop({ size = 8, className }: IconProps) {
  return (
    <svg {...base(size, className)} fill="currentColor">
      <rect x="1.5" y="1.5" width="13" height="13" rx="2.6" />
    </svg>
  );
}

export function IconLaptop({ size = 15, className, color }: IconProps) {
  return (
    <svg {...base(size, className)} fill={color ?? "currentColor"}>
      <path d="M3.4 3.2h9.2a.9.9 0 0 1 .9.9v6.2H2.5V4.1a.9.9 0 0 1 .9-.9Z" />
      <path d="M1.2 11.4h13.6a.5.5 0 0 1 .5.6c-.2.8-.9 1.3-1.7 1.3H2.4c-.8 0-1.5-.5-1.7-1.3a.5.5 0 0 1 .5-.6Z" />
    </svg>
  );
}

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

export function IconBellSlash({ size = 12, className }: IconProps) {
  return (
    <svg {...base(size, className)}>
      <path
        d="M8 2.2a3.6 3.6 0 0 0-3.6 3.6v2.3L3 10.4v.9h10v-.9l-1.4-2.3V5.8A3.6 3.6 0 0 0 8 2.2Zm-1.5 10.2a1.5 1.5 0 0 0 3 0Z"
        fill="currentColor"
      />
      <path d="m2.6 2.6 10.8 10.8" stroke="#000" strokeWidth="2.6" strokeLinecap="round" />
      <path d="m2.6 2.6 10.8 10.8" stroke="currentColor" strokeWidth="1.2" strokeLinecap="round" />
    </svg>
  );
}

export function IconChart({ size = 12, className }: IconProps) {
  return (
    <svg {...base(size, className)} fill="currentColor">
      <rect x="2.6" y="8" width="2.6" height="5.4" rx="0.6" />
      <rect x="6.7" y="3" width="2.6" height="10.4" rx="0.6" />
      <rect x="10.8" y="5.8" width="2.6" height="7.6" rx="0.6" />
    </svg>
  );
}

/** 完成对勾：绿色实心圆 + 深色对勾。 */
export function IconCheck({ size = 17, className }: IconProps) {
  return (
    <svg {...base(size, className)}>
      <circle cx="8" cy="8" r="7.2" fill="#30d158" />
      <path d="m4.8 8.2 2.1 2.1 4.2-4.4" stroke="#000" strokeOpacity="0.85" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

/** 下载完成面板缩略图里的文档图标（App: doc.fill，22pt）。 */
export function IconDoc({ size = 22, className }: IconProps) {
  return (
    <svg {...base(size, className)} fill="currentColor">
      <path d="M4 1.6h5.3v3.4h3.3v8.2a1.2 1.2 0 0 1-1.2 1.2H4a1.2 1.2 0 0 1-1.2-1.2V2.8A1.2 1.2 0 0 1 4 1.6Z" />
      <path d="m10.3 1.9 2.9 2.9h-2.3a.6.6 0 0 1-.6-.6V1.9Z" />
    </svg>
  );
}

/** 下载完成面板右侧的白色对勾圆环（App: 46pt 框、Ø40 圆、线宽 2.5、18pt 粗体对勾）。 */
export function IconCheckRing({ size = 46, className }: IconProps) {
  return (
    <svg width={size} height={size} viewBox="0 0 46 46" fill="none" className={className} aria-hidden="true">
      <circle cx="23" cy="23" r="20" stroke="#fff" strokeWidth="2.5" />
      <path d="m15.6 23.6 5 5 9.9-10.8" stroke="#fff" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

/** 专辑封面占位：渐变底 + 音符；badge 为展开态右下角的来源 App 图标。 */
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

/** 播放控制：列表 / 上一首 / 暂停 / 下一首 / 投放。 */
export function IconPlaylist({ size = 18 }: IconProps) {
  return (
    <svg {...base(size)} stroke="currentColor" strokeWidth="1.4" strokeLinecap="round">
      <path d="M2.5 4h8M2.5 7.6h8M2.5 11.2h5" />
      <path d="M11.6 11.6V5.4l2.4-.6" />
      <circle cx="10.6" cy="11.8" r="1.2" fill="currentColor" stroke="none" />
    </svg>
  );
}

export function IconBackward({ size = 22 }: IconProps) {
  return (
    <svg {...base(size)} fill="currentColor">
      <path d="M7.4 8 13.8 3.6v8.8L7.4 8Zm-7 0L6.8 3.6v8.8L.4 8Z" />
    </svg>
  );
}

export function IconForward({ size = 22 }: IconProps) {
  return (
    <svg {...base(size)} fill="currentColor">
      <path d="M8.6 8 2.2 3.6v8.8L8.6 8Zm7 0L9.2 3.6v8.8L15.6 8Z" />
    </svg>
  );
}

/** 暂停：两根竖条（App: 宽 0.135 × 高 0.44 × 间隙 0.08 × 画布边长）。 */
export function IconPauseBars({ size = 64 }: IconProps) {
  const barW = size * 0.135;
  const barH = size * 0.44;
  const gap = size * 0.08;
  const radius = Math.min(barW / 2, 1.6);
  const top = (size - barH) / 2;
  return (
    <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} fill="currentColor" aria-hidden="true">
      <rect x={size / 2 - gap / 2 - barW} y={top} width={barW} height={barH} rx={radius} />
      <rect x={size / 2 + gap / 2} y={top} width={barW} height={barH} rx={radius} />
    </svg>
  );
}

export function IconPlay({ size = 16 }: IconProps) {
  return (
    <svg {...base(size)} fill="currentColor">
      <path d="M4.5 2.6v10.8a.6.6 0 0 0 .9.5l8.4-5.4a.6.6 0 0 0 0-1L5.4 2.1a.6.6 0 0 0-.9.5Z" />
    </svg>
  );
}

export function IconRoute({ size = 18 }: IconProps) {
  return (
    <svg {...base(size)} stroke="currentColor" strokeWidth="1.4" strokeLinecap="round" strokeLinejoin="round">
      <path d="M2.6 9.6V4.4c0-.7.5-1.2 1.2-1.2h8.4c.7 0 1.2.5 1.2 1.2v5.2" />
      <path d="M8 8.2 4.6 13h6.8L8 8.2Z" fill="currentColor" stroke="none" />
    </svg>
  );
}

/** 菜单栏 / 桌面用图标。 */
export function IconApple({ size = 13 }: IconProps) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
      <path d="M17.05 20.28c-.98.95-2.05.8-3.08.35-1.09-.46-2.09-.48-3.24 0-1.44.62-2.2.44-3.06-.35C2.79 15.25 3.51 7.59 9.05 7.31c1.35.07 2.29.74 3.08.8 1.18-.24 2.31-.93 3.57-.84 1.51.12 2.65.72 3.4 1.8-3.12 1.87-2.38 5.98.48 7.13-.57 1.5-1.31 3-2.13 4.08zM12.03 7.25c-.15-2.23 1.66-4.07 3.74-4.25.29 2.58-2.34 4.5-3.74 4.25z" />
    </svg>
  );
}

export function IconWifi({ size = 15 }: IconProps) {
  return (
    <svg {...base(size)} stroke="currentColor" strokeWidth="1.5" strokeLinecap="round">
      <path d="M1.8 6.2a9 9 0 0 1 12.4 0M4 8.7a5.6 5.6 0 0 1 8 0M6.3 11.2a2.2 2.2 0 0 1 3.4 0" />
      <circle cx="8" cy="13.4" r="0.9" fill="currentColor" stroke="none" />
    </svg>
  );
}

export function IconBattery({ size = 22 }: IconProps) {
  return (
    <svg width={size} height={size * 0.56} viewBox="0 0 25 14" fill="none" aria-hidden="true">
      <rect x="0.6" y="0.9" width="21" height="12.2" rx="3.4" stroke="currentColor" strokeOpacity="0.55" strokeWidth="1.1" />
      <rect x="2.3" y="2.6" width="17.6" height="8.8" rx="1.9" fill="currentColor" />
      <path d="M23.2 4.8v4.4a1.9 1.9 0 0 0 0-4.4Z" fill="currentColor" fillOpacity="0.55" />
    </svg>
  );
}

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

export function IconSearch({ size = 14 }: IconProps) {
  return (
    <svg {...base(size)} stroke="currentColor" strokeWidth="1.5" strokeLinecap="round">
      <circle cx="6.9" cy="6.9" r="4.6" />
      <path d="m10.4 10.4 3.4 3.4" />
    </svg>
  );
}

export function IconChevron({ size = 12, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round">
      <path d="m6 3.2 4.8 4.8L6 12.8" />
    </svg>
  );
}
