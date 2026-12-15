import { useState } from "react";
import { DemoSection, type DemoView } from "./components/DemoSection";
import { Header } from "./components/Header";
import { Faq, Features, Footer, Hero, Pricing } from "./components/Sections";
import { useDemoScene } from "./hooks/useDemoScene";
import { useI18n } from "./i18n";

export default function App() {
  const { dict } = useI18n();
  const demo = useDemoScene();
  // 默认近景：全景下岛太小看不清；?view=full 可直接进全景。
  const [view, setView] = useState<DemoView>(() => {
    if (typeof window === "undefined") return "zoom";
    const param = new URLSearchParams(window.location.search).get("view");
    return param === "full" ? "full" : "zoom";
  });

  return (
    <>
      <Header />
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
      <Footer />
    </>
  );
}
