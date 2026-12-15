import { useI18n } from "../../i18n";
import { useDownload } from "./DownloadProvider";

type Props = {
  className?: string;
  label?: string;
};

/** 下载按钮：走统一的芯片判断流程。 */
export function DownloadButton({ className = "", label }: Props) {
  const { dict } = useI18n();
  const { start } = useDownload();
  return (
    <button type="button" className={`btn ${className}`.trim()} onClick={() => void start()}>
      {label ?? dict.nav.download}
    </button>
  );
}
