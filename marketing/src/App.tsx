import { IMac } from "./components/devices/IMac";
import { MacBook, MacBookCloseup } from "./components/devices/MacBook";
import { useDemoScene } from "./hooks/useDemoScene";

export default function App() {
  const scene = useDemoScene();

  return (
    <main className="page">
      <header className="hero band band--night">
        <p className="eyebrow">macOS Dynamic Island</p>
        <h1 className="hero__brand">Ridge</h1>
        <p className="hero__lead">
          有刘海贴合硬件，无刘海自动胶囊。提示、音乐与双翼——同一套真实样式。
        </p>
      </header>

      <section className="band band--night section" aria-labelledby="closeup-title">
        <div className="section__copy section__copy--center">
          <p className="eyebrow">Live island</p>
          <h2 id="closeup-title" className="section__title">
            贴着摄像头生长。
          </h2>
          <p className="section__body">
            瞬时 tip、已复制微岛、媒体待命与展开，按 App 同源令牌缓动。
          </p>
        </div>
        <MacBookCloseup scene={scene.id} />
        <p className="scene-cap" aria-live="polite">
          <strong>{scene.title}</strong>
          <span>{scene.caption}</span>
        </p>
      </section>

      <section className="band band--gray section" aria-labelledby="mbp-title">
        <div className="section__copy section__copy--center">
          <p className="eyebrow">MacBook</p>
          <h2 id="mbp-title" className="section__title section__title--ink">
            有刘海，贴合岛。
          </h2>
          <p className="section__body section__body--ink">
            黑岛嵌进硬件刘海；展开时向下生长，收起时回到摄像头。
          </p>
        </div>
        <MacBook scene={scene.id} finish="space-black" />
        <p className="scene-cap scene-cap--ink" aria-live="polite">
          <strong>{scene.title}</strong>
          <span>{scene.caption}</span>
        </p>
      </section>

      <section className="band band--white section" aria-labelledby="imac-title">
        <div className="section__copy section__copy--center">
          <p className="eyebrow eyebrow--dim">iMac · Studio Display · 外接屏</p>
          <h2 id="imac-title" className="section__title section__title--ink">
            无刘海，胶囊态。
          </h2>
          <p className="section__body section__body--ink">
            同一套小组件与动效，在屏幕顶端画出自己的岛。
          </p>
        </div>
        <IMac scene={scene.id} />
        <p className="scene-cap scene-cap--ink" aria-live="polite">
          <strong>{scene.title}</strong>
          <span>{scene.caption}</span>
        </p>
      </section>

      <footer className="band band--night footer">
        <p className="footer__note">演示样式与缓动令牌从 Ridge App 源码同步。</p>
      </footer>
    </main>
  );
}
