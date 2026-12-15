import type { PointerSpot } from "./scenes";

/** 两种设备共用同一逻辑宽度，岛的相对大小才有可比性。 */
export const DESK_W = 1512;

/** 音乐 App 窗口（屏幕逻辑坐标 pt）：播放控件在工具栏正中，与 macOS 音乐一致。 */
export const MUSIC_WINDOW = { left: 296, top: 56, width: 920, height: 560, toolbar: 52 };

/** 指针落点（屏幕逻辑坐标 pt）；窗口 CSS 与这里共用同一组数值，避免两处漂移。 */
export const POINTER_SPOTS: Record<Exclude<PointerSpot, "none">, { x: number; y: number }> = {
  rest: { x: 940, y: 250 },
  play: { x: MUSIC_WINDOW.left + MUSIC_WINDOW.width / 2, y: MUSIC_WINDOW.top + MUSIC_WINDOW.toolbar / 2 },
  island: { x: DESK_W / 2, y: 20 },
};
