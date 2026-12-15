import type { SceneId } from "../../demo/scenes";
import { DeviceFrame } from "./DeviceFrame";

/** 机身素材 4244×2594，屏幕挖孔 x 351..3890、y 22..2334（像素，量自素材）。 */
const SCREEN = { left: 8.2705, top: 0.8481, width: 83.4119, height: 89.1673 };

type Props = { scene: SceneId; hovered: boolean; toggled: boolean; label: string };

export function MacBook({ scene, hovered, toggled, label }: Props) {
  return (
    <DeviceFrame
      mode="notch"
      art={`${import.meta.env.BASE_URL}devices/mbp16-space-black.png`}
      aspect={4244 / 2594}
      screen={SCREEN}
      deskHeight={988}
      label={label}
      className="device--macbook"
      scene={scene}
      hovered={hovered}
      toggled={toggled}
    >
      <div className="device__shadow" />
    </DeviceFrame>
  );
}
