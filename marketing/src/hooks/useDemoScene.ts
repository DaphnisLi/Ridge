import { useCallback, useEffect, useMemo, useState } from "react";
import { SCENES, type Beat, type DeskWindow, type IslandState, type PointerSpot, type Scene, type SceneId } from "../demo/scenes";

export type DemoState = {
  scene: Scene;
  index: number;
  /** 岛上此刻展示的内容。 */
  island: IslandState;
  /** 指针在岛上：岛展开 / 露出按钮。 */
  hovered: boolean;
  /** 截屏：已按 Tab 切到长截屏。 */
  toggled: boolean;
  pointer: PointerSpot;
  /** 每次点击 +1，用来重播点击动效。 */
  clickSeq: number;
  window: DeskWindow;
  playing: boolean;
  paused: boolean;
  select: (id: SceneId) => void;
  toggle: () => void;
};

/** 初始场景与暂停状态：?scene=<id> 直接停在某场景，&pause=1 不轮播（分享 / 截图用）。 */
function initialFromURL(): { index: number; paused: boolean } {
  if (typeof window === "undefined") return { index: 0, paused: false };
  const params = new URLSearchParams(window.location.search);
  const found = params.get("scene") ? SCENES.findIndex((item) => item.id === params.get("scene")) : -1;
  return { index: found >= 0 ? found : 0, paused: params.get("pause") === "1" };
}

/** 把前 step + 1 拍依次叠起来，得到此刻的岛面 / 指针 / 桌面状态。 */
function fold(beats: Beat[], step: number) {
  const state = {
    island: "idle" as IslandState,
    pointer: "none" as PointerSpot,
    hovered: false,
    toggled: false,
    window: "finder" as DeskWindow,
    playing: false,
  };
  for (let i = 0; i <= step && i < beats.length; i++) {
    const beat = beats[i];
    if (beat.island) state.island = beat.island;
    if (beat.pointer) state.pointer = beat.pointer;
    if (beat.window) state.window = beat.window;
    if (beat.playing !== undefined) state.playing = beat.playing;
    if (beat.hover !== undefined) state.hovered = beat.hover;
    if (beat.toggle !== undefined) state.toggled = beat.toggle;
  }
  return state;
}

/** 循环播放演示序列；可暂停、可跳到指定场景。暂停时停在当前这一拍，恢复后从场景开头重播。 */
export function useDemoScene(): DemoState {
  const [index, setIndex] = useState(() => initialFromURL().index);
  const [paused, setPaused] = useState(() => initialFromURL().paused);
  const [step, setStep] = useState(0);
  const [clickSeq, setClickSeq] = useState(0);
  const scene = SCENES[index];

  useEffect(() => {
    if (paused) return;
    setStep(0);
    const timers = scene.beats.map((beat, i) =>
      i === 0
        ? null
        : window.setTimeout(() => {
            setStep(i);
            if (beat.click) setClickSeq((value) => value + 1);
          }, beat.atMs),
    );
    const advance = window.setTimeout(() => setIndex((i) => (i + 1) % SCENES.length), scene.ms);
    return () => {
      timers.forEach((timer) => timer !== null && window.clearTimeout(timer));
      window.clearTimeout(advance);
    };
  }, [index, paused, scene]);

  const state = useMemo(() => fold(scene.beats, step), [scene, step]);

  const select = useCallback((id: SceneId) => {
    const next = SCENES.findIndex((scene) => scene.id === id);
    if (next >= 0) setIndex(next);
  }, []);

  const toggle = useCallback(() => setPaused((value) => !value), []);

  return { scene, index, ...state, clickSeq, paused, select, toggle };
}
