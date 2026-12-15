import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from "react";
import { downloadURL, type Chip } from "../../config/downloads";
import { detectChip } from "../../lib/detectChip";
import { ChipDialog } from "./ChipDialog";
import "./download.css";

/** 安装引导页路由（hash 路由，刷新后仍可直接访问）。 */
export const INSTALL_ROUTE = "#/install";

type DownloadValue = {
  /** 点击下载：判断成功直接下载对应安装包；判断失败弹出芯片选择窗。 */
  start: () => Promise<void>;
  /** 手动选定芯片后下载（弹窗里的卡片用）。 */
  pick: (chip: Chip) => void;
};

const DownloadContext = createContext<DownloadValue | null>(null);

/** 开始下载并跳到安装引导页。 */
function beginDownload(chip: Chip) {
  const link = document.createElement("a");
  link.href = downloadURL(chip);
  link.rel = "noopener";
  link.download = "";
  document.body.appendChild(link);
  link.click();
  link.remove();
  window.location.hash = INSTALL_ROUTE;
}

export function DownloadProvider({ children }: { children: ReactNode }) {
  const [open, setOpen] = useState(false);
  const [detecting, setDetecting] = useState(false);

  const start = useCallback(async () => {
    if (detecting) return;
    setDetecting(true);
    const result = await detectChip();
    setDetecting(false);
    if (result.ok) beginDownload(result.chip);
    else setOpen(true);
  }, [detecting]);

  const pick = useCallback((chip: Chip) => {
    setOpen(false);
    beginDownload(chip);
  }, []);

  const close = useCallback(() => setOpen(false), []);
  const value = useMemo<DownloadValue>(() => ({ start, pick }), [start, pick]);

  return (
    <DownloadContext.Provider value={value}>
      {children}
      <ChipDialog open={open} onClose={close} onPick={pick} />
    </DownloadContext.Provider>
  );
}

export function useDownload(): DownloadValue {
  const value = useContext(DownloadContext);
  if (!value) throw new Error("useDownload must be used inside DownloadProvider");
  return value;
}
