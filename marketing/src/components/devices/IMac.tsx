import type { CSSProperties } from "react";
import type { IslandSceneId } from "../../demo/scenes";
import { DesktopScreen } from "./DesktopScreen";
import "./devices.css";

type Props = {
  scene: IslandSceneId;
};

const STUDIO_SCREEN: CSSProperties = {
  ["--sx" as string]: "3.4375%",
  ["--sy" as string]: "3.6%",
  ["--sw" as string]: "93.125%",
  ["--sh" as string]: "78%",
};

/** Studio Display / iMac 类无刘海屏：胶囊岛。 */
export function IMac({ scene }: Props) {
  return (
    <figure className="fx-mac fx-mac--studio" style={STUDIO_SCREEN}>
      <div className="fx-mac__screen fx-mac__screen--studio">
        <DesktopScreen mode="capsule" scene={scene} />
      </div>
      <img
        className="fx-mac__frame"
        src="/devices/studio-frame.png"
        alt=""
        width={1400}
        height={1100}
        decoding="async"
      />
    </figure>
  );
}
