import { useI18n } from "../i18n";
import { LANGS, LANG_NAMES, type Lang } from "../i18n/types";
import { DownloadButton } from "./download/DownloadButton";

/** 品牌标：App 的真实图标（由已安装的 Ridge.app 导出，含 macOS 圆角底与投影）。 */
export function BrandMark() {
  return (
    <img
      className="brand__icon"
      src={`${import.meta.env.BASE_URL}app-icon-64.png`}
      srcSet={`${import.meta.env.BASE_URL}app-icon-64.png 1x, ${import.meta.env.BASE_URL}app-icon-180.png 2x, ${import.meta.env.BASE_URL}app-icon-512.png 3x`}
      alt=""
      width={26}
      height={26}
      draggable={false}
    />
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
        <div className="site-header__actions">
          <DownloadButton className="btn--primary btn--sm" />
          <LangSwitch />
        </div>
      </div>
    </header>
  );
}
