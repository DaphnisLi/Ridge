import { useI18n } from "../i18n";
import { LANGS, LANG_NAMES, type Lang } from "../i18n/types";

/** 品牌标：屏幕顶上一座岛。 */
export function BrandMark() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <rect width="24" height="24" rx="6" fill="currentColor" />
      <path d="M6 0h12v5a3 3 0 0 1-3 3H9a3 3 0 0 1-3-3V0Z" fill="var(--bg)" />
    </svg>
  );
}

function LangSwitch() {
  const { lang, dict, setLang } = useI18n();
  return (
    <label className="lang">
      <span className="sr-only">{dict.a11y.lang}</span>
      <svg viewBox="0 0 16 16" width="15" height="15" fill="none" stroke="currentColor" strokeWidth="1.3" aria-hidden="true">
        <circle cx="8" cy="8" r="6.2" />
        <path d="M1.8 8h12.4M8 1.8c1.9 1.8 2.8 3.9 2.8 6.2S9.9 12.4 8 14.2C6.1 12.4 5.2 10.3 5.2 8S6.1 3.6 8 1.8Z" />
      </svg>
      <select value={lang} onChange={(event) => setLang(event.target.value as Lang)} aria-label={dict.a11y.lang}>
        {LANGS.map((code) => (
          <option key={code} value={code}>
            {LANG_NAMES[code]}
          </option>
        ))}
      </select>
      <svg className="lang__chevron" viewBox="0 0 16 16" width="10" height="10" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="m4 6 4 4 4-4" />
      </svg>
    </label>
  );
}

export function Header() {
  const { dict } = useI18n();
  return (
    <header className="site-header">
      <div className="wrap site-header__inner">
        <a className="brand" href="#top" aria-label={dict.a11y.brand}>
          <BrandMark />
          <span>Ridge</span>
        </a>
        <nav className="nav" aria-label={dict.a11y.nav}>
          <a href="#notch">{dict.nav.demo}</a>
          <a href="#features">{dict.nav.features}</a>
          <a href="#pricing">{dict.nav.pricing}</a>
          <a href="#faq">{dict.nav.faq}</a>
        </nav>
        <LangSwitch />
      </div>
    </header>
  );
}
