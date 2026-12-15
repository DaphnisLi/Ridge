import { useEffect, useLayoutEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import type { IslandState } from "../../demo/scenes";
import { useI18n } from "../../i18n";
import type { Dict } from "../../i18n/types";
import tokens from "../../styles/tokens.generated.json";
import {
  Artwork,
  IconBackward,
  IconBellSlash,
  IconChart,
  IconCheckRing,
  IconCopied,
  IconDoc,
  IconDownload,
  IconEyedropper,
  IconForward,
  IconHourglass,
  IconMeetingApp,
  IconMemory,
  IconMouse,
  IconPauseBars,
  IconPlaylist,
  IconRoute,
  IconStop,
  IconWifi,
} from "./icons";
import "./island.css";

export type IslandMode = "notch" | "capsule";

type Props = {
  mode: IslandMode;
  /** 岛上此刻展示的内容。 */
  island: IslandState;
  /** 指针在岛上：岛展开 / 露出按钮。 */
  hovered: boolean;
  /** 截屏：已按 Tab 切到长截屏。 */
  toggled: boolean;
};

type ShellSpec = {
  key: "a" | "b";
  /** 数字为固定宽；"hug" 表示按内容收拢（渲染后量出再过渡）。 */
  width: number | "hug";
  height: number;
  radius: string;
  offsetX: number;
  hidden?: boolean;
  expanded?: boolean;
  row: ReactNode;
};

const C = tokens.chrome;
const CAP = tokens.capsule;
const G = tokens.geometry;
const M = tokens.media;
const S = tokens.standby;
const EQ = tokens.equalizer;
const DL = tokens.download;
const N = tokens.notice;
const MQ = tokens.marquee;

const NOTCH_W = G.notchWidth;
const NOTCH_H = G.notchHeight;
/** 硬件刘海自身的下圆角（机身素材的刘海轮廓）。 */
const HARDWARE_NOTCH_RADIUS = 10;
const PILL = "999px";
/** App 侧写死的几处颜色（深色外观下的系统色）。 */
const RED = "#ff3b30";
/** 满岛低电状态色（App: MacBatteryTipPalette.fullLow）。 */
const BATTERY_LOW = "#ff453a";
const FOCUS_BLUE = "#0070eb";
const FOCUS_BLUE_TRACK = "rgba(0,112,235,0.25)";
/** 胶囊态展开面板：封面与歌名块之间的间距（App: MediaExpandedMetrics.metaSpacing）。 */
const CAPSULE_META_SPACING = 10;
/** 外设状态环（App: PeripheralBatteryStatusGlyph(size: 18)）：外框 18，环路径直径 = 18 × 0.9，线宽 = 18 × 0.125。 */
const PERIPHERAL_RING_SIZE = 18;
const PERIPHERAL_RING_DIAMETER = PERIPHERAL_RING_SIZE * 0.9;
const PERIPHERAL_RING_LINE = PERIPHERAL_RING_SIZE * 0.125;
/** 外设图标框（App: deviceIcon(size: 16, side: 20)），摆动以框底边为轴。 */
const PERIPHERAL_ICON_SIDE = 20;

const notchRound = `0 0 ${G.bottomCornerRadius}px ${G.bottomCornerRadius}px`;
const flushRound = `0 0 ${C.outerBottomRadius}px ${C.outerBottomRadius}px`;
const flushOrbRound = `0 0 ${HARDWARE_NOTCH_RADIUS}px ${C.outerBottomRadius}px`;

const ART_OVERHANG = M.artworkSide - M.titleArtistBlockHeight;
const PANEL_CONTENT_H =
  M.artworkSide + M.stackSpacing + M.progressHitHeight + M.progressToTransportSpacing + M.transportDiameter;

function stackOffsets(widths: number[], gap: number): number[] {
  const total = widths.reduce((sum, width) => sum + width, 0) + gap * (widths.length - 1);
  let left = -total / 2;
  return widths.map((width) => {
    const center = left + width / 2;
    left += width + gap;
    return center;
  });
}

function clock(totalSeconds: number): string {
  const safe = Math.max(0, totalSeconds);
  const minutes = Math.floor(safe / 60);
  const seconds = safe % 60;
  return `${minutes}:${String(seconds).padStart(2, "0")}`;
}

function useSeconds(): number {
  const [seconds, setSeconds] = useState(0);
  useEffect(() => {
    const timer = window.setInterval(() => setSeconds((value) => value + 1), 1000);
    return () => window.clearInterval(timer);
  }, []);
  return seconds;
}

/** 下载进行中的百分比：进入该状态后从 0 走到 100（约 2.6 秒）。 */
function useDownloadProgress(active: boolean): number {
  const [progress, setProgress] = useState(0);
  useEffect(() => {
    if (!active) return;
    setProgress(0);
    const started = performance.now();
    const duration = 2600;
    const timer = window.setInterval(() => {
      const value = Math.min(100, Math.round(((performance.now() - started) / duration) * 100));
      setProgress(value);
      if (value >= 100) window.clearInterval(timer);
    }, 100);
    return () => window.clearInterval(timer);
  }, [active]);
  return progress;
}

function Ring({
  frame,
  diameter,
  line,
  pct,
  color,
  track = "rgba(255,255,255,0.2)",
}: {
  frame: number;
  diameter: number;
  line: number;
  pct: number;
  color: string;
  track?: string;
}) {
  const radius = (diameter - line) / 2;
  const circumference = 2 * Math.PI * radius;
  return (
    <svg width={frame} height={frame} viewBox={`0 0 ${frame} ${frame}`} className="it-ring" aria-hidden="true">
      <circle cx={frame / 2} cy={frame / 2} r={radius} fill="none" stroke={track} strokeWidth={line} />
      <circle
        cx={frame / 2}
        cy={frame / 2}
        r={radius}
        fill="none"
        stroke={color}
        strokeWidth={line}
        strokeLinecap="round"
        strokeDasharray={`${(circumference * pct) / 100} ${circumference}`}
        transform={`rotate(-90 ${frame / 2} ${frame / 2})`}
      />
    </svg>
  );
}

/** 展开态大电池图标（App: MacBatteryExpandedGlyph）：机身 40 × 19、圆角 6、描边 1.5；右侧极耳 2.5 × 7。 */
function MacBatteryGlyph({ pct }: { pct: number }) {
  const inner = 40 - 2.5 * 2;
  const fill = Math.max((inner * pct) / 100, 4);
  return (
    <span className="it-bat-glyph">
      <svg width={45} height={19} viewBox="0 0 45 19" aria-hidden="true">
        <rect width="40" height="19" rx="6" fill="#000" fillOpacity="0.35" />
        <rect x="0.75" y="0.75" width="38.5" height="17.5" rx="5.25" fill="none" stroke={BATTERY_LOW} strokeOpacity="0.75" strokeWidth="1.5" />
        <rect x="2.5" y="2.5" width={fill} height="14" rx="3.5" fill={BATTERY_LOW} />
        <rect x="42.5" y="6" width="2.5" height="7" rx="1.25" fill={BATTERY_LOW} fillOpacity="0.75" />
      </svg>
    </span>
  );
}

/** 会议名横向轮播（App: IslandCompactTitleMarquee）：可视宽上限 96pt，放不下才滚。 */
function Marquee({ text }: { text: string }) {
  const ghostRef = useRef<HTMLSpanElement>(null);
  const [textWidth, setTextWidth] = useState(0);
  useLayoutEffect(() => {
    const ghost = ghostRef.current;
    if (!ghost) return;
    const update = () => setTextWidth(ghost.offsetWidth);
    update();
    const observer = new ResizeObserver(update);
    observer.observe(ghost);
    return () => observer.disconnect();
  }, [text]);
  const boxWidth = Math.min(textWidth, MQ.titleCap);
  const scrolling = textWidth > boxWidth + 1;
  return (
    <span className="it-marquee" style={textWidth ? { width: boxWidth } : undefined}>
      <span
        className="it-marquee__track"
        style={scrolling ? { animationDuration: `${(textWidth + MQ.gap) / MQ.speed}s` } : undefined}
      >
        <span>{text}</span>
        {scrolling && <span>{text}</span>}
      </span>
      <span className="it-marquee__ghost" ref={ghostRef} aria-hidden="true">
        {text}
      </span>
    </span>
  );
}

/** 律动条：柱数、粗细、包络与周期都来自 App 的 MediaRhythmEqualizerMetrics。 */
function Eq({ expanded = false }: { expanded?: boolean }) {
  const count = expanded ? EQ.expandedBarCount : EQ.compactBarCount;
  const envelope = expanded ? EQ.expandedPlayingEnvelope : EQ.compactPlayingEnvelope;
  const periods = expanded ? EQ.expandedPeriods : EQ.compactPeriods;
  const idle = expanded ? EQ.expandedIdleHeight : EQ.compactIdleHeight;
  const max = expanded ? EQ.expandedMaxHeight : EQ.compactMaxHeight;
  return (
    <span className={`it-eq ${expanded ? "it-eq--expanded" : "it-eq--compact"}`}>
      {Array.from({ length: count }, (_, index) => {
        const level = envelope[index % envelope.length];
        return (
          <i
            key={index}
            style={
              {
                "--idle": `${idle * level}px`,
                "--max": `${max * level}px`,
                "--period": `${periods[index % periods.length]}s`,
              } as CSSProperties
            }
          />
        );
      })}
    </span>
  );
}

/** 满岛待命行：左内容 | 刘海中空 | 右内容（内容贴刘海，间距 2pt）；胶囊态左右并成一颗。 */
function WingTip({
  mode,
  left,
  right,
  wing,
  sizer,
}: {
  mode: IslandMode;
  left: ReactNode;
  right: ReactNode;
  /** 两翼等宽（外设翼宽 / 专注单翼宽）；缺省按内容收拢。 */
  wing?: number;
  /** 量翼宽用的隐形占位，不参与排布。 */
  sizer?: ReactNode;
}) {
  const side = wing ? { width: wing, justifyContent: "center" } : undefined;
  return (
    <div className={`it-row it-row--tip it-row--${mode}`}>
      <div className="it-side" style={side}>
        {left}
      </div>
      {mode === "notch" && <i className="it-notch" style={{ width: NOTCH_W }} />}
      <div className="it-side" style={side}>
        {right}
      </div>
      {sizer}
    </div>
  );
}

/** 专注待命两态共用的一行：两翼等宽（时长 / 加时芯片 / 结束钮取大），岛宽在两态间不变。 */
function FocusRow({ mode, hovered, seconds }: { mode: IslandMode; hovered: boolean; seconds: number }) {
  const sizerRef = useRef<HTMLSpanElement>(null);
  const [slot, setSlot] = useState<number>();
  useLayoutEffect(() => {
    const sizer = sizerRef.current;
    if (!sizer) return;
    const update = () => setSlot(sizer.offsetWidth);
    update();
    const observer = new ResizeObserver(update);
    observer.observe(sizer);
    return () => observer.disconnect();
  }, []);
  const remaining = clock(25 * 60 - 1 - seconds);
  const clockText = (
    <span className="it-text it-text--time it-mono">{remaining}</span>
  );
  const ring = (
    <span className="it-focus-ring" style={{ width: S.progressRingDiameter, height: S.progressRingDiameter }}>
      <Ring
        frame={S.progressRingDiameter}
        diameter={S.progressRingDiameter}
        line={S.progressRingLineWidth}
        pct={78}
        color={FOCUS_BLUE}
        track={FOCUS_BLUE_TRACK}
      />
      <IconHourglass size={9} />
    </span>
  );
  const extend = <span className="it-extend">+5m</span>;
  const stop = (
    <span className="it-stop" style={{ width: S.visualDiameter, height: S.visualDiameter }}>
      <IconStop size={S.symbolPointSize} />
    </span>
  );
  return (
    <WingTip
      mode={mode}
      wing={slot}
      left={hovered ? extend : ring}
      right={hovered ? stop : clockText}
      sizer={
        <span className="it-sizer" ref={sizerRef} aria-hidden="true">
          {clockText}
          {extend}
          <span className="it-stop" style={{ width: S.visualDiameter, height: S.visualDiameter }} />
        </span>
      }
    />
  );
}

/** 单翼槽：左簇 | 弹性空当 | 右簇。 */
function Slot({ left, right, padLeft, padRight }: { left: ReactNode; right?: ReactNode; padLeft: number; padRight: number }) {
  return (
    <div className="it-row" style={{ paddingLeft: padLeft, paddingRight: padRight }}>
      {left}
      <span className="it-flex" />
      {right}
    </div>
  );
}

/** 半岛双翼：左翼 | 刘海 | 右翼，两翼内容各距刘海 2pt。 */
function DualRow({ left, right, wing }: { left: ReactNode; right: ReactNode | null; wing: number }) {
  return (
    <div className="it-row">
      <div className="it-wing it-wing--l" style={{ width: wing }}>
        {left}
      </div>
      <i className="it-notch" style={{ width: NOTCH_W }} />
      {right && (
        <div className="it-wing it-wing--r" style={{ width: wing }}>
          {right}
        </div>
      )}
    </div>
  );
}

function Orb() {
  return (
    <span className="it-orb">
      <IconCopied />
    </span>
  );
}

/** 入会按钮所在的右翼：整体宽 = 按钮宽 × 2，按钮居中（不贴右缘）。 */
function JoinWing({ children }: { children: ReactNode }) {
  const ref = useRef<HTMLSpanElement>(null);
  const [width, setWidth] = useState<number>();
  useLayoutEffect(() => {
    const pill = ref.current;
    if (!pill) return;
    const update = () => setWidth(pill.offsetWidth * 2);
    update();
    const observer = new ResizeObserver(update);
    observer.observe(pill);
    return () => observer.disconnect();
  }, []);
  return (
    <span className="it-join-wing" style={{ width }}>
      <span className="it-join" ref={ref}>
        {children}
      </span>
    </span>
  );
}

function MediaPanel({ mode, seconds }: { mode: IslandMode; seconds: number }) {
  const notch = mode === "notch";
  const inset = notch ? C.contentHorizontal : CAP.expandedContentInset;
  const top = notch ? NOTCH_H - ART_OVERHANG + M.notchTitleTopGap : CAP.expandedContentInset;
  const bottom = notch ? M.bottomInset : CAP.expandedContentInset;
  const elapsed = 84 + seconds;
  const duration = 192;
  return (
    <div className="it-panel" style={{ paddingTop: top, paddingRight: inset, paddingBottom: bottom, paddingLeft: inset }}>
      <div
        className="it-panel__head"
        style={{
          height: M.artworkSide,
          marginBottom: M.stackSpacing,
          gap: notch ? M.notchSideGap : CAPSULE_META_SPACING,
        }}
      >
        <Artwork size={M.artworkSide} badge />
        <div className="it-meta" style={{ height: M.titleArtistBlockHeight }}>
          <span className="it-title">Solstice</span>
          <span className="it-artist">Aurora Vale</span>
        </div>
        <Eq expanded />
      </div>
      <div
        className="it-progress"
        style={{ height: M.progressHitHeight, marginBottom: M.progressToTransportSpacing, gap: M.progressTimeSpacing }}
      >
        <span className="it-time">{clock(elapsed)}</span>
        <span className="it-track" style={{ height: M.progressTrackHeight }}>
          <i style={{ width: `${Math.min(100, (elapsed / duration) * 100)}%` }} />
        </span>
        <span className="it-time">{clock(duration)}</span>
      </div>
      <div className="it-transport" style={{ height: M.transportDiameter }}>
        <span className="it-btn it-btn--corner" style={{ width: M.cornerControlDiameter, height: M.cornerControlDiameter }}>
          <IconPlaylist size={17} />
        </span>
        <span className="it-transport__main" style={{ gap: M.transportClusterSpacing }}>
          <span className="it-btn" style={{ width: M.skipDiameter, height: M.skipDiameter }}>
            <IconBackward size={19} />
          </span>
          <span className="it-btn" style={{ width: M.transportDiameter, height: M.transportDiameter }}>
            <IconPauseBars size={M.transportDiameter} />
          </span>
          <span className="it-btn" style={{ width: M.skipDiameter, height: M.skipDiameter }}>
            <IconForward size={19} />
          </span>
        </span>
        <span className="it-btn" style={{ width: M.cornerControlDiameter, height: M.cornerControlDiameter }}>
          <IconRoute size={22} />
        </span>
      </div>
    </div>
  );
}

function buildShells(
  { mode, island, hovered, toggled }: Props,
  t: Dict["island"],
  seconds: number,
  progress: number,
): ShellSpec[] {
  const notch = mode === "notch";
  const height = notch ? NOTCH_H : CAP.syntheticNotchHeight;
  const radius = notch ? notchRound : PILL;
  const orb = C.notchRightOrbDiameter;
  const wing = C.dualFlushLeftWingWidth;
  const orbOffset = NOTCH_W / 2 + C.notchRightOrbGap + orb / 2;
  const art = <Artwork size={M.compactArtworkSide} />;
  const eq = <Eq />;
  const wingEq = <span className="it-eq-end">{eq}</span>;
  const mediaWing = (
    <>
      {art}
      <span className="it-flex" />
      {wingEq}
    </>
  );
  const tip = (left: ReactNode, right: ReactNode, wing?: number): ShellSpec => ({
    key: "a",
    width: "hug",
    height,
    radius,
    offsetX: 0,
    row: <WingTip mode={mode} left={left} right={right} wing={wing} />,
  });
  /** 展开态通知大面板（下载完成 / 本机电量）：程序展开，不依赖悬停；内容最小宽 300、高 52。 */
  const noticePanel = (top: number, inset: number, content: ReactNode): ShellSpec => ({
    key: "a",
    width: "hug",
    height: top + N.contentHeight + inset,
    radius: notch ? notchRound : `${CAP.cornerRadiusFloor}px`,
    offsetX: 0,
    expanded: true,
    row: (
      <div
        className="it-panel it-panel--notice"
        style={{ paddingTop: top, paddingRight: inset, paddingBottom: inset, paddingLeft: inset }}
      >
        {content}
      </div>
    ),
  });
  /** 胶囊态双翼：两颗独立胶囊（各 100 宽），中缝 dualWingCenterGap。 */
  const capsulePair = (leftWing: ReactNode, rightWing: ReactNode, leftWidth: number, rightWidth: number): ShellSpec[] => {
    const [left, right] = stackOffsets([leftWidth, rightWidth], CAP.dualWingCenterGap);
    return [
      {
        key: "a",
        width: leftWidth,
        height,
        radius: PILL,
        offsetX: left,
        row: <Slot left={leftWing} padLeft={C.contentHorizontal} padRight={C.wingTipNotchSideGap} />,
      },
      {
        key: "b",
        width: rightWidth,
        height,
        radius: PILL,
        offsetX: right,
        row: <Slot left={rightWing} padLeft={C.contentHorizontal} padRight={C.wingTipNotchSideGap} />,
      },
    ];
  };
  // 间距 8pt 的簇（App 侧 iconLabelSpacing / trailingClusterSpacing / standbyClusterSpacing）。
  const wide = (children: ReactNode) => <span className="it-cluster">{children}</span>;

  switch (island) {
    case "idle":
      return [
        { key: "a", width: notch ? NOTCH_W : M.compactArtworkSide * 2, height, radius, offsetX: 0, hidden: true, row: null },
      ];

    case "tip":
      return [
        tip(
          <span className="it-device" style={{ width: PERIPHERAL_ICON_SIDE, height: PERIPHERAL_ICON_SIDE }}>
            <IconMouse size={16} />
          </span>,
          <Ring
            frame={PERIPHERAL_RING_SIZE}
            diameter={PERIPHERAL_RING_DIAMETER + PERIPHERAL_RING_LINE}
            line={PERIPHERAL_RING_LINE}
            pct={12}
            color={RED}
          />,
          N.peripheralWingWidth,
        ),
      ];

    case "copied":
      return [{ key: "a", width: orb, height: orb, radius: PILL, offsetX: notch ? orbOffset : 0, row: <Orb /> }];

    case "dual":
      if (notch) {
        return [
          {
            key: "a",
            width: wing + NOTCH_W,
            height,
            radius: flushOrbRound,
            offsetX: -wing / 2,
            row: <DualRow left={mediaWing} right={null} wing={wing} />,
          },
          { key: "b", width: orb, height: orb, radius: PILL, offsetX: orbOffset, row: <Orb /> },
        ];
      }
      return capsulePair(mediaWing, <Orb />, wing, orb);

    case "media":
      if (!hovered) return [tip(art, eq)];
      return [
        {
          key: "a",
          width: notch ? M.contentWidth + C.contentHorizontal * 2 : M.contentWidth + CAP.expandedContentInset * 2,
          height: notch
            ? NOTCH_H - ART_OVERHANG + M.notchTitleTopGap + PANEL_CONTENT_H + M.bottomInset
            : CAP.expandedContentInset * 2 + PANEL_CONTENT_H,
          radius: notch ? notchRound : `${CAP.cornerRadiusFloor}px`,
          offsetX: 0,
          expanded: true,
          row: <MediaPanel mode={mode} seconds={seconds} />,
        },
      ];

    case "focusMedia": {
      const focusWing = (
        <>
          <IconHourglass size={15} className="it-icon--info" />
          <span className="it-text it-num">01:29</span>
          <span className="it-flex" />
          <i className="it-dot it-dot--quiet" />
        </>
      );
      if (notch) {
        return [
          {
            key: "a",
            width: wing * 2 + NOTCH_W,
            height,
            radius: flushRound,
            offsetX: 0,
            row: <DualRow left={focusWing} right={mediaWing} wing={wing} />,
          },
        ];
      }
      return capsulePair(focusWing, mediaWing, wing, wing);
    }

    case "focus":
      return [{ key: "a", width: "hug", height, radius, offsetX: 0, row: <FocusRow mode={mode} hovered={hovered} seconds={seconds} /> }];

    case "downloadProgress":
      return [
        tip(
          wide(
            <>
              <span className="it-dl-icon" style={{ width: DL.iconSide, height: DL.iconSide }}>
                <IconDownload size={13} />
              </span>
              <span className="it-text">{t.downloading}</span>
            </>,
          ),
          wide(
            <>
              <span className="it-bar-slot" style={{ width: DL.progressBarSlotWidth }}>
                <span
                  className="it-bar"
                  style={{ width: DL.progressBarSlotWidth * DL.progressBarScale, height: DL.progressBarHeight * DL.progressBarScale }}
                >
                  <i style={{ width: `${progress}%` }} />
                </span>
              </span>
              {/* 按「100」占位，百分比进位时岛宽不跳 */}
              <span className="it-percent it-text it-num">
                <span className="it-percent__ghost">100</span>
                <span className="it-percent__value">{progress}</span>
              </span>
            </>,
          ),
        ),
      ];

    case "downloadDone":
      return [
        noticePanel(
          notch ? N.topInsetNotch : N.topInsetCapsule,
          C.contentHorizontal,
          <div className="it-notice">
            <span className="it-dl-thumb">
              <IconDoc size={22} />
            </span>
            <div className="it-notice__meta">
              <span className="it-notice__title">Report.pdf</span>
              <span className="it-notice__sub">{`1 MB · ${t.folder}`}</span>
            </div>
            <span className="it-flex" style={{ minWidth: 16 }} />
            <span className="it-dl-check">
              <IconCheckRing size={46} />
            </span>
          </div>,
        ),
      ];

    case "meeting": {
      const countdown = <span className="it-text it-text--countdown it-num">09:42</span>;
      if (!hovered) return [tip(<IconMeetingApp />, countdown)];
      return [tip(<Marquee text={t.meeting} />, <JoinWing>{t.join}</JoinWing>)];
    }

    case "screenCapture": {
      const keycap = <span className="it-keycap">Tab</span>;
      const modeLabel = (text: string, selected: boolean) =>
        hovered ? (
          <span className={`it-pill${selected ? " it-pill--active" : ""}`}>
            {text}
            {!selected && keycap}
          </span>
        ) : (
          <span className={`it-text${selected ? "" : " it-text--dim"}`}>{text}</span>
        );
      return [tip(modeLabel(t.screenshot, !toggled), modeLabel(t.longScreenshot, toggled))];
    }

    case "screenRecord": {
      const elapsed = <span className="it-text it-text--record it-num">{clock(5 + seconds)}</span>;
      if (!hovered) return [tip(<i className="it-dot" />, elapsed)];
      return [
        tip(
          <>
            <i className="it-dot" />
            {elapsed}
          </>,
          <span className="it-pill it-pill--sm it-pill--active">{t.stop}</span>,
        ),
      ];
    }

    case "colorPick":
      return [
        tip(
          <>
            <span className="it-pick-icon">
              <IconEyedropper size={12} />
              <i className="it-pick-dot" />
            </span>
            <span className="it-text it-text--pick">{t.pickColor}</span>
          </>,
          <span className="it-pill it-pill--pick">
            <span className="it-pill__esc">⎋</span>
            {t.cancel}
          </span>,
        ),
      ];

    case "battery":
      return [
        noticePanel(
          notch ? N.topInsetNotch : CAP.expandedContentInset,
          notch ? C.contentHorizontal : CAP.expandedContentInset,
          <div className="it-notice">
            <div className="it-notice__meta">
              <span className="it-notice__title">{t.batteryLowTitle}</span>
              <span className="it-notice__sub">{t.batteryLowSubtitle}</span>
            </div>
            <span className="it-flex" style={{ minWidth: 16 }} />
            <MacBatteryGlyph pct={12} />
          </div>,
        ),
      ];

    case "memory": {
      const icon = (
        <span className="it-mem-icon">
          <IconMemory size={15.75} />
        </span>
      );
      const percent = <span className="it-text it-text--mem it-num">96%</span>;
      if (!hovered) return [tip(icon, percent)];
      return [
        tip(
          wide(
            <>
              <span className="it-mem-btn it-mem-btn--ghost">
                <IconBellSlash size={12} />
              </span>
              {icon}
            </>,
          ),
          wide(
            <>
              {percent}
              <span className="it-mem-btn it-mem-btn--solid">
                <IconChart size={12} />
              </span>
            </>,
          ),
        ),
      ];
    }

    case "network":
      return [
        tip(
          <span className="it-net-left">
            <span className="it-net-icon">
              <IconWifi size={15} />
            </span>
            <span className="it-text">AirNet</span>
          </span>,
          <>
            <span className="it-text it-text--net it-num">18ms</span>
            <span className="it-net-dot" />
          </>,
        ),
      ];
  }
}

function Shell({
  spec,
  step,
  lang,
  instant,
}: {
  spec: ShellSpec;
  step: string;
  lang: string;
  instant: boolean;
}) {
  const rowRef = useRef<HTMLDivElement>(null);
  const [measured, setMeasured] = useState<{ width: number; ox: number } | null>(null);
  const hugging = spec.width === "hug";

  useLayoutEffect(() => {
    if (!hugging) return;
    const row = rowRef.current;
    if (!row) return;
    const update = () => {
      const sides = row.firstElementChild?.querySelectorAll<HTMLElement>(":scope > .it-side");
      const spacer = row.firstElementChild?.querySelector(":scope > .it-notch");
      // 刘海态：中空对准硬件刘海，左右内容各留翼侧间距；胶囊态无中空，整颗居中。
      const ox = spacer && sides?.length === 2 ? (sides[1].offsetWidth - sides[0].offsetWidth) / 2 : 0;
      const width = row.offsetWidth;
      setMeasured((prev) => (prev && prev.width === width && prev.ox === ox ? prev : { width, ox }));
    };
    update();
    // 岛内文案宽度会随计时 / 语言变化，量到变化后壳宽跟着过渡。
    const observer = new ResizeObserver(update);
    observer.observe(row);
    row.querySelectorAll(".it-side").forEach((side) => observer.observe(side));
    return () => observer.disconnect();
  }, [hugging, step, lang]);

  const width = hugging ? measured?.width : (spec.width as number);
  const style = {
    width,
    height: spec.height,
    borderRadius: spec.radius,
    "--ox": `${spec.offsetX + (hugging ? (measured?.ox ?? 0) : 0)}px`,
  } as CSSProperties;

  return (
    <div
      className="island-shell"
      style={style}
      data-hidden={spec.hidden ? "true" : undefined}
      data-expanded={spec.expanded ? "true" : undefined}
      data-first={hugging && !measured ? "true" : undefined}
    >
      {spec.row && (
        <div
          className={`island-content${spec.expanded ? " island-content--panel" : ""}${hugging ? " island-content--hug" : ""}`}
          key={step}
          data-instant={instant ? "true" : undefined}
          ref={rowRef}
        >
          {spec.row}
        </div>
      )}
    </div>
  );
}

export function IslandDemo(props: Props) {
  const { dict, lang } = useI18n();
  const seconds = useSeconds();
  const progress = useDownloadProgress(props.island === "downloadProgress");
  const shells = buildShells(props, dict.island, seconds, progress);
  const wasExpanded = useRef(props.island === "media" && props.hovered);
  // 收起时内容直出，不做淡入（与实岛一致）。
  const instant = wasExpanded.current && !(props.island === "media" && props.hovered);
  useEffect(() => {
    wasExpanded.current = props.island === "media" && props.hovered;
  }, [props.island, props.hovered]);
  const step = `${props.island}-${props.hovered ? 1 : 0}-${props.toggled ? 1 : 0}`;

  return (
    <div className={`island-layer island-layer--${props.mode}`} aria-hidden="true">
      {shells.map((spec) => (
        <Shell key={spec.key} spec={spec} step={step} lang={lang} instant={instant} />
      ))}
    </div>
  );
}
