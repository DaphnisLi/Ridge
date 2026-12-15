/** 宣传页演示序列：两种形态共用同一份场景表，标题与说明走 i18n 字典。 */
export type SceneId =
  | "idle"
  | "tip"
  | "copied"
  | "dual"
  | "mediaStandby"
  | "mediaExpanded"
  | "focusMedia"
  | "focus"
  | "downloadProgress"
  | "downloadDone"
  | "meeting"
  | "screenCapture"
  | "screenRecord"
  | "colorPick";

export type Scene = {
  id: SceneId;
  /** 场景停留时长（毫秒）。 */
  ms: number;
  /** 进入场景后多久切到「指针在岛上」的样子（会议入会）；不写则不切换。 */
  hoverAtMs?: number;
  /** 进入场景后多久切到对侧模式（截屏 ↔ 长截屏）；不写则不切换。 */
  toggleAtMs?: number;
};

export const SCENES: Scene[] = [
  { id: "idle", ms: 1800 },
  { id: "tip", ms: 2800 },
  { id: "copied", ms: 2400 },
  { id: "dual", ms: 3000 },
  { id: "mediaStandby", ms: 2600 },
  { id: "mediaExpanded", ms: 3800 },
  { id: "focusMedia", ms: 3000 },
  { id: "focus", ms: 3000 },
  { id: "downloadProgress", ms: 2800 },
  { id: "downloadDone", ms: 2800 },
  { id: "meeting", ms: 3600, hoverAtMs: 1700 },
  { id: "screenCapture", ms: 3600, toggleAtMs: 1700 },
  { id: "screenRecord", ms: 3000 },
  { id: "colorPick", ms: 2800 },
];

export const SCENE_IDS: SceneId[] = SCENES.map((scene) => scene.id);
