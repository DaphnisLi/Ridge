import type { DeskWindow, IslandState, PointerSpot } from "../../demo/scenes";
import { DeviceFrame } from "./DeviceFrame";

type Props = {
  island: IslandState;
  hovered: boolean;
  toggled: boolean;
  pointer: PointerSpot;
  clickSeq: number;
  window: DeskWindow;
  playing: boolean;
  label: string;
};

/** 带刘海的笔记本屏幕：桌面逻辑分辨率 1512 × 988。 */
export function MacBook(props: Props) {
  return <DeviceFrame mode="notch" deskHeight={988} className="device--macbook" {...props} />;
}
