/** macOS 系统文件夹在 Finder 里显示的名字。
 *  取名依据是**系统语言**（navigator.languages），不跟随站点语言切换：
 *  中文 Mac 上文件夹就叫「应用程序」，英文 Mac 上就叫 Applications。 */

const APPLICATIONS: Record<string, string> = {
  en: "Applications",
  "zh-Hans": "应用程序",
  "zh-Hant": "應用程式",
  ja: "アプリケーション",
  ko: "응용 프로그램",
  de: "Programme",
  fr: "Applications",
  es: "Aplicaciones",
  "pt-BR": "Aplicativos",
  ru: "Программы",
  it: "Applicazioni",
};

const DOWNLOADS: Record<string, string> = {
  en: "Downloads",
  "zh-Hans": "下载",
  "zh-Hant": "下載",
  ja: "ダウンロード",
  ko: "다운로드",
  de: "Downloads",
  fr: "Téléchargements",
  es: "Descargas",
  "pt-BR": "Downloads",
  ru: "Загрузки",
  it: "Download",
};

function systemLanguage(): string {
  if (typeof navigator === "undefined") return "en";
  return navigator.languages?.[0] ?? navigator.language ?? "en";
}

/** 先判中文繁简，再按语言前缀回落，最后用英文。 */
function pick(map: Record<string, string>, tag: string): string {
  const lower = tag.toLowerCase();
  if (lower.startsWith("zh")) {
    const traditional = ["hant", "tw", "hk", "mo"].some((hint) => lower.includes(hint));
    return traditional ? map["zh-Hant"] : map["zh-Hans"];
  }
  const base = lower.split("-")[0];
  for (const [key, value] of Object.entries(map)) {
    if (key.toLowerCase().split("-")[0] === base) return value;
  }
  return map.en;
}

export function applicationsFolderName(): string {
  return pick(APPLICATIONS, systemLanguage());
}

export function downloadsFolderName(): string {
  return pick(DOWNLOADS, systemLanguage());
}

/** 把文案里的 `{folder}` / `{downloads}` 换成系统文件夹名。 */
export function fillSystemFolders(template: string): string {
  return template
    .replaceAll("{folder}", applicationsFolderName())
    .replaceAll("{downloads}", downloadsFolderName());
}
