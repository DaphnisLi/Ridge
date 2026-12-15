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

/** 没有刘海的外接显示器：桌面逻辑分辨率 1512 × 990。 */
export function ExternalDisplay(props: Props) {
  return <DeviceFrame mode="capsule" deskHeight={990} className="device--display" {...props} />;
}
