import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from "react";
import { de } from "./locales/de";
import { en } from "./locales/en";
import { es } from "./locales/es";
import { fr } from "./locales/fr";
import { it } from "./locales/it";
import { ja } from "./locales/ja";
import { ko } from "./locales/ko";
import { ptBR } from "./locales/pt-BR";
import { ru } from "./locales/ru";
import { zhHans } from "./locales/zh-Hans";
import { zhHant } from "./locales/zh-Hant";
import { LANGS, OG_LOCALE, type Dict, type Lang } from "./types";

const DICTS: Record<Lang, Dict> = {
  "zh-Hans": zhHans,
  "zh-Hant": zhHant,
  en,
  ja,
  ko,
  de,
  fr,
  es,
  "pt-BR": ptBR,
  ru,
  it,
};

const STORAGE_KEY = "ridge.lang";

/** 把任意语言标记映射到受支持的语言；不支持时返回 null。 */
export function matchLang(raw: string | null | undefined): Lang | null {
  if (!raw) return null;
  const code = raw.trim().toLowerCase().replace(/_/g, "-");
  if (!code) return null;
  if (code === "zh" || code.startsWith("zh-")) {
    const subtags = code.split("-").slice(1);
    return subtags.some((tag) => ["hant", "tw", "hk", "mo", "cht"].includes(tag))
      ? "zh-Hant"
      : "zh-Hans";
  }
  if (code === "pt" || code.startsWith("pt-")) return "pt-BR";
  const primary = code.split("-")[0];
  return (LANGS as readonly string[]).includes(primary) ? (primary as Lang) : null;
}

/** 地址栏 ?lang= → 本机记忆 → 浏览器语言列表 → 英文。 */
function detectLang(): Lang {
  try {
    const fromQuery = matchLang(new URLSearchParams(window.location.search).get("lang"));
    if (fromQuery) return fromQuery;
  } catch {
    // 地址栏不可读时继续走后面的来源
  }
  try {
    const stored = matchLang(window.localStorage.getItem(STORAGE_KEY));
    if (stored) return stored;
  } catch {
    // 隐私模式下 localStorage 可能不可用
  }
  const list = navigator.languages?.length ? navigator.languages : [navigator.language];
  for (const item of list) {
    const hit = matchLang(item);
    if (hit) return hit;
  }
  return "en";
}

function setMeta(selector: string, content: string) {
  const element = document.querySelector(selector);
  if (element) element.setAttribute("content", content);
}

type I18nValue = {
  lang: Lang;
  dict: Dict;
  setLang: (lang: Lang) => void;
};

const I18nContext = createContext<I18nValue | null>(null);

export function I18nProvider({ children }: { children: ReactNode }) {
  const [lang, setLangState] = useState<Lang>(detectLang);

  const setLang = useCallback((next: Lang) => {
    setLangState(next);
    try {
      window.localStorage.setItem(STORAGE_KEY, next);
    } catch {
      // 存不了就只在本次访问内生效
    }
    try {
      const url = new URL(window.location.href);
      url.searchParams.set("lang", next);
      window.history.replaceState(null, "", url);
    } catch {
      // 地址栏不可写时忽略
    }
  }, []);

  const dict = DICTS[lang];

  useEffect(() => {
    document.documentElement.lang = lang;
    document.title = dict.meta.title;
    setMeta('meta[name="description"]', dict.meta.description);
    setMeta('meta[property="og:title"]', dict.meta.title);
    setMeta('meta[property="og:description"]', dict.meta.description);
    setMeta('meta[property="og:locale"]', OG_LOCALE[lang]);
    setMeta('meta[name="twitter:title"]', dict.meta.title);
    setMeta('meta[name="twitter:description"]', dict.meta.description);
  }, [lang, dict]);

  const value = useMemo<I18nValue>(() => ({ lang, dict, setLang }), [lang, dict, setLang]);

  return <I18nContext.Provider value={value}>{children}</I18nContext.Provider>;
}

export function useI18n(): I18nValue {
  const value = useContext(I18nContext);
  if (!value) throw new Error("useI18n must be used inside I18nProvider");
  return value;
}

/** 模拟菜单栏里的时钟：按当前语言格式化当前时间。 */
export function formatClock(lang: Lang, date: Date): string {
  try {
    return new Intl.DateTimeFormat(lang, {
      weekday: "short",
      month: "short",
      day: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    }).format(date);
  } catch {
    return date.toLocaleTimeString();
  }
}
