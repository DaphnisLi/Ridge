/** 宣传页演示序列：与真岛形态对齐（tip → 双翼 → 音乐待命 → 展开 → 收起）。 */
export type IslandSceneId =
  | "idle"
  | "tipBattery"
  | "tipCopied"
  | "dualMediaTip"
  | "mediaCompact"
  | "mediaExpanded"
  | "dualMediaFocus";

export type IslandScene = {
  id: IslandSceneId;
  durationMs: number;
  caption: string;
  title: string;
};

export const DEMO_PLAYLIST: IslandScene[] = [
  {
    id: "idle",
    durationMs: 1200,
    title: "待命",
    caption: "有刘海时贴合硬件；无刘海时安静收起。",
  },
  {
    id: "tipBattery",
    durationMs: 2800,
    title: "瞬时提示",
    caption: "外设低电等 D 档 tip，约三秒自动收起。",
  },
  {
    id: "tipCopied",
    durationMs: 2200,
    title: "已复制",
    caption: "刘海右侧圆形微岛；胶囊态同款确认。",
  },
  {
    id: "dualMediaTip",
    durationMs: 3000,
    title: "双翼",
    caption: "左侧媒体、右侧提示，同岛并排。",
  },
  {
    id: "mediaCompact",
    durationMs: 2400,
    title: "正在播放",
    caption: "封面与动态音柱，贴顶待命。",
  },
  {
    id: "mediaExpanded",
    durationMs: 3400,
    title: "展开面板",
    caption: "悬停展开进度与控制，离开收起。",
  },
  {
    id: "mediaCompact",
    durationMs: 1600,
    title: "收起",
    caption: "同一套缓动，从面板回到待命条。",
  },
  {
    id: "dualMediaFocus",
    durationMs: 3200,
    title: "音乐 + 专注",
    caption: "左媒体右计时，档位并排。",
  },
];

export function sceneMeta(id: IslandSceneId): Pick<IslandScene, "title" | "caption"> {
  const hit = DEMO_PLAYLIST.find((s) => s.id === id);
  return hit ?? { title: "", caption: "" };
}
