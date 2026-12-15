import { useEffect, useRef } from "react";
import { SCENES } from "../demo/scenes";
import type { DemoState } from "../hooks/useDemoScene";
import { useI18n } from "../i18n";
import type { Dict } from "../i18n/types";
import { ExternalDisplay } from "./devices/ExternalDisplay";
import { MacBook } from "./devices/MacBook";
import type { IslandMode } from "./island/IslandDemo";

export type DemoView = "full" | "zoom";

type Props = {
  id: string;
  mode: IslandMode;
  copy: Dict["demo"]["notch"];
  demo: DemoState;
  view: DemoView;
  onView: (view: DemoView) => void;
};

function ToggleIcon({ paused }: { paused: boolean }) {
  return paused ? (
    <svg viewBox="0 0 16 16" width="14" height="14" fill="currentColor" aria-hidden="true">
      <path d="M4.5 2.6v10.8a.6.6 0 0 0 .9.5l8.4-5.4a.6.6 0 0 0 0-1L5.4 2.1a.6.6 0 0 0-.9.5Z" />
    </svg>
  ) : (
    <svg viewBox="0 0 16 16" width="14" height="14" fill="currentColor" aria-hidden="true">
      <rect x="3.4" y="2.4" width="3.2" height="11.2" rx="1" />
      <rect x="9.4" y="2.4" width="3.2" height="11.2" rx="1" />
    </svg>
  );
}

/** 演示区：一块真实的屏幕 + 当前场景说明 + 场景切换 / 播放控制 / 景别切换。 */
export function DemoSection({ id, mode, copy, demo, view, onView }: Props) {
  const { dict } = useI18n();
  const rowRef = useRef<HTMLDivElement>(null);
  const activeRef = useRef<HTMLButtonElement>(null);
  const scene = dict.scenes[demo.scene.id];
  const deviceProps = {
    island: demo.island,
    hovered: demo.hovered,
    toggled: demo.toggled,
    pointer: demo.pointer,
    clickSeq: demo.clickSeq,
    window: demo.window,
    playing: demo.playing,
    label: mode === "notch" ? dict.a11y.stageNotch : dict.a11y.stageCapsule,
  };

  // 场景自动轮播时，让当前场景的按钮留在横向可视区内（只动横向，不滚页面）。
  useEffect(() => {
    const row = rowRef.current;
    const chip = activeRef.current;
    if (!row || !chip || row.scrollWidth <= row.clientWidth) return;
    row.scrollTo({
      left: chip.offsetLeft - row.clientWidth / 2 + chip.clientWidth / 2,
      behavior: "smooth",
    });
  }, [demo.scene.id]);

  return (
    <section className={`section section--demo section--${mode}`} id={id}>
      <div className="section__head wrap">
        <p className="eyebrow">{copy.eyebrow}</p>
        <h2>{copy.title}</h2>
        <p className="section__body">{copy.body}</p>
      </div>

      <div className="wrap wrap--wide">
        <div className={`stage stage--${mode} stage--${view}`}>
          <div className="stage__crop">
            {mode === "notch" ? <MacBook {...deviceProps} /> : <ExternalDisplay {...deviceProps} />}
          </div>
        </div>

        <div className="player">
          <div className="player__caption" aria-live="polite">
            <h3 className="player__title">{scene.title}</h3>
            <p className="player__text">{mode === "notch" ? scene.notch : scene.capsule}</p>
          </div>
          <div className="player__controls">
            <button
              type="button"
              className="player__toggle"
              onClick={demo.toggle}
              aria-label={demo.paused ? dict.a11y.play : dict.a11y.pause}
            >
              <ToggleIcon paused={demo.paused} />
            </button>
            <div className="player__scenes" role="group" aria-label={dict.a11y.scenes} ref={rowRef}>
              {SCENES.map((item) => (
                <button
                  type="button"
                  key={item.id}
                  className="chip"
                  aria-pressed={item.id === demo.scene.id}
                  onClick={() => demo.select(item.id)}
                  ref={item.id === demo.scene.id ? activeRef : undefined}
                >
                  {dict.scenes[item.id].title}
                </button>
              ))}
            </div>
            <div className="segmented" role="group">
              <button type="button" aria-pressed={view === "full"} onClick={() => onView("full")}>
                {dict.demo.viewFull}
              </button>
              <button type="button" aria-pressed={view === "zoom"} onClick={() => onView("zoom")}>
                {dict.demo.viewZoom}
              </button>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
