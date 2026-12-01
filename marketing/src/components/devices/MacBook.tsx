import type { CSSProperties } from "react";
import type { IslandSceneId } from "../../demo/scenes";
import { DesktopScreen } from "./DesktopScreen";
import "./devices.css";

type Props = {
  scene: IslandSceneId;
  finish?: "silver" | "space-black";
};

const MBP_SCREEN: CSSProperties = {
  ["--sx" as string]: "8.2705%",
  ["--sy" as string]: "0.8867%",
  ["--sw" as string]: "83.4119%",
  ["--sh" as string]: "92.4441%",
};

/** 真机框叠在屏幕内容上：百分比对齐 mbp16-frame 挖孔。 */
export function MacBook({ scene, finish = "space-black" }: Props) {
  const frame =
    finish === "space-black" ? "/devices/mbp16-space-black.png" : "/devices/mbp16-frame.png";

  return (
    <figure className="fx-mac fx-mac--mbp" style={MBP_SCREEN}>
      <div className="fx-mac__screen">
        <DesktopScreen mode="notch" scene={scene} />
      </div>
      <img className="fx-mac__frame" src={frame} alt="" width={2122} height={1297} decoding="async" />
    </figure>
  );
}

/** 顶部近景：只露刘海一带，逼近 Droppy filmrow 观感。 */
export function MacBookCloseup({ scene }: { scene: IslandSceneId }) {
  return (
    <figure className="notch-closeup">
      <div className="notch-closeup__stage">
        <DesktopScreen mode="notch" scene={scene} closeup />
      </div>
    </figure>
  );
}
