import { useEffect, useRef, useState } from "react";
import { DemoSection, type DemoView } from "./components/DemoSection";
import { DownloadProvider } from "./components/download/DownloadProvider";
import { Header } from "./components/Header";
import { InstallGuide } from "./components/install/InstallGuide";
import { Faq, Features, Footer, Hero, Pricing } from "./components/Sections";
import { useDemoScene } from "./hooks/useDemoScene";
import { useI18n } from "./i18n";

type Route = "home" | "install";

/** `#/install` 是安装引导页；其余 hash 都是首页的页内锚点。 */
function readRoute(): Route {
  return window.location.hash.startsWith("#/install") ? "install" : "home";
}

export default function App() {
  const { dict } = useI18n();
  const demo = useDemoScene();
  // 默认近景：全景下岛太小看不清；?view=full 可直接进全景。
  const [view, setView] = useState<DemoView>(() => {
    if (typeof window === "undefined") return "zoom";
    const param = new URLSearchParams(window.location.search).get("view");
    return param === "full" ? "full" : "zoom";
  });
  const [route, setRoute] = useState<Route>(readRoute);
  const previousRoute = useRef<Route>(route);

  useEffect(() => {
    const onHashChange = () => setRoute(readRoute());
    window.addEventListener("hashchange", onHashChange);
    return () => window.removeEventListener("hashchange", onHashChange);
  }, []);

  // 切页后对一下滚动位置：安装页回顶部，首页回到锚点（首页内容此时才渲染出来）。
  useEffect(() => {
    if (previousRoute.current === route) return;
    previousRoute.current = route;
    const id = window.location.hash.slice(1);
    const target = route === "home" && id ? document.getElementById(id) : null;
    if (target) target.scrollIntoView();
    else window.scrollTo({ top: 0, behavior: "instant" });
  }, [route]);

  return (
    <DownloadProvider>
      <Header />
      {route === "install" ? (
        <InstallGuide />
      ) : (
        <main>
          <Hero />
          <DemoSection id="notch" mode="notch" copy={dict.demo.notch} demo={demo} view={view} onView={setView} />
          <DemoSection
            id="capsule"
            mode="capsule"
            copy={dict.demo.capsule}
            demo={demo}
            view={view}
            onView={setView}
          />
          <Features />
          <Pricing />
          <Faq />
        </main>
      )}
      <Footer />
    </DownloadProvider>
  );
}
