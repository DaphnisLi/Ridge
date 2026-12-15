import type { SceneId } from "../demo/scenes";

export const LANGS = [
  "zh-Hans",
  "zh-Hant",
  "en",
  "ja",
  "ko",
  "de",
  "fr",
  "es",
  "pt-BR",
  "ru",
  "it",
] as const;

export type Lang = (typeof LANGS)[number];

/** 语言切换器里显示的母语名称。 */
export const LANG_NAMES: Record<Lang, string> = {
  "zh-Hans": "简体中文",
  "zh-Hant": "繁體中文",
  en: "English",
  ja: "日本語",
  ko: "한국어",
  de: "Deutsch",
  fr: "Français",
  es: "Español",
  "pt-BR": "Português (Brasil)",
  ru: "Русский",
  it: "Italiano",
};

/** og:locale 用的地区格式。 */
export const OG_LOCALE: Record<Lang, string> = {
  "zh-Hans": "zh_CN",
  "zh-Hant": "zh_TW",
  en: "en_US",
  ja: "ja_JP",
  ko: "ko_KR",
  de: "de_DE",
  fr: "fr_FR",
  es: "es_ES",
  "pt-BR": "pt_BR",
  ru: "ru_RU",
  it: "it_IT",
};

export type Dict = {
  meta: { title: string; description: string };
  a11y: {
    brand: string;
    nav: string;
    lang: string;
    pause: string;
    play: string;
    scenes: string;
    stageNotch: string;
    stageCapsule: string;
  };
  nav: { demo: string; features: string; pricing: string; faq: string };
  hero: {
    eyebrow: string;
    lead: string;
    ctaPrimary: string;
    ctaSecondary: string;
    note: string;
  };
  demo: {
    viewFull: string;
    viewZoom: string;
    notch: { eyebrow: string; title: string; body: string };
    capsule: { eyebrow: string; title: string; body: string };
  };
  scenes: Record<SceneId, { title: string; notch: string; capsule: string }>;
  island: {
    device: string;
    downloading: string;
    downloaded: string;
    open: string;
    screenshot: string;
    longScreenshot: string;
    stop: string;
    pickColor: string;
    cancel: string;
    join: string;
    meeting: string;
  };
  desktop: {
    finder: string;
    menus: string[];
    sidebar: string[];
    icons: string[];
  };
  features: {
    title: string;
    body: string;
    groups: { title: string; body: string; items: { title: string; body: string }[] }[];
  };
  pricing: {
    title: string;
    body: string;
    amount: string;
    unit: string;
    items: string[];
    note: string;
  };
  faq: { title: string; items: { q: string; a: string }[] };
  footer: { note: string; wallpaper: string; rights: string };
};
