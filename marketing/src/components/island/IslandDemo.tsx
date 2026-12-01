import type { ReactNode } from "react";
import type { IslandSceneId } from "../../demo/scenes";
import "./island.css";

type Props = {
  mode: "notch" | "capsule";
  scene: IslandSceneId;
};

function Eq() {
  return (
    <div className="island-eq" aria-hidden>
      <span />
      <span />
      <span />
      <span />
    </div>
  );
}

function BatteryIcon() {
  return (
    <svg className="island-sf" viewBox="0 0 20 12" aria-hidden>
      <rect x="0.5" y="1.5" width="16" height="9" rx="2" fill="none" stroke="currentColor" strokeWidth="1.2" />
      <rect x="2.2" y="3.2" width="4.2" height="5.6" rx="0.8" fill="#34c759" />
      <path d="M17.2 4.2h1.4a.9.9 0 0 1 .9.9v1.8a.9.9 0 0 1-.9.9h-1.4" fill="currentColor" opacity="0.85" />
    </svg>
  );
}

function CheckIcon() {
  return (
    <svg className="island-sf island-sf--check" viewBox="0 0 18 18" aria-hidden>
      <circle cx="9" cy="9" r="9" fill="#34c759" />
      <path
        d="M5.2 9.2 7.7 11.6 12.8 6.4"
        fill="none"
        stroke="#04140a"
        strokeWidth="2"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

export function IslandDemo({ mode, scene }: Props) {
  const capsule = mode === "capsule";
  const shellBase = capsule ? "island-shell island-shell--capsule" : "island-shell island-shell--notch";

  let body: ReactNode = null;
  let shellClass = shellBase;
  let hidden = false;

  switch (scene) {
    case "idle":
      if (capsule) {
        hidden = true;
        shellClass = `${shellBase} island-shell--hidden`;
        body = null;
      } else {
        shellClass = `${shellBase} island-shell--idle-notch`;
        body = null;
      }
      break;
    case "tipBattery":
      shellClass = `${shellBase} island-shell--tip`;
      body = (
        <>
          <BatteryIcon />
          <span className="island-text">妙控键盘 · 18%</span>
        </>
      );
      break;
    case "tipCopied":
      shellClass = `${shellBase} island-shell--orb`;
      body = <CheckIcon />;
      break;
    case "dualMediaTip":
      shellClass = `${shellBase} island-shell--dual`;
      body = (
        <>
          <div className="island-wing island-wing--left">
            <div className="island-icon island-icon--art" />
            <Eq />
          </div>
          <div className="island-wing island-wing--right">
            <BatteryIcon />
            <span className="island-text">低电量</span>
          </div>
        </>
      );
      break;
    case "mediaCompact":
      shellClass = `${shellBase} island-shell--media`;
      body = (
        <>
          <div className="island-icon island-icon--art" />
          <div className="island-media-copy">
            <div className="island-text">想你就寫信</div>
          </div>
          <Eq />
        </>
      );
      break;
    case "mediaExpanded":
      shellClass = `${shellBase} island-shell--expanded`;
      body = (
        <div className="island-expanded">
          <div className="island-expanded__row">
            <div className="island-expanded__art" />
            <div className="island-expanded__meta">
              <div className="island-expanded__title">想你就寫信</div>
              <div className="island-expanded__artist">告五人</div>
            </div>
            <Eq />
          </div>
          <div className="island-expanded__progress">
            <i />
          </div>
          <div className="island-expanded__controls" aria-hidden>
            <span className="island-ctl">‹‹</span>
            <span className="island-ctl island-ctl--main">❚❚</span>
            <span className="island-ctl">››</span>
          </div>
        </div>
      );
      break;
    case "dualMediaFocus":
      shellClass = `${shellBase} island-shell--dual`;
      body = (
        <>
          <div className="island-wing island-wing--left">
            <div className="island-icon island-icon--art" />
            <Eq />
          </div>
          <div className="island-wing island-wing--right island-wing--focus">
            <span className="island-text island-text--mono">24:58</span>
            <span className="island-sub">专注</span>
          </div>
        </>
      );
      break;
  }

  const notchOrb = !capsule && scene === "tipCopied";

  return (
    <div
      className={[
        "island-layer",
        capsule ? "island-layer--capsule" : "",
        notchOrb ? "island-layer--notch-orb" : "",
      ]
        .filter(Boolean)
        .join(" ")}
      data-scene={scene}
      data-hidden={hidden || undefined}
    >
      <div className={shellClass}>{body}</div>
    </div>
  );
}
