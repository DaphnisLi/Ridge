import { useCallback, useEffect, useRef, useState } from "react";
import { SCENES, type Scene, type SceneId } from "../demo/scenes";

export type DemoState = {
  scene: Scene;
  index: number;
  /** 场景内的第二步：指针在岛上（会议入会）。 */
  hovered: boolean;
  /** 场景内的第二步：已切到对侧模式（截屏 ↔ 长截屏）。 */
  toggled: boolean;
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

/** 循环播放演示序列；可暂停、可跳到指定场景。 */
export function useDemoScene(): DemoState {
  const [index, setIndex] = useState(() => initialFromURL().index);
  const [paused, setPaused] = useState(() => initialFromURL().paused);
  const [step, setStep] = useState(0);
  const scene = SCENES[index];
  const indexRef = useRef(index);
  indexRef.current = index;

  useEffect(() => {
    setStep(0);
  }, [index]);

  useEffect(() => {
    if (paused) return;
    const timers: number[] = [];
    if (scene.hoverAtMs !== undefined) {
      timers.push(window.setTimeout(() => setStep(1), scene.hoverAtMs));
    }
    if (scene.toggleAtMs !== undefined) {
      timers.push(window.setTimeout(() => setStep(1), scene.toggleAtMs));
    }
    timers.push(
      window.setTimeout(() => {
        setIndex((i) => (i + 1) % SCENES.length);
      }, scene.ms)
    );
    return () => timers.forEach((timer) => window.clearTimeout(timer));
  }, [index, paused, scene]);

  const select = useCallback((id: SceneId) => {
    const next = SCENES.findIndex((scene) => scene.id === id);
    if (next >= 0) setIndex(next);
  }, []);

  const toggle = useCallback(() => setPaused((value) => !value), []);

  return {
    scene,
    index,
    hovered: scene.hoverAtMs !== undefined && step >= 1,
    toggled: scene.toggleAtMs !== undefined && step >= 1,
    paused,
    select,
    toggle,
  };
}
