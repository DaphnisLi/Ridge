import { useLayoutEffect, useRef } from "react";
import type { IslandSceneId } from "../../demo/scenes";
import { IslandDemo } from "../island/IslandDemo";

type Props = {
  mode: "notch" | "capsule";
  scene: IslandSceneId;
  /** 近景时放大菜单栏与岛，更接近 Droppy film 卡 */
  closeup?: boolean;
};

const DESK_W = 1512;
const CLOSEUP_W = 1100;

/** 逻辑桌面：1512×982，整页缩进挖孔，岛令牌按真机 pt 渲染。 */
export function DesktopScreen({ mode, scene, closeup = false }: Props) {
  const scalerRef = useRef<HTMLDivElement>(null);
  const logicalRef = useRef<HTMLDivElement>(null);

  useLayoutEffect(() => {
    const scaler = scalerRef.current;
    const logical = logicalRef.current;
    if (!scaler || !logical) return;

    const apply = () => {
      const w = scaler.clientWidth || 1;
      const base = closeup ? CLOSEUP_W : DESK_W;
      logical.style.transform = `scale(${w / base})`;
    };

    apply();
    const ro = new ResizeObserver(apply);
    ro.observe(scaler);
    return () => ro.disconnect();
  }, [closeup]);

  return (
    <div
      ref={scalerRef}
      className={`desktop-scaler${closeup ? " desktop-scaler--closeup" : ""}`}
    >
      <div ref={logicalRef} className="desktop-logical">
        <div className="desktop__wallpaper" aria-hidden />
        <div className="desktop__menubar" aria-hidden>
          <div className="desktop__menubar-left">
            <span className="desktop__apple"></span>
            <span>访达</span>
            <span>文件</span>
            <span>编辑</span>
            <span>显示</span>
          </div>
          <div className="desktop__menubar-right">
            <span className="desktop__wifi" />
            <span>100%</span>
            <span>周二 20:17</span>
          </div>
        </div>
        {mode === "notch" ? <div className="hardware-notch" aria-hidden /> : null}
        <IslandDemo mode={mode} scene={scene} />
        {!closeup ? (
          <div className="desktop__dock" aria-hidden>
            <i />
            <i />
            <i />
            <i />
            <i />
          </div>
        ) : null}
      </div>
    </div>
  );
}
