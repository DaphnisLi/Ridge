import type { SceneId } from "../../demo/scenes";
import { DeviceFrame } from "./DeviceFrame";

/** 机身素材 3200×2500，屏幕挖孔 x 110..3090、y 90..2040（像素，量自素材）。 */
const SCREEN = { left: 3.4375, top: 3.6, width: 93.1563, height: 78.04 };

type Props = { scene: SceneId; hovered: boolean; toggled: boolean; label: string };

/** 没有刘海的外接显示器：胶囊态演示。 */
export function ExternalDisplay({ scene, hovered, toggled, label }: Props) {
  return (
    <DeviceFrame
      mode="capsule"
      art={`${import.meta.env.BASE_URL}devices/studio-frame.png`}
      aspect={3200 / 2500}
      screen={SCREEN}
      deskHeight={990}
      label={label}
      className="device--display"
      scene={scene}
      hovered={hovered}
      toggled={toggled}
    >
      <div className="display-stand" aria-hidden="true">
        <i className="display-stand__neck" />
        <i className="display-stand__foot" />
        <i className="display-stand__shadow" />
      </div>
    </DeviceFrame>
  );
}
