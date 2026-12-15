#!/usr/bin/env node
/**
 * 从 Ridge Swift 源码抽出岛壳 / 动效 / 媒体令牌 → CSS 变量 + JSON。
 *
 * 稳健性（App 源码并发改动时构建不能中断）：
 *   1. 源文件读不到 → 记一条警告，该文件内的令牌沿用上一次生成的 JSON 值；
 *   2. 单个令牌解析不到 → 记一条警告，沿用上一次值，再回退到内置默认值；
 *   3. 任何情况下都写出 tokens.generated.css / .json，退出码恒为 0。
 *
 * App 改 LockedInvariants / IslandChrome / IslandMotion / NotchGeometry / Media* / Download* 后跑 `npm run sync:tokens`。
 */
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(__dirname, "../..");
const outCss = path.resolve(__dirname, "../src/styles/tokens.generated.css");
const outJson = path.resolve(__dirname, "../src/styles/tokens.generated.json");

const warnings = [];
function warn(message) {
  warnings.push(message);
}

function readSafe(rel) {
  try {
    return fs.readFileSync(path.join(root, rel), "utf8");
  } catch (error) {
    warn(`读不到 ${rel}（${error.code ?? error.message}），该文件内的令牌沿用上次生成值`);
    return null;
  }
}

function readPrev() {
  try {
    return JSON.parse(fs.readFileSync(outJson, "utf8"));
  } catch {
    return {};
  }
}

const prev = readPrev();

/** 在若干源文件里按顺序找 `name: CGFloat = 12.5`（或无类型标注的 `name = 12.5`）。 */
function pick(sources, name) {
  const typed = new RegExp(
    `\\b${name}\\s*:\\s*(?:CGFloat|Double|TimeInterval|Int)\\s*=\\s*(-?\\d+(?:\\.\\d+)?)`
  );
  for (const src of sources) {
    if (!src) continue;
    const match = src.match(typed);
    if (match) return Number(match[1]);
  }
  const bare = new RegExp(`\\b${name}\\s*=\\s*(-?\\d+(?:\\.\\d+)?)\\b`);
  for (const src of sources) {
    if (!src) continue;
    const match = src.match(bare);
    if (match) return Number(match[1]);
  }
  return null;
}

function pickList(sources, name) {
  const pattern = new RegExp(`\\b${name}\\s*:\\s*\\[[A-Za-z]+\\]\\s*=\\s*\\[([^\\]]+)\\]`);
  for (const src of sources) {
    if (!src) continue;
    const match = src.match(pattern);
    if (!match) continue;
    const values = match[1]
      .split(",")
      .map((item) => Number(item.trim()))
      .filter((value) => Number.isFinite(value));
    if (values.length) return values;
  }
  return null;
}

function fromPrev(group, key) {
  const value = prev?.[group]?.[key];
  return typeof value === "number" && Number.isFinite(value) ? value : null;
}

/**
 * 取令牌：源码 → 上次生成值 → 内置默认。
 * @param {string} group JSON 分组名
 * @param {string} name Swift 符号名
 * @param {number} fallback 内置默认值（与上一次发布时的 App 数值一致）
 * @param {(string|null)[]} sources 候选源文件内容
 * @param {string} [key] JSON 里的键名，缺省与符号同名
 */
function token(group, name, fallback, sources, key = name) {
  const fromSource = pick(sources, name);
  if (fromSource !== null) return fromSource;
  const previous = fromPrev(group, key);
  if (previous !== null) {
    warn(`${group}.${key} 未在源码中解析到，沿用上次生成值 ${previous}`);
    return previous;
  }
  warn(`${group}.${key} 未在源码中解析到，使用内置默认值 ${fallback}`);
  return fallback;
}

function list(group, name, fallback, sources, key = name) {
  const fromSource = pickList(sources, name);
  if (fromSource) return fromSource;
  const previous = prev?.[group]?.[key];
  if (Array.isArray(previous) && previous.length) {
    warn(`${group}.${key} 未在源码中解析到，沿用上次生成值`);
    return previous;
  }
  warn(`${group}.${key} 未在源码中解析到，使用内置默认值`);
  return fallback;
}

// —— 源文件 ——
const locked = readSafe("Ridge/Invariants/LockedInvariants.swift");
const chrome = readSafe("Ridge/Island/IslandChrome.swift");
const flush = readSafe("Ridge/Island/IslandFlushWingStyle.swift");
const capsule = readSafe("Ridge/Island/IslandCapsulePresentation.swift");
const notch = readSafe("Ridge/Island/NotchGeometry.swift");
const standbyControl = readSafe("Ridge/Island/IslandStandbyControlChrome.swift");
const mediaSize = readSafe("Ridge/Media/MediaIslandCardView.swift");
const mediaExpanded = readSafe("Ridge/Media/MediaExpandedMetrics.swift");
const mediaCompact = readSafe("Ridge/Media/MediaCompactStandbyMetrics.swift");
const equalizer = readSafe("Ridge/Media/MediaRhythmEqualizerMetrics.swift");
const download = readSafe("Ridge/DownloadComplete/DownloadCompactStandbyView.swift");
const capture = readSafe("Ridge/Capture/ScreenCaptureTipIslandView.swift");
const focus = readSafe("Ridge/FocusTimer/FocusTimerIslandViews.swift");
const settings = readSafe("Ridge/Settings/IslandSettings.swift");
const meeting = readSafe("Ridge/Meeting/MeetingIslandCardView.swift");
const marquee = readSafe("Ridge/Island/IslandCompactTitleMarquee.swift");

/** IslandChrome.noticeTopInset(notchHeight:) —— 展开态通知大面板顶距（源码是函数，这里按同一公式算）。 */
const noticeTopInset = (notchHeight) => Math.max(Math.max(16, notchHeight + 6), (notchHeight * 0.5 + 4) * 2);

const tokens = {
  theme: {
    // IslandTheme.midnight — 实岛经典黑
    fill: "#000000",
    title: "rgba(255,255,255,0.9)",
    secondary: "rgba(255,255,255,0.4)",
    icon: "rgba(255,255,255,0.85)",
    accentFill: "rgba(255,255,255,0.92)",
    accentForeground: "rgba(0,0,0,0.85)",
  },
  chrome: {
    contentHorizontal: token("chrome", "contentHorizontal", 7, [locked]),
    dualFlushLeftWingWidth: token("chrome", "dualFlushLeftWingWidth", 100, [locked]),
    notchRightOrbDiameter: token("chrome", "notchRightOrbDiameter", 32, [locked]),
    notchRightOrbGap: token("chrome", "notchRightOrbGap", 2, [locked]),
    wingTipNotchSideGap: token("chrome", "wingTipNotchSideGap", 2, [chrome]),
    capsuleWingTipCenterGap: token("chrome", "capsuleWingTipCenterGap", 32, [chrome]),
    outerBottomRadius: token("chrome", "outerBottomRadius", 14, [flush]),
    iconLabelSpacing: token("chrome", "iconLabelSpacing", 8, [flush]),
  },
  capsule: {
    topGap: token("capsule", "topGap", 4, [locked]),
    dualWingCenterGap: token("capsule", "dualWingCenterGap", 2, [locked]),
    syntheticNotchHeight: token("capsule", "syntheticNotchHeight", 36, [locked]),
    expandedContentInset: token("capsule", "expandedContentInset", 16, [capsule]),
    cornerRadiusFloor: token("capsule", "cornerRadiusFloor", 28, [capsule]),
  },
  geometry: {
    // 典型刘海参考值；真机刘海尺寸来自屏幕，站点里的硬件刘海按机身素材绘制。
    notchWidth: 172,
    notchHeight: 32,
    bottomCornerRadius: token("geometry", "bottomCornerRadius", 18, [settings]),
  },
  standby: {
    focusTimerStandbyClusterSpacing: token("standby", "focusTimerStandbyClusterSpacing", 8, [notch]),
    focusTimerStandbyChipHorizontalPadding: token("standby", "focusTimerStandbyChipHorizontalPadding", 10, [notch]),
    visualDiameter: token("standby", "visualDiameter", 26, [standbyControl]),
    symbolPointSize: token("standby", "symbolPointSize", 9, [standbyControl]),
    progressRingDiameter: token("standby", "progressRingDiameter", 22, [focus]),
    progressRingLineWidth: token("standby", "progressRingLineWidth", 2.5, [focus]),
  },
  motion: {
    expandDurationAt1x: token("motion", "expandDurationAt1x", 0.45, [locked]),
    collapseDurationAt1x: token("motion", "collapseDurationAt1x", 0.3, [locked]),
    morphResponseAt1x: token("motion", "morphResponseAt1x", 0.7, [locked]),
    morphDamping: token("motion", "morphDamping", 1.0, [locked]),
    contentFadeAt1x: token("motion", "contentFadeAt1x", 0.32, [locked]),
    expandWidthCurveX1: token("motion", "expandWidthCurveX1", 0.2, [locked]),
    expandWidthCurveY1: token("motion", "expandWidthCurveY1", 0.9, [locked]),
    expandWidthCurveX2: token("motion", "expandWidthCurveX2", 0.32, [locked]),
    expandWidthCurveY2: token("motion", "expandWidthCurveY2", 1.08, [locked]),
    expandHeightCurveX1: token("motion", "expandHeightCurveX1", 0.4, [locked]),
    expandHeightCurveY1: token("motion", "expandHeightCurveY1", 0.0, [locked]),
    expandHeightCurveX2: token("motion", "expandHeightCurveX2", 0.2, [locked]),
    expandHeightCurveY2: token("motion", "expandHeightCurveY2", 1.0, [locked]),
  },
  media: {
    contentWidth: token("media", "contentWidth", 300, [mediaSize]),
    bottomInset: token("media", "bottomInset", 2, [mediaSize]),
    artworkSide: token("media", "artworkSide", 52, [mediaExpanded]),
    compactArtworkSide: token("media", "artworkSide", 22, [mediaCompact], "compactArtworkSide"),
    titleArtistBlockHeight: token("media", "titleArtistBlockHeight", 30, [mediaExpanded]),
    notchSideGap: token("media", "notchSideGap", 8, [mediaExpanded]),
    notchTitleTopGap: token("media", "notchTitleTopGap", 3, [mediaExpanded]),
    stackSpacing: token("media", "stackSpacing", 6, [mediaExpanded]),
    progressToTransportSpacing: token("media", "progressToTransportSpacing", 0, [mediaExpanded]),
    progressTrackHeight: token("media", "progressTrackHeight", 10, [mediaExpanded]),
    progressHitHeight: token("media", "progressHitHeight", 14, [mediaExpanded]),
    progressTimeSpacing: token("media", "progressTimeSpacing", 8, [mediaExpanded]),
    transportDiameter: token("media", "transportDiameter", 64, [mediaExpanded]),
    skipDiameter: token("media", "skipDiameter", 50, [mediaExpanded]),
    cornerControlDiameter: token("media", "cornerControlDiameter", 42, [mediaExpanded]),
    transportClusterSpacing: token("media", "transportClusterSpacing", 8, [mediaExpanded]),
    titleFontSize: token("media", "titleFontSize", 13, [mediaExpanded]),
    artistFontSize: token("media", "artistFontSize", 11, [mediaExpanded]),
  },
  equalizer: {
    compactBarCount: token("equalizer", "compactBarCount", 5, [equalizer]),
    compactBarWidth: token("equalizer", "compactBarWidth", 1.8, [equalizer]),
    compactBarSpacing: token("equalizer", "compactBarSpacing", 1.8, [equalizer]),
    compactIdleHeight: token("equalizer", "compactIdleHeight", 5, [equalizer]),
    compactMaxHeight: token("equalizer", "compactMaxHeight", 14, [equalizer]),
    compactFrameHeight: token("equalizer", "compactFrameHeight", 14, [equalizer]),
    expandedBarCount: token("equalizer", "expandedBarCount", 7, [equalizer]),
    expandedBarWidth: token("equalizer", "expandedBarWidth", 2, [equalizer]),
    expandedBarSpacing: token("equalizer", "expandedBarSpacing", 2, [equalizer]),
    expandedIdleHeight: token("equalizer", "expandedIdleHeight", 7, [equalizer]),
    expandedMaxHeight: token("equalizer", "expandedMaxHeight", 22, [equalizer]),
    expandedFrameHeight: token("equalizer", "expandedFrameHeight", 22, [equalizer]),
    compactPlayingEnvelope: list("equalizer", "compactPlayingEnvelope", [0.35, 0.62, 1.0, 0.62, 0.35], [equalizer]),
    compactPeriods: list("equalizer", "compactPeriods", [0.72, 0.48, 0.4, 0.52, 0.68], [equalizer]),
    expandedPlayingEnvelope: list(
      "equalizer",
      "expandedPlayingEnvelope",
      [0.32, 0.52, 0.78, 1.0, 0.78, 0.52, 0.32],
      [equalizer]
    ),
    expandedPeriods: list("equalizer", "expandedPeriods", [0.72, 0.48, 0.9, 0.4, 0.85, 0.52, 0.68], [equalizer]),
  },
  download: {
    iconSide: token("download", "iconSide", 14, [download]),
    trailingClusterSpacing: token("download", "trailingClusterSpacing", 8, [download]),
    progressBarSlotWidth: token("download", "progressBarSlotWidth", 56, [download]),
    openBadgeHorizontalPadding: token("download", "openBadgeHorizontalPadding", 10, [download]),
    openBadgeShortcutHorizontalPadding: token("download", "openBadgeShortcutHorizontalPadding", 4, [download]),
    openBadgeSpacing: token("download", "openBadgeSpacing", 4, [download]),
    progressBarHeight: token("download", "progressBarHeight", 6, [download]),
    progressBarScale: token("download", "progressBarScale", 0.8, [download]),
  },
  capture: {
    pillActiveFill: token("capture", "pillActiveFill", 0.18, [capture]),
    tabKeycapForeground: token("capture", "tabKeycapForeground", 0.45, [capture]),
    tabKeycapFill: token("capture", "tabKeycapFill", 0.06, [capture]),
    tabKeycapStroke: token("capture", "tabKeycapStroke", 0.12, [capture]),
    tabKeycapRadius: token("capture", "tabKeycapRadius", 4, [capture]),
  },
  /** 展开态通知大面板（下载完成 / 本机电量）与外设低电翼宽。 */
  notice: {
    peripheralWingWidth: token("notice", "preparedPeripheralWingWidth", 44, [locked]),
    contentMinWidth: token("notice", "expandedNoticeMinContentWidth", 300, [chrome]),
    contentHeight: token("notice", "expandedNoticeContentHeight", 52, [chrome]),
    topInsetNotch: noticeTopInset(32),
    topInsetCapsule: noticeTopInset(36),
  },
  /** 展开态会议名轮播（IslandCompactTitleMarquee / MeetingIslandCardView.liveTitleCap）。 */
  marquee: {
    titleCap: token("marquee", "liveTitleCap", 96, [meeting]),
    speed: token("marquee", "speed", 28, [marquee]),
    gap: token("marquee", "gap", 28, [marquee]),
    holdSeconds: token("marquee", "holdSeconds", 1.4, [marquee]),
  },
};

tokens.notice.topInsetNotch = noticeTopInset(tokens.geometry.notchHeight);
tokens.notice.topInsetCapsule = noticeTopInset(tokens.capsule.syntheticNotchHeight);

const bezier = (x1, y1, x2, y2) => `cubic-bezier(${x1}, ${y1}, ${x2}, ${y2})`;
const ms = (seconds) => `${Math.round(seconds * 1000)}ms`;

const css = `/* AUTO-GENERATED by marketing/scripts/sync-tokens.mjs — do not edit */
:root {
  --ridge-fill: ${tokens.theme.fill};
  --ridge-title: ${tokens.theme.title};
  --ridge-secondary: ${tokens.theme.secondary};
  --ridge-icon: ${tokens.theme.icon};
  --ridge-accent-fill: ${tokens.theme.accentFill};
  --ridge-accent-fg: ${tokens.theme.accentForeground};

  --ridge-content-h: ${tokens.chrome.contentHorizontal}px;
  --ridge-dual-wing: ${tokens.chrome.dualFlushLeftWingWidth}px;
  --ridge-orb: ${tokens.chrome.notchRightOrbDiameter}px;
  --ridge-orb-gap: ${tokens.chrome.notchRightOrbGap}px;
  --ridge-wing-gap: ${tokens.chrome.wingTipNotchSideGap}px;
  --ridge-capsule-wing-gap: ${tokens.chrome.capsuleWingTipCenterGap}px;
  --ridge-flush-radius: ${tokens.chrome.outerBottomRadius}px;
  --ridge-flush-icon-gap: ${tokens.chrome.iconLabelSpacing}px;

  --ridge-capsule-top-gap: ${tokens.capsule.topGap}px;
  --ridge-capsule-gap: ${tokens.capsule.dualWingCenterGap}px;
  --ridge-capsule-h: ${tokens.capsule.syntheticNotchHeight}px;
  --ridge-capsule-inset: ${tokens.capsule.expandedContentInset}px;
  --ridge-capsule-radius: ${tokens.capsule.cornerRadiusFloor}px;

  --ridge-notch-w: ${tokens.geometry.notchWidth}px;
  --ridge-notch-h: ${tokens.geometry.notchHeight}px;
  --ridge-radius: ${tokens.geometry.bottomCornerRadius}px;

  --ridge-standby-gap: ${tokens.standby.focusTimerStandbyClusterSpacing}px;
  --ridge-chip-pad: ${tokens.standby.focusTimerStandbyChipHorizontalPadding}px;
  --ridge-control: ${tokens.standby.visualDiameter}px;
  --ridge-control-symbol: ${tokens.standby.symbolPointSize}px;
  --ridge-focus-ring: ${tokens.standby.progressRingDiameter}px;
  --ridge-focus-ring-line: ${tokens.standby.progressRingLineWidth}px;

  --ridge-expand-ms: ${ms(tokens.motion.expandDurationAt1x)};
  --ridge-collapse-ms: ${ms(tokens.motion.collapseDurationAt1x)};
  --ridge-morph-ms: ${ms(tokens.motion.morphResponseAt1x)};
  --ridge-fade-ms: ${ms(tokens.motion.contentFadeAt1x)};
  --ridge-expand-ease: ${bezier(
    tokens.motion.expandHeightCurveX1,
    tokens.motion.expandHeightCurveY1,
    tokens.motion.expandHeightCurveX2,
    tokens.motion.expandHeightCurveY2
  )};
  --ridge-width-ease: ${bezier(
    tokens.motion.expandWidthCurveX1,
    tokens.motion.expandWidthCurveY1,
    tokens.motion.expandWidthCurveX2,
    tokens.motion.expandWidthCurveY2
  )};
  --ridge-morph-ease: cubic-bezier(0.33, 1, 0.32, 1);

  --ridge-media-content-w: ${tokens.media.contentWidth}px;
  --ridge-media-bottom: ${tokens.media.bottomInset}px;
  --ridge-media-art: ${tokens.media.artworkSide}px;
  --ridge-media-art-compact: ${tokens.media.compactArtworkSide}px;
  --ridge-media-block-h: ${tokens.media.titleArtistBlockHeight}px;
  --ridge-media-notch-gap: ${tokens.media.notchSideGap}px;
  --ridge-media-title-gap: ${tokens.media.notchTitleTopGap}px;
  --ridge-media-stack: ${tokens.media.stackSpacing}px;
  --ridge-media-progress-gap: ${tokens.media.progressToTransportSpacing}px;
  --ridge-media-track-h: ${tokens.media.progressTrackHeight}px;
  --ridge-media-progress-h: ${tokens.media.progressHitHeight}px;
  --ridge-media-time-gap: ${tokens.media.progressTimeSpacing}px;
  --ridge-media-transport: ${tokens.media.transportDiameter}px;
  --ridge-media-skip: ${tokens.media.skipDiameter}px;
  --ridge-media-corner: ${tokens.media.cornerControlDiameter}px;
  --ridge-media-cluster: ${tokens.media.transportClusterSpacing}px;
  --ridge-media-title-size: ${tokens.media.titleFontSize}px;
  --ridge-media-artist-size: ${tokens.media.artistFontSize}px;

  --ridge-eq-compact-bar-w: ${tokens.equalizer.compactBarWidth}px;
  --ridge-eq-compact-gap: ${tokens.equalizer.compactBarSpacing}px;
  --ridge-eq-compact-h: ${tokens.equalizer.compactFrameHeight}px;
  --ridge-eq-expanded-bar-w: ${tokens.equalizer.expandedBarWidth}px;
  --ridge-eq-expanded-gap: ${tokens.equalizer.expandedBarSpacing}px;
  --ridge-eq-expanded-h: ${tokens.equalizer.expandedFrameHeight}px;

  --ridge-dl-icon: ${tokens.download.iconSide}px;
  --ridge-dl-gap: ${tokens.download.trailingClusterSpacing}px;
  --ridge-dl-slot: ${tokens.download.progressBarSlotWidth}px;
  --ridge-dl-bar-h: ${tokens.download.progressBarHeight * tokens.download.progressBarScale}px;
  --ridge-dl-badge-pad: ${tokens.download.openBadgeHorizontalPadding}px;
  --ridge-dl-badge-gap: ${tokens.download.openBadgeSpacing}px;
  --ridge-dl-chip-pad: ${tokens.download.openBadgeShortcutHorizontalPadding}px;

  --ridge-notice-wing: ${tokens.notice.peripheralWingWidth}px;
  --ridge-notice-min-w: ${tokens.notice.contentMinWidth}px;
  --ridge-notice-h: ${tokens.notice.contentHeight}px;
  --ridge-notice-top-notch: ${tokens.notice.topInsetNotch}px;
  --ridge-notice-top-capsule: ${tokens.notice.topInsetCapsule}px;

  --ridge-marquee-cap: ${tokens.marquee.titleCap}px;
  --ridge-marquee-gap: ${tokens.marquee.gap}px;
  --ridge-marquee-hold: ${tokens.marquee.holdSeconds}s;

  --ridge-pill-fill: ${tokens.capture.pillActiveFill};
  --ridge-keycap-fg: ${tokens.capture.tabKeycapForeground};
  --ridge-keycap-fill: ${tokens.capture.tabKeycapFill};
  --ridge-keycap-stroke: ${tokens.capture.tabKeycapStroke};
  --ridge-keycap-radius: ${tokens.capture.tabKeycapRadius}px;
}
`;

fs.mkdirSync(path.dirname(outCss), { recursive: true });
fs.writeFileSync(outCss, css);
fs.writeFileSync(outJson, JSON.stringify(tokens, null, 2) + "\n");

console.log(`synced tokens → ${path.relative(root, outCss)}`);
if (warnings.length) {
  for (const message of warnings) console.warn(`[sync-tokens] ${message}`);
}
