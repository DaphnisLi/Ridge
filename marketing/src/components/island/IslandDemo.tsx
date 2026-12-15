import { useEffect, useLayoutEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import type { SceneId } from "../../demo/scenes";
import { useI18n } from "../../i18n";
import type { Dict } from "../../i18n/types";
import tokens from "../../styles/tokens.generated.json";
import {
  Artwork,
  IconArrowRight,
  IconBackward,
  IconCalendar,
  IconCheckCircle,
  IconClipboardCheck,
  IconClock,
  IconDownload,
  IconEyedropper,
  IconForward,
  IconHourglass,
  IconMouse,
  IconNoEntry,
  IconPause,
  IconPlaylist,
  IconRoute,
  IconStop,
  IconVideo,
} from "./icons";
import "./island.css";

export type IslandMode = "notch" | "capsule";

type Props = {
  mode: IslandMode;
  scene: SceneId;
  /** 会议场景的第二步：指针在岛上，右翼变成入会按钮。 */
  hovered: boolean;
  /** 截屏场景的第二步：已切到长截屏。 */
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

const NOTCH_W = G.notchWidth;
const NOTCH_H = G.notchHeight;
/** 硬件刘海自身的下圆角（机身素材的刘海轮廓）。 */
const HARDWARE_NOTCH_RADIUS = 10;
const PILL = "999px";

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

function Ring({ pct, size, line, color }: { pct: number; size: number; line: number; color: string }) {
  const radius = (size - line) / 2;
  const circumference = 2 * Math.PI * radius;
  return (
    <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} className="it-ring" aria-hidden="true">
      <circle cx={size / 2} cy={size / 2} r={radius} fill="none" stroke="rgba(255,255,255,0.2)" strokeWidth={line} />
      <circle
        cx={size / 2}
        cy={size / 2}
        r={radius}
        fill="none"
        stroke={color}
        strokeWidth={line}
        strokeLinecap="round"
        strokeDasharray={`${(circumference * pct) / 100} ${circumference}`}
        transform={`rotate(-90 ${size / 2} ${size / 2})`}
      />
    </svg>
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
function WingTip({ mode, left, right }: { mode: IslandMode; left: ReactNode; right: ReactNode }) {
  return (
    <div className={`it-row it-row--tip it-row--${mode}`}>
      <div className="it-side">{left}</div>
      {mode === "notch" && <i className="it-notch" style={{ width: NOTCH_W }} />}
      <div className="it-side">{right}</div>
    </div>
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
      <IconClipboardCheck size={18} />
    </span>
  );
}

function MediaPanel({ mode, seconds }: { mode: IslandMode; seconds: number }) {
  const notch = mode === "notch";
  const inset = notch ? C.contentHorizontal : CAP.expandedContentInset;
  const top = notch ? NOTCH_H - ART_OVERHANG + M.notchTitleTopGap : CAP.expandedContentInset;
  const bottom = notch ? M.bottomInset : CAP.expandedContentInset;
  // 封面右缘距刘海左缘 notchSideGap；不够放时退回内容内边距。
  const panelWidth = notch ? M.contentWidth + C.contentHorizontal * 2 : M.contentWidth + CAP.expandedContentInset * 2;
  const artLeft = notch
    ? Math.max(inset, (panelWidth - NOTCH_W) / 2 - M.notchSideGap - M.artworkSide)
    : inset;
  const elapsed = 84 + seconds;
  const duration = 192;
  return (
    <div
      className="it-panel"
      style={{ paddingTop: top, paddingRight: inset, paddingBottom: bottom, paddingLeft: artLeft }}
    >
      <div className="it-panel__head" style={{ height: M.artworkSide, marginBottom: M.stackSpacing }}>
        <Artwork size={M.artworkSide} />
        <div className="it-meta" style={{ height: M.titleArtistBlockHeight }}>
          <span className="it-title">Solstice</span>
          <span className="it-artist">Aurora Vale</span>
        </div>
        <span className="it-flex" />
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
        <span className="it-btn it-btn--ghost" style={{ width: M.cornerControlDiameter, height: M.cornerControlDiameter }}>
          <IconPlaylist size={18} />
        </span>
        <span className="it-btn it-btn--ghost" style={{ width: M.skipDiameter, height: M.skipDiameter }}>
          <IconBackward size={22} />
        </span>
        <span className="it-btn it-btn--solid" style={{ width: M.transportDiameter, height: M.transportDiameter }}>
          <IconPause size={26} />
        </span>
        <span className="it-btn it-btn--ghost" style={{ width: M.skipDiameter, height: M.skipDiameter }}>
          <IconForward size={22} />
        </span>
        <span className="it-btn it-btn--ghost" style={{ width: M.cornerControlDiameter, height: M.cornerControlDiameter }}>
          <IconRoute size={18} />
        </span>
      </div>
    </div>
  );
}

function buildShells({ mode, scene, hovered, toggled }: Props, t: Dict["island"], seconds: number): ShellSpec[] {
  const notch = mode === "notch";
  const height = notch ? NOTCH_H : CAP.syntheticNotchHeight;
  const radius = notch ? notchRound : PILL;
  const orb = C.notchRightOrbDiameter;
  const wing = C.dualFlushLeftWingWidth;
  const orbOffset = NOTCH_W / 2 + C.notchRightOrbGap + orb / 2;
  const art = <Artwork size={M.compactArtworkSide} />;
  const eq = <Eq />;
  const tip = (left: ReactNode, right: ReactNode): ShellSpec => ({
    key: "a",
    width: "hug",
    height,
    radius,
    offsetX: 0,
    row: (
      <WingTip mode={mode} left={left} right={right} />
    ),
  });

  switch (scene) {
    case "idle":
      return [
        { key: "a", width: notch ? NOTCH_W : M.compactArtworkSide * 2, height, radius, offsetX: 0, hidden: true, row: null },
      ];

    case "tip":
      return [
        tip(
          <>
            <IconMouse size={15} />
            <span className="it-text">{t.device}</span>
          </>,
          <>
            <span className="it-text it-num">12%</span>
            <Ring pct={12} size={16} line={2.2} color="#ff453a" />
          </>
        ),
      ];

    case "copied":
      return [{ key: "a", width: orb, height: orb, radius: PILL, offsetX: notch ? orbOffset : 0, row: <Orb /> }];

    case "dual": {
      const mediaWing = (
        <>
          {art}
          <span className="it-flex" />
          {eq}
        </>
      );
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
      const [left, right] = stackOffsets([wing, orb], CAP.dualWingCenterGap);
      return [
        {
          key: "a",
          width: wing,
          height,
          radius: PILL,
          offsetX: left,
          row: (
            <Slot
              left={mediaWing}
              padLeft={C.contentHorizontal}
              padRight={C.wingTipNotchSideGap}
            />
          ),
        },
        { key: "b", width: orb, height: orb, radius: PILL, offsetX: right, row: <Orb /> },
      ];
    }

    case "mediaStandby":
      return [tip(art, eq)];

    case "mediaExpanded":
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
          <IconHourglass size={15} />
          <span className="it-text it-num">01:29</span>
          <span className="it-flex" />
          <i className="it-dot it-dot--quiet" />
        </>
      );
      const mediaWing = (
        <>
          {art}
          <span className="it-flex" />
          {eq}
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
      const [left, right] = stackOffsets([wing, wing], CAP.dualWingCenterGap);
      return [
        {
          key: "a",
          width: wing,
          height,
          radius: PILL,
          offsetX: left,
          row: <Slot left={focusWing} padLeft={C.contentHorizontal} padRight={C.wingTipNotchSideGap} />,
        },
        {
          key: "b",
          width: wing,
          height,
          radius: PILL,
          offsetX: right,
          row: <Slot left={mediaWing} padLeft={C.contentHorizontal} padRight={C.wingTipNotchSideGap} />,
        },
      ];
    }

    case "focus":
      return [
        tip(
          <>
            <span className="it-focus-ring" style={{ width: S.progressRingDiameter, height: S.progressRingDiameter }}>
              <Ring pct={78} size={S.progressRingDiameter} line={S.progressRingLineWidth} color="#ffffff" />
              <IconHourglass size={10} />
            </span>
            <span className="it-text it-text--time it-mono">{clock(25 * 60 - 1 - seconds)}</span>
          </>,
          <>
            <span className="it-pill it-pill--chip it-pill--active">+5m</span>
            <span className="it-stop" style={{ width: S.visualDiameter, height: S.visualDiameter }}>
              <IconStop size={S.symbolPointSize} />
            </span>
          </>
        ),
      ];

    case "downloadProgress": {
      const percent = Math.min(98, 60 + seconds * 2);
      return [
        tip(
          <>
            <IconDownload size={DL.iconSide} />
            <span className="it-text">{t.downloading}</span>
          </>,
          <>
            <span className="it-bar-slot" style={{ width: DL.progressBarSlotWidth }}>
              <span
                className="it-bar"
                style={{ width: DL.progressBarSlotWidth * DL.progressBarScale, height: DL.progressBarHeight * DL.progressBarScale }}
              >
                <i style={{ width: `${percent}%` }} />
              </span>
            </span>
            {/* 按「100」占位，百分比进位时岛宽不跳 */}
            <span className="it-percent it-text it-num">
              <span className="it-percent__ghost">100</span>
              <span className="it-percent__value">{percent}</span>
            </span>
          </>
        ),
      ];
    }

    case "downloadDone":
      return [
        tip(
          <>
            <IconCheckCircle size={DL.iconSide} />
            <span className="it-text">{t.downloaded}</span>
          </>,
          <span className="it-open">
            {t.open}
            <span className="it-keycap it-keycap--green">⌘O</span>
          </span>
        ),
      ];

    case "meeting":
      return [
        hovered
          ? tip(
              <>
                <IconVideo size={15} />
                <span className="it-text it-num">09:42</span>
              </>,
              <span className="it-join">
                {t.join}
                <IconArrowRight size={10} />
              </span>
            )
          : tip(
              <>
                <IconCalendar size={15} />
                <IconClock size={15} />
              </>,
              <span className="it-text it-num">09:42</span>
            ),
      ];

    case "screenCapture": {
      const shortcut = <span className="it-keycap">Tab</span>;
      const screenshot = <span className={`it-pill${toggled ? "" : " it-pill--active"}`}>{t.screenshot}</span>;
      const scrolling = <span className={`it-pill${toggled ? " it-pill--active" : ""}`}>{t.longScreenshot}</span>;
      return [
        tip(
          screenshot,
          <>
            {scrolling}
            {shortcut}
          </>
        ),
      ];
    }

    case "screenRecord":
      return [
        tip(
          <>
            <i className="it-dot" />
            <span className="it-text it-num">{clock(5 + seconds)}</span>
          </>,
          <span className="it-pill it-pill--sm it-pill--active">{t.stop}</span>
        ),
      ];

    case "colorPick":
      return [
        tip(
          <>
            <IconEyedropper size={15} />
            <span className="it-text">{t.pickColor}</span>
          </>,
          <span className="it-pill it-pill--sm it-pill--active">
            <IconNoEntry size={11} />
            <span className="it-keycap">Esc</span>
            {t.cancel}
          </span>
        ),
      ];
  }
}

function Shell({
  spec,
  scene,
  step,
  lang,
  instant,
}: {
  spec: ShellSpec;
  scene: SceneId;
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
  }, [hugging, scene, step, lang]);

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
          className={`island-content${spec.expanded ? " island-content--panel" : ""}`}
          key={`${scene}-${step}`}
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
  const shells = buildShells(props, dict.island, seconds);
  const previous = useRef<SceneId>(props.scene);
  // 收起时内容直出，不做淡入（与实岛一致）。
  const instant = previous.current === "mediaExpanded" && props.scene !== "mediaExpanded";
  useEffect(() => {
    previous.current = props.scene;
  }, [props.scene]);
  const step = props.hovered || props.toggled ? "1" : "0";

  return (
    <div className={`island-layer island-layer--${props.mode}`} aria-hidden="true">
      {shells.map((spec) => (
        <Shell key={spec.key} spec={spec} scene={props.scene} step={step} lang={lang} instant={instant} />
      ))}
    </div>
  );
}
