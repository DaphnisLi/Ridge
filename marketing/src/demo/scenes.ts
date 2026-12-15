/** 宣传页演示序列：两种形态共用同一份场景表，标题与说明走 i18n 字典。 */

/** 岛上此刻展示的内容（对应 App 的岛面状态）。 */
export type IslandState =
  | "idle"
  | "tip"
  | "copied"
  | "dual"
  | "media"
  | "focusMedia"
  | "focus"
  | "downloadProgress"
  | "downloadDone"
  | "meeting"
  | "screenCapture"
  | "screenRecord"
  | "colorPick"
  | "battery"
  | "memory"
  | "network";

/** 指针停在哪里。 */
export type PointerSpot = "none" | "rest" | "play" | "island";

/** 桌面上前台窗口。 */
export type DeskWindow = "finder" | "music";

/** 场景里的一拍：到点后把对应状态切过去（没写的字段保持上一拍的值）。 */
export type Beat = {
  /** 进入场景后多少毫秒生效；第一拍必须是 0。 */
  atMs: number;
  island?: IslandState;
  pointer?: PointerSpot;
  /** 这一拍点击一次。 */
  click?: boolean;
  /** 指针落在岛上：岛展开 / 露出按钮，并把焦点聚到岛上。 */
  hover?: boolean;
  /** 截屏：已按 Tab 切到长截屏。 */
  toggle?: boolean;
  window?: DeskWindow;
  /** 音乐是否在播放。 */
  playing?: boolean;
};

export type SceneId =
  | "idle"
  | "music"
  | "copied"
  | "dual"
  | "focusMedia"
  | "focus"
  | "download"
  | "meeting"
  | "tip"
  | "battery"
  | "network"
  | "memory"
  | "screenCapture"
  | "screenRecord"
  | "colorPick";

export type Scene = {
  id: SceneId;
  /** 场景总时长（毫秒）。 */
  ms: number;
  beats: Beat[];
};

export const SCENES: Scene[] = [
  { id: "idle", ms: 1800, beats: [{ atMs: 0, island: "idle" }] },
  {
    // 音乐 App 窗口 → 点播放 → 音乐上岛（收起）→ 指针移到岛上 → 展开。
    id: "music",
    ms: 8800,
    beats: [
      { atMs: 0, island: "idle", pointer: "rest", window: "music", playing: false },
      { atMs: 1200, pointer: "play" },
      { atMs: 2000, click: true, playing: true, island: "media" },
      { atMs: 4400, pointer: "island", hover: true },
      { atMs: 8200, pointer: "rest", hover: false },
    ],
  },
  {
    // 复制 → 圆岛出现，约 1.4 秒后收起。
    id: "copied",
    ms: 2800,
    beats: [
      { atMs: 0, island: "idle" },
      { atMs: 700, island: "copied" },
      { atMs: 2100, island: "idle" },
    ],
  },
  {
    // 音乐播放中复制：左翼音乐 + 右侧圆岛；圆岛收起后回到音乐待命。
    id: "dual",
    ms: 3800,
    beats: [
      { atMs: 0, island: "media", window: "music", playing: true },
      { atMs: 900, island: "dual" },
      { atMs: 2500, island: "media" },
    ],
  },
  {
    // 音乐播放中开始专注计时：左翼计时、右翼音乐。
    id: "focusMedia",
    ms: 3800,
    beats: [
      { atMs: 0, island: "media", window: "music", playing: true },
      { atMs: 900, island: "focusMedia" },
    ],
  },
  {
    // 专注倒计时：收起只显示环与时长；指针移到岛上才出顺延与结束。
    id: "focus",
    ms: 4400,
    beats: [
      { atMs: 0, island: "focus" },
      { atMs: 1900, pointer: "island", hover: true },
    ],
  },
  {
    // 下载进行中 → 完成（展开态大面板：缩略图 · 文件名 · 对勾）。
    id: "download",
    ms: 6600,
    beats: [
      { atMs: 0, island: "downloadProgress" },
      { atMs: 2900, island: "downloadDone" },
    ],
  },
  {
    // 会前倒计时：收起只显示图标与倒计时；指针移到岛上展开会议名与入会。
    id: "meeting",
    ms: 4400,
    beats: [
      { atMs: 0, island: "meeting" },
      { atMs: 1900, pointer: "island", hover: true },
    ],
  },
  { id: "tip", ms: 3000, beats: [{ atMs: 0, island: "tip" }] },
  { id: "battery", ms: 3000, beats: [{ atMs: 0, island: "battery" }] },
  { id: "network", ms: 3000, beats: [{ atMs: 0, island: "network" }] },
  {
    // 内存压力：收起只显示图标与百分比；指针移到岛上出免打扰与进程树。
    id: "memory",
    ms: 4400,
    beats: [
      { atMs: 0, island: "memory" },
      { atMs: 1900, pointer: "island", hover: true },
    ],
  },
  {
    // 截屏引导：收起只有模式文案与 Tab 键帽；指针移到岛上变可点胶囊；按 Tab 切到长截屏。
    id: "screenCapture",
    ms: 5600,
    beats: [
      { atMs: 0, island: "screenCapture" },
      { atMs: 1700, pointer: "island", hover: true },
      { atMs: 3500, toggle: true },
    ],
  },
  {
    // 录屏：收起是红点与时长；指针移到岛上才出「结束」。
    id: "screenRecord",
    ms: 4400,
    beats: [
      { atMs: 0, island: "screenRecord" },
      { atMs: 1900, pointer: "island", hover: true },
    ],
  },
  { id: "colorPick", ms: 3000, beats: [{ atMs: 0, island: "colorPick" }] },
];

export const SCENE_IDS: SceneId[] = SCENES.map((scene) => scene.id);
