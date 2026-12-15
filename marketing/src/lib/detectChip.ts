import type { Chip } from "../config/downloads";

/**
 * 芯片判断结果：
 * - `ok: true`：浏览器明确给出了架构，且平台是 macOS → 可直接下载对应安装包；
 * - `ok: false`：API 不存在 / 抛错 / 返回未知值 / 不是 Mac → 交给用户自己选。
 *
 * 只认 User-Agent Client Hints 的高熵字段 `architecture`，不靠 UA 字符串猜：
 * 猜错等于「判断成功却下错包」，所以任何不确定一律按失败处理。
 */
export type ChipDetection = { ok: true; chip: Chip } | { ok: false; reason: "unsupported" | "not-mac" | "unknown" };

type UAData = {
  platform?: string;
  getHighEntropyValues?: (hints: string[]) => Promise<{ architecture?: string }>;
};

export async function detectChip(): Promise<ChipDetection> {
  const data = (navigator as Navigator & { userAgentData?: UAData }).userAgentData;
  if (!data || typeof data.getHighEntropyValues !== "function") return { ok: false, reason: "unsupported" };
  // 平台不是 macOS 时没有可下载的安装包，按失败处理（弹窗让用户自己选）。
  if (data.platform !== "macOS") return { ok: false, reason: "not-mac" };
  try {
    const { architecture } = await data.getHighEntropyValues(["architecture"]);
    if (architecture === "arm") return { ok: true, chip: "apple" };
    if (architecture === "x86") return { ok: true, chip: "intel" };
    return { ok: false, reason: "unknown" };
  } catch {
    return { ok: false, reason: "unsupported" };
  }
}
