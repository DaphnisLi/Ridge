/**
 * 从 /tmp/sf-symbols-extract/package/black/ 读取 SF Symbol SVG，
 * 翻转 y 轴（原始 SVG 用 transform='scale(1,-1) translate(0,-H)'），
 * 输出 ES module 形式的 React 组件到 _sf-generated.tsx。
 *
 * 运行:  node marketing/scripts/generate-fs-symbols.mjs
 */

import fs from 'node:fs';
import path from 'node:path';

const SVG_DIR = '/tmp/sf-symbols-extract/package/black';
const OUTPUT = path.resolve(
  '/Users/daphnis/project/Ridge/marketing/src/components/island/_sf-generated.tsx'
);

// 映射表：React 组件名 → SF Symbol 文件名（不含 .svg）
const SYMBOLS = [
  { component: 'IconHourglass', sf: 'hourglass' },
  { component: 'IconDownload', sf: 'arrow.down' },
  { component: 'IconStop', sf: 'square.fill' },
  { component: 'IconBellSlash', sf: 'bell.slash.fill' },
  { component: 'IconChart', sf: 'chart.bar.fill' },
  { component: 'IconCheck', sf: 'checkmark.circle.fill' },
  { component: 'IconDoc', sf: 'doc.fill' },
  { component: 'IconPlaylist', sf: 'list.bullet' },
  { component: 'IconBackward', sf: 'backward.end.fill' },
  { component: 'IconForward', sf: 'forward.end.fill' },
  { component: 'IconPauseBars', sf: 'pause.fill' },
  { component: 'IconPlay', sf: 'play.fill' },
  { component: 'IconRoute', sf: 'video.fill' },
  { component: 'IconWifi', sf: 'wifi' },
  { component: 'IconSearch', sf: 'magnifyingglass' },
  { component: 'IconChevron', sf: 'chevron.right' },
];

// SF Symbols 包中不存在的符号 —— 输出文件里注释标记
const MANUAL_ONLY = [
  { component: 'IconMouse', sf: 'computermouse' },
  { component: 'IconMemory', sf: 'memorychip.fill' },
  { component: 'IconApple', sf: 'apple.logo' },
  { component: 'IconCopied', sf: 'clipboard' },
  { component: 'IconLaptop', sf: 'laptopcomputer' },
  { component: 'IconEyedropper', sf: '(手写)' },
  { component: 'IconMeetingApp', sf: '(手写)' },
  { component: 'IconCheckRing', sf: '(手写)' },
];

/* ─────────────────────────── 工具函数 ─────────────────────────── */

function parseSize(str) {
  return parseFloat(String(str).replace('px', ''));
}

function getAttr(tag, name) {
  const re = new RegExp(`\\b${name}\\s*=\\s*['"]([^'"]*)['"]`);
  const m = tag.match(re);
  return m ? m[1] : null;
}

function hasAttr(tag, name) {
  return new RegExp(`\\b${name}\\s*=`).test(tag);
}

/**
 * 翻转 d 属性里所有的 y 坐标。
 * 命令处理：
 *   M/L/S/T/Q/C  → 成对的 (x, y)，y 翻转为 (H - y)
 *   H            → 只有 x，不动
 *   V            → 只有 y，翻转为 (H - y)
 *   A            → (rx ry rot large-arc sweep x y)，最后 x y 翻转，sweep 取反 (1 - sweep)
 *   Z            → 无参数
 *   小写命令（相对坐标）也支持：相对 y 也要翻符号 (-dy)
 */
function flipD(d, H) {
  // 切分：命令字母 或 数字（含科学计数法、负号、小数点）
  const tokens = d.match(/[mMlLHhVvCcSsQqTtAaZz]|[-+]?\d*\.?\d+(?:[eE][-+]?\d+)?/g);
  if (!tokens) return d;

  const out = [];
  let i = 0;

  while (i < tokens.length) {
    const tok = tokens[i];

    if (/[Zz]/.test(tok)) {
      out.push(tok);
      i++;
      continue;
    }

    // 根据命令类型决定参数个数与哪些是 y
    // 命令字符和是否"小写（相对）"
    const cmd = tok;
    const isLower = /[a-z]/.test(cmd);
    const upper = cmd.toUpperCase();

    /**
     * 消耗下一个数字（相对或绝对），绝对坐标做 H-y，相对坐标做 -y。
     * isY: true 表示这是 y 分量需要翻转；false 是 x 或其他参数原样。
     */
    function consume(isY) {
      const num = tokens[i++];
      const n = parseFloat(num);
      if (isY) {
        out.push(isLower ? formatNum(-n) : formatNum(H - n));
      } else {
        out.push(num);
      }
    }

    out.push(cmd);
    i++; // 跳过命令字母

    // 持续读取数字直到下一个命令
    while (i < tokens.length && !/[a-zA-Z]/.test(tokens[i])) {
      switch (upper) {
        case 'M': // 可多个 (x y) 对
        case 'L': // 可多个 (x y) 对
        case 'S': // 可多个 (x2 y2 x y) 对
        case 'T': // 可多个 (x y) 对
          consume(false); consume(true);
          break;
        case 'H': // 只有 x
          consume(false);
          break;
        case 'V': // 只有 y
          consume(true);
          break;
        case 'C': // (x1 y1 x2 y2 x y)
          consume(false); consume(true);
          consume(false); consume(true);
          consume(false); consume(true);
          break;
        case 'Q': // (x1 y1 x y)
          consume(false); consume(true);
          consume(false); consume(true);
          break;
        case 'A': {
          // (rx ry rot large-arc sweep x y) —— 共 7 个
          consume(false); // rx
          consume(false); // ry
          consume(false); // rotation
          consume(false); // large-arc-flag
          // sweep-flag 翻转方向要取反（只对绝对命令有意义，相对里 sweep 仍是 0/1）
          const sweep = parseInt(tokens[i++], 10);
          out.push(String(1 - sweep));
          consume(false); // x
          consume(true);  // y
          break;
        }
        default:
          // 不应到达；直接跳过
          i++;
      }
    }
  }

  return out.join(' ');
}

/** 精简输出，避免像 "56.396484375" 这种过长的小数。 */
function formatNum(n) {
  // SF Symbol 坐标一般精度到 1e-6 就够了
  const rounded = Math.round(n * 1e6) / 1e6;
  // 如果是整数去掉小数点
  return Number.isInteger(rounded) ? String(rounded) : String(rounded);
}

/* ─────────────────────────── 提取 SVG 内容 ─────────────────────────── */

function extractSVGInfo(text) {
  // 根 <svg> 上的 width / height
  const svgTag = text.match(/<svg\b[^>]*>/);
  if (!svgTag) throw new Error('找不到 <svg> 标签');
  const tag = svgTag[0];

  const widthAttr = getAttr(tag, 'width');
  const heightAttr = getAttr(tag, 'height');
  if (!widthAttr || !heightAttr) throw new Error('缺少 width/height 属性');

  const W = parseSize(widthAttr);
  const H = parseSize(heightAttr);

  // group 上的 fill-rule
  const groupMatch = text.match(/<g\b[^>]*>/);
  const fillRule = groupMatch ? getAttr(groupMatch[0], 'fill-rule') : null;

  // 所有 <path ...>
  const paths = [];
  const pathRegex = /<path\b([^>]*?)(?:\/>|>\s*<\/path>)/g;
  let m;
  while ((m = pathRegex.exec(text)) !== null) {
    const attrs = m[1];
    const d = getAttr(attrs, 'd');
    if (!d) continue;

    const fill = getAttr(attrs, 'fill');
    const stroke = getAttr(attrs, 'stroke');
    const fillOpacity = getAttr(attrs, 'fill-opacity');

    const flippedD = flipD(d, H);

    // 原始 SVG 用 fill='black' + stroke='black' 表示实心；
    // 全部改成 fill='currentColor'，去掉 stroke
    const newFill = (fill === 'black' || fill === '#000' || !fill) ? 'currentColor' : fill;

    paths.push({ d: flippedD, fill: newFill, fillOpacity });
  }

  return { W, H, fillRule, paths };
}

/* ─────────────────────────── 生成 TSX 代码 ─────────────────────────── */

function genComponent({ component, W, H, fillRule, paths }) {
  const pathLines = paths.map((p) => {
    const attrs = [`d="${p.d}"`, `fill="${p.fill}"`];
    if (p.fillOpacity && p.fillOpacity !== '1.0' && p.fillOpacity !== '1') {
      // 1.0 就是默认值，省掉
      if (parseFloat(p.fillOpacity) < 1) attrs.push(`fillOpacity="${p.fillOpacity}"`);
    }
    return `      <path ${attrs.join(' ')} />`;
  });

  const sizeAttrs = [
    `width={size}`,
    `height={size}`,
    `viewBox="0 0 ${W} ${H}"`,
    fillRule ? `fillRule="${fillRule}"` : null,
  ].filter(Boolean);

  return (
    `export function ${component}({ size, className }: IconProps) {\n` +
    `  return (\n` +
    `    <svg ${sizeAttrs.join(' ')}\n` +
    `      className={className}\n` +
    `      aria-hidden\n` +
    `    >\n` +
    `${pathLines.join('\n')}\n` +
    `    </svg>\n` +
    `  );\n` +
    `}`
  );
}

/* ─────────────────────────── 主流程 ─────────────────────────── */

function main() {
  const generated = [];
  const missing = [];
  const errors = [];

  for (const { component, sf } of SYMBOLS) {
    const file = path.join(SVG_DIR, `${sf}.svg`);
    if (!fs.existsSync(file)) {
      console.warn(`  ✗ 找不到 ${sf}.svg → ${component}`);
      missing.push(component);
      continue;
    }
    try {
      const text = fs.readFileSync(file, 'utf-8');
      const info = extractSVGInfo(text);
      const code = genComponent({ component, ...info });
      generated.push(code);
      console.log(
        `  ✓ ${component}  ←  ${sf}.svg  (viewBox 0 0 ${info.W} ${info.H}, ${info.paths.length} path${info.paths.length === 1 ? '' : 's'})`
      );
    } catch (e) {
      console.error(`  ✗ 处理 ${sf}.svg 失败: ${e.message}`);
      errors.push(component);
    }
  }

  // 组装输出文件
  const header = `// Auto-generated by generate-fs-symbols.mjs — do not edit manually.\n\nexport type IconProps = { size?: number; className?: string };\n\n`;

  const manualBlock =
    '\n' +
    '// ---------------------------------------------------------------------------\n' +
    '// 以下组件在 SF Symbols 包中没有对应 symbol，需保留手写实现：\n' +
    MANUAL_ONLY.map((m) => `//   • ${m.component}  (${m.sf})`).join('\n') +
    '\n// 以及上面脚本未能生成的（如果有报错）：\n' +
    [...missing, ...errors].map((c) => `//   • ${c}`).join('\n') +
    '\n// 这些组件仍然在 icons.tsx 里以手写形式维护。\n' +
    '// ---------------------------------------------------------------------------\n';

  const footer = '\n';

  const output = header + generated.join('\n\n') + manualBlock + footer;

  fs.mkdirSync(path.dirname(OUTPUT), { recursive: true });
  fs.writeFileSync(OUTPUT, output, 'utf-8');

  console.log(
    `\n📄 已写入 ${OUTPUT}\n   生成 ${generated.length} 个组件` +
      (missing.length + errors.length
        ? `；${missing.length + errors.length} 个待手写（见文件末尾注释）`
        : '')
  );
}

main();
