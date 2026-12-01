import { useEffect, useState } from "react";
import { DEMO_PLAYLIST, type IslandScene, type IslandSceneId } from "../demo/scenes";

export function useDemoScene(paused = false): IslandScene {
  const [index, setIndex] = useState(0);

  useEffect(() => {
    if (paused) return;
    const scene = DEMO_PLAYLIST[index];
    const timer = window.setTimeout(() => {
      setIndex((i) => (i + 1) % DEMO_PLAYLIST.length);
    }, scene.durationMs);
    return () => window.clearTimeout(timer);
  }, [index, paused]);

  return DEMO_PLAYLIST[index];
}

export function useDemoSceneId(paused = false): IslandSceneId {
  return useDemoScene(paused).id;
}
