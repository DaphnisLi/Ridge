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

export function IconCheckCircle({ size = 14, className, color = "#30d158" }: IconProps) {
  return (
    <svg {...base(size, className)}>
      <circle cx="8" cy="8" r="7" fill={color} />
      <path d="m4.9 8.2 2.1 2.1 4.1-4.3" stroke="#000" strokeOpacity="0.82" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

export function IconClipboardCheck({ size = 18, className }: IconProps) {
  return (
    <svg {...base(size, className)}>
      <path
        d="M5.6 2.6h4.8a.9.9 0 0 1 .9.9v.7h1.1c.7 0 1.2.5 1.2 1.2v7.4c0 .7-.5 1.2-1.2 1.2H3.6a1.2 1.2 0 0 1-1.2-1.2V5.4c0-.7.5-1.2 1.2-1.2h1.1v-.7a.9.9 0 0 1 .9-.9Z"
        stroke="currentColor"
        strokeOpacity="0.85"
        strokeWidth="1.2"
      />
      <path d="M6.3 2.6h3.4" stroke="currentColor" strokeOpacity="0.85" strokeWidth="1.2" strokeLinecap="round" />
      <circle cx="11.3" cy="11.2" r="3.3" fill="#30d158" stroke="#000" strokeWidth="0.9" />
      <path d="m9.9 11.2 1 1 1.9-2" stroke="#000" strokeOpacity="0.85" strokeWidth="1.15" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

export function IconVideo({ size = 15, className, color = "#30d158" }: IconProps) {
  return (
    <svg {...base(size, className)} fill={color}>
      <rect x="1.2" y="4" width="9.4" height="8" rx="2" />
      <path d="M10.9 7.1 14.8 4.8v6.4l-3.9-2.3a.5.5 0 0 1 0-.9Z" />
    </svg>
  );
}

export function IconCalendar({ size = 15, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.3" strokeLinecap="round">
      <rect x="2.2" y="3.2" width="11.6" height="10.6" rx="2.2" />
      <path d="M2.4 6.6h11.2M5.4 1.9v2.4M10.6 1.9v2.4" />
      <rect x="5" y="8.6" width="2.2" height="2.2" rx="0.5" fill="currentColor" stroke="none" />
    </svg>
  );
}

export function IconClock({ size = 15, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.3" strokeLinecap="round" strokeLinejoin="round">
      <circle cx="8" cy="8" r="6.1" />
      <path d="M8 4.6V8l2.3 1.5" />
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

export function IconNoEntry({ size = 11, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.6" strokeLinecap="round">
      <circle cx="8" cy="8" r="5.8" />
      <path d="m4.2 11.8 7.6-7.6" />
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

export function IconArrowRight({ size = 11, className }: IconProps) {
  return (
    <svg {...base(size, className)} stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
      <path d="M3 8h9.4M8.6 4.2 12.4 8l-3.8 3.8" />
    </svg>
  );
}

/** 专辑封面占位：渐变底 + 音符。 */
export function Artwork({ size, className }: { size: number; className?: string }) {
  return (
    <span className={`it-art${className ? ` ${className}` : ""}`} style={{ width: size, height: size, borderRadius: size * 0.22 }}>
      <svg viewBox="0 0 16 16" width="100%" height="100%" fill="none" aria-hidden="true">
        <path
          d="M6.2 11.4a1.5 1.5 0 1 1-1-1.4V4.6l6-1.3v5.9a1.5 1.5 0 1 1-1-1.4V5.1l-4 .9v5.4Z"
          fill="#fff"
          fillOpacity="0.92"
        />
      </svg>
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
      <path d="M8.6 8 2.2 3.6v8.8L8.6 8Zm7 0L9.2 3.6v8.8L15.6 8Z" />
    </svg>
  );
}

export function IconForward({ size = 22 }: IconProps) {
  return (
    <svg {...base(size)} fill="currentColor">
      <path d="M7.4 8 13.8 3.6v8.8L7.4 8Zm-7 0L6.8 3.6v8.8L.4 8Z" />
    </svg>
  );
}

export function IconPause({ size = 26 }: IconProps) {
  return (
    <svg {...base(size)} fill="currentColor">
      <rect x="3.4" y="2.4" width="3.2" height="11.2" rx="1" />
      <rect x="9.4" y="2.4" width="3.2" height="11.2" rx="1" />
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
