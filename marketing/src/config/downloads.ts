/**
 * 安装包地址集中配置。
 *
 * ⚠️ 上线前必须替换成真实安装包地址：仓库里目前没有 DMG 成品，下面两条是占位路径，
 *    点击下载会 404。换成真实 CDN 地址时只需改这一个文件。
 */
export const DOWNLOADS = {
  /** Apple 芯片（Apple Silicon）安装包。 */
  apple: "/downloads/Ridge-AppleSilicon.dmg",
  /** 英特尔（Intel）安装包。 */
  intel: "/downloads/Ridge-Intel.dmg",
  /** 版本号（可选）：有正式版本后填入，用于展示与排查。 */
  version: "",
} as const;

export type Chip = keyof Pick<typeof DOWNLOADS, "apple" | "intel">;

/** 取某个芯片对应的安装包地址。 */
export function downloadURL(chip: Chip): string {
  return DOWNLOADS[chip];
}
