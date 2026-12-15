import { useLayoutEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import type { SceneId } from "../../demo/scenes";
import tokens from "../../styles/tokens.generated.json";
import { IslandDemo, type IslandMode } from "../island/IslandDemo";
import { DesktopScreen } from "./DesktopScreen";
import "./devices.css";

/** 两种设备共用同一逻辑宽度，岛的相对大小才有可比性。 */
export const DESK_W = 1512;

type Props = {
  mode: IslandMode;
  /** 机身素材。 */
  art: string;
  /** 机身素材宽高比。 */
  aspect: number;
  /** 屏幕挖孔相对机身素材的位置与大小（百分比，量自素材）。 */
  screen: { left: number; top: number; width: number; height: number };
  /** 屏幕的逻辑高度（pt）。 */
  deskHeight: number;
  label: string;
  className: string;
  scene: SceneId;
  hovered: boolean;
  toggled: boolean;
  children?: ReactNode;
};

export function DeviceFrame({
  mode,
  art,
  aspect,
  screen,
  deskHeight,
  label,
  className,
  scene,
  hovered,
  toggled,
  children,
}: Props) {
  const frameRef = useRef<HTMLDivElement>(null);
  const [scale, setScale] = useState(1);

  useLayoutEffect(() => {
    const frame = frameRef.current;
    if (!frame) return;
    const update = () => setScale(((frame.clientWidth * screen.width) / 100 / DESK_W));
    update();
    const observer = new ResizeObserver(update);
    observer.observe(frame);
    return () => observer.disconnect();
  }, [screen.width]);

  const rect: CSSProperties = {
    left: `${screen.left}%`,
    top: `${screen.top}%`,
    width: `${screen.width}%`,
    height: `${screen.height}%`,
  };
  const scaled: CSSProperties = {
    width: DESK_W,
    height: deskHeight,
    transform: `scale(${scale})`,
  };

  return (
    <figure className={`device ${className}`} role="img" aria-label={label}>
      <div className="device__frame" ref={frameRef} style={{ aspectRatio: aspect }}>
        {/* 桌面在机身素材之下：素材的屏框与圆角把桌面裁成屏幕形状 */}
        <div className="device__layer device__layer--desktop" style={rect}>
          <DesktopScreen mode={mode} width={DESK_W} height={deskHeight} scale={scale} />
        </div>
        <img className="device__art" src={art} alt="" draggable={false} />
        {/* 硬件刘海、岛与屏幕反光在机身素材之上 */}
        <div className="device__layer device__layer--overlay" style={rect}>
          <div className="device__scale" style={scaled}>
            {mode === "notch" && (
              <div
                className="hw-notch"
                style={{ width: tokens.geometry.notchWidth, height: tokens.geometry.notchHeight }}
              />
            )}
            <IslandDemo mode={mode} scene={scene} hovered={hovered} toggled={toggled} />
            <div className="desk__glare" />
          </div>
        </div>
      </div>
      {children}
    </figure>
  );
}
