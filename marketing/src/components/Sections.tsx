import { useI18n } from "../i18n";
import { DownloadButton } from "./download/DownloadButton";
import { BrandMark } from "./Header";

export function Hero() {
  const { dict } = useI18n();
  return (
    <section className="hero" id="top">
      <div className="wrap">
        <p className="eyebrow">{dict.hero.eyebrow}</p>
        <h1>Ridge</h1>
        <p className="hero__lead">{dict.hero.lead}</p>
        <div className="hero__actions">
          <DownloadButton className="btn--primary" label={dict.hero.ctaPrimary} />
          <a className="btn" href="#pricing">
            {dict.hero.ctaSecondary}
          </a>
        </div>
        <p className="hero__note">{dict.hero.note}</p>
      </div>
    </section>
  );
}

export function Features() {
  const { dict } = useI18n();
  return (
    <section className="section section--alt" id="features">
      <div className="wrap">
        <div className="section__head">
          <h2>{dict.features.title}</h2>
          <p className="section__body">{dict.features.body}</p>
        </div>
        <div className="features">
          {dict.features.groups.map((group) => (
            <div className="feature-group" key={group.title}>
              <div className="feature-group__head">
                <h3>{group.title}</h3>
                <p>{group.body}</p>
              </div>
              <ul className="feature-list">
                {group.items.map((item) => (
                  <li key={item.title}>
                    <h4>{item.title}</h4>
                    <p>{item.body}</p>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}

export function Pricing() {
  const { dict } = useI18n();
  return (
    <section className="section" id="pricing">
      <div className="wrap">
        <div className="section__head">
          <h2>{dict.pricing.title}</h2>
          <p className="section__body">{dict.pricing.body}</p>
        </div>
        <div className="price">
          <p className="price__amount">{dict.pricing.amount}</p>
          <p className="price__unit">{dict.pricing.unit}</p>
          <ul className="price__items">
            {dict.pricing.items.map((item) => (
              <li key={item}>
                <svg viewBox="0 0 16 16" width="16" height="16" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
                  <path d="m3.4 8.4 3 3 6.2-6.6" />
                </svg>
                <span>{item}</span>
              </li>
            ))}
          </ul>
          <div className="price__actions">
            <DownloadButton className="btn--primary" label={dict.pricing.download} />
            <button type="button" className="btn" disabled>
              {dict.pricing.buy}
            </button>
          </div>
          <p className="price__note">{dict.pricing.trial}</p>
          <p className="price__note">{dict.pricing.note}</p>
        </div>
      </div>
    </section>
  );
}

export function Faq() {
  const { dict } = useI18n();
  return (
    <section className="section section--alt" id="faq">
      <div className="wrap">
        <div className="section__head">
          <h2>{dict.faq.title}</h2>
        </div>
        <div className="faq">
          {dict.faq.items.map((item) => (
            <details key={item.q}>
              <summary>{item.q}</summary>
              <p>{item.a}</p>
            </details>
          ))}
        </div>
      </div>
    </section>
  );
}

export function Footer() {
  const { dict } = useI18n();
  return (
    <footer className="site-footer">
      <div className="wrap site-footer__inner">
        <span className="brand">
          <BrandMark />
          <span>Ridge</span>
        </span>
        <div className="site-footer__notes">
          <p>{dict.footer.note}</p>
          <p>{dict.footer.wallpaper}</p>
        </div>
        <p>{dict.footer.rights}</p>
      </div>
    </footer>
  );
}
