import { useEffect, useState, type CSSProperties } from "react";
import { POINTER_SPOTS } from "../../demo/layout";
import type { PointerSpot } from "../../demo/scenes";

/** 演示指针：按落点移动；从隐藏变为可见时直接出现在新落点；点击时按下并扩散一圈波纹。 */
export function Pointer({ spot, clickSeq }: { spot: PointerSpot; clickSeq: number }) {
  const pos = spot === "none" ? null : POINTER_SPOTS[spot];
  const [shown, setShown] = useState(false);
  const [generation, setGeneration] = useState(0);
  if (!!pos !== shown) {
    setShown(!!pos);
    if (pos) setGeneration((value) => value + 1);
  }
  const [seenClick, setSeenClick] = useState(clickSeq);
  const [clicking, setClicking] = useState(false);
  useEffect(() => {
    if (clickSeq === seenClick) return;
    setSeenClick(clickSeq);
    setClicking(true);
    const timer = window.setTimeout(() => setClicking(false), 600);
    return () => window.clearTimeout(timer);
  }, [clickSeq, seenClick]);

  const style = { "--x": `${pos?.x ?? 0}px`, "--y": `${pos?.y ?? 0}px` } as CSSProperties;
  return (
    <div className={`ptr${pos ? "" : " ptr--hidden"}${clicking ? " is-clicking" : ""}`} aria-hidden="true">
      <div className="ptr__pos" key={generation} style={style}>
        <i className="ptr__ring" />
        <span className="ptr__arrow">
          <svg viewBox="0 0 20 24">
            <path
              d="M2.2 1.8v17.1l4.6-4.2 3 6.7 2.9-1.3-3-6.6h6.3Z"
              fill="#111"
              stroke="#fff"
              strokeWidth="1.5"
              strokeLinejoin="round"
            />
          </svg>
        </span>
      </div>
    </div>
  );
}
