import { useLayoutEffect, useRef, useState, type CSSProperties } from "react";
import { DESK_W } from "../../demo/layout";
import type { DeskWindow, IslandState, PointerSpot } from "../../demo/scenes";
import { IslandDemo, type IslandMode } from "../island/IslandDemo";
import { DesktopScreen } from "./DesktopScreen";
import { Pointer } from "./Pointer";
import "./devices.css";

/** 演示用刘海（逻辑 pt）：真实的 14 英寸 MacBook Pro 是 172 × 32。 */
const NOTCH_W = 172;
const NOTCH_H = 32;

type Props = {
  mode: IslandMode;
  /** 屏幕逻辑高度（pt）。 */
  deskHeight: number;
  label: string;
  className?: string;
  island: IslandState;
  hovered: boolean;
  toggled: boolean;
  pointer: PointerSpot;
  clickSeq: number;
  window: DeskWindow;
  playing: boolean;
};

/**
 * 只展示屏幕：外框是带圆角的屏幕本身，桌面层与岛层都画在同一个圆角矩形里，四角不会溢出。
 * 指针落到岛上时，整块屏幕以岛为中心轻微放大并压暗四周，把焦点聚到岛上。
 */
export function DeviceFrame({ mode, deskHeight, label, className = "", ...demo }: Props) {
  const frameRef = useRef<HTMLDivElement>(null);
  const [scale, setScale] = useState(0);

  useLayoutEffect(() => {
    const el = frameRef.current;
    if (!el) return;
    const update = () => {
      const width = el.clientWidth;
      if (width > 0) setScale(width / DESK_W);
    };
    update();
    const observer = new ResizeObserver(update);
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  const scaled: CSSProperties = { width: DESK_W, height: deskHeight, transform: `scale(${scale})` };

  return (
    <figure
      className={`device ${className}`.trim()}
      role="img"
      aria-label={label}
      style={{ "--k": scale } as CSSProperties}
    >
      <div
        className="device__screen"
        ref={frameRef}
        data-focus={demo.hovered || undefined}
        style={{ aspectRatio: `${DESK_W} / ${deskHeight}` }}
      >
        <div className="device__zoom">
          <div className="device__layer device__layer--desktop">
            <DesktopScreen
              mode={mode}
              width={DESK_W}
              height={deskHeight}
              scale={scale}
              window={demo.window}
              playing={demo.playing}
            />
          </div>
          <div className="device__dim" />
          <div className="device__layer device__layer--overlay">
            <div className="device__scale" style={scaled}>
              {mode === "notch" && <div className="hw-notch" style={{ width: NOTCH_W, height: NOTCH_H }} />}
              <IslandDemo mode={mode} island={demo.island} hovered={demo.hovered} toggled={demo.toggled} />
              <Pointer spot={demo.pointer} clickSeq={demo.clickSeq} />
              <div className="desk__glare" />
            </div>
          </div>
        </div>
      </div>
    </figure>
  );
}
