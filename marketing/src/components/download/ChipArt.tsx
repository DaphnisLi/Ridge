/** 芯片示意图：自绘 SVG，跟随主题（深浅色下都有层次）。 */

const PINS = [26, 39.6, 53.2, 66.8, 80.4, 94];

function Pins() {
  return (
    <g className="chip-art__pins">
      {PINS.map((p) => (
        <g key={p}>
          <rect x={p - 3} y={5} width={6} height={11} rx={2} />
          <rect x={p - 3} y={104} width={6} height={11} rx={2} />
          <rect x={5} y={p - 3} width={11} height={6} rx={2} />
          <rect x={104} y={p - 3} width={11} height={6} rx={2} />
        </g>
      ))}
    </g>
  );
}

/** Apple 芯片：深色封装 + 深色晶片，M 系列字样。 */
function AppleChip() {
  return (
    <svg className="chip-art" viewBox="0 0 120 120" aria-hidden="true">
      <defs>
        <linearGradient id="chip-apple-pkg" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#3b3e46" />
          <stop offset="1" stopColor="#17181c" />
        </linearGradient>
        <linearGradient id="chip-apple-die" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#2a2c33" />
          <stop offset="1" stopColor="#0f1013" />
        </linearGradient>
      </defs>
      <Pins />
      <rect x="14" y="14" width="92" height="92" rx="22" fill="url(#chip-apple-pkg)" />
      <rect x="14.5" y="14.5" width="91" height="91" rx="21.5" fill="none" stroke="#fff" strokeOpacity="0.16" />
      <rect x="32" y="32" width="56" height="56" rx="14" fill="url(#chip-apple-die)" />
      <rect x="32.5" y="32.5" width="55" height="55" rx="13.5" fill="none" stroke="#fff" strokeOpacity="0.1" />
      <text x="60" y="66" textAnchor="middle" className="chip-art__mark">
        M
      </text>
      <text x="60" y="78.5" textAnchor="middle" className="chip-art__sub">
        SERIES
      </text>
    </svg>
  );
}

/** 英特尔芯片：深色封装 + 银色散热顶盖，Intel 字样。 */
function IntelChip() {
  return (
    <svg className="chip-art" viewBox="0 0 120 120" aria-hidden="true">
      <defs>
        <linearGradient id="chip-intel-pkg" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#3b3e46" />
          <stop offset="1" stopColor="#17181c" />
        </linearGradient>
        <linearGradient id="chip-intel-lid" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#f4f5f8" />
          <stop offset="1" stopColor="#b4bac5" />
        </linearGradient>
      </defs>
      <Pins />
      <rect x="14" y="14" width="92" height="92" rx="22" fill="url(#chip-intel-pkg)" />
      <rect x="14.5" y="14.5" width="91" height="91" rx="21.5" fill="none" stroke="#fff" strokeOpacity="0.16" />
      <rect x="28" y="28" width="64" height="64" rx="10" fill="url(#chip-intel-lid)" />
      <rect x="28.5" y="28.5" width="63" height="63" rx="9.5" fill="none" stroke="#000" strokeOpacity="0.14" />
      <circle cx="37" cy="37" r="2" fill="#000" fillOpacity="0.28" />
      <text x="60" y="66" textAnchor="middle" className="chip-art__word">
        Intel
      </text>
    </svg>
  );
}

export function ChipArt({ kind }: { kind: "apple" | "intel" }) {
  return kind === "apple" ? <AppleChip /> : <IntelChip />;
}
