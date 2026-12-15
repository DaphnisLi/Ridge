import type { Dict } from "../types";

export const de: Dict = {
  meta: {
    title: "Ridge — Dynamische Insel für macOS",
    description:
      "Ridge bringt die Dynamische Insel auf den Mac. Auf Displays mit Notch verschmilzt sie mit der Notch, auf allen anderen wird sie zur Kapsel am oberen Rand. Hinweise, Musik, Fokus-Timer und Bildschirmfotos an einem Ort. Einmalig US$19.9.",
  },
  a11y: {
    brand: "Ridge-Startseite",
    nav: "Hauptnavigation",
    lang: "Sprache",
    pause: "Demo pausieren",
    play: "Demo abspielen",
    scenes: "Demo-Szenen",
    stageNotch: "Nachgestellter MacBook-Bildschirm mit Notch, der Ridge in seiner Notch-Form zeigt.",
    stageCapsule: "Nachgestellter externer Bildschirm ohne Notch, der Ridge in seiner Kapselform zeigt.",
  },
  nav: { demo: "Demo", features: "Funktionen", pricing: "Preis", faq: "FAQ", download: "Laden" },
  hero: {
    eyebrow: "Dynamische Insel für macOS",
    lead: "Mit Notch verschmilzt sie mit der Notch, ohne Notch wird sie zur Kapsel am oberen Bildschirmrand. Hinweise, Musik, Fokus und Bildschirmfotos – alles an einem Ort.",
    ctaPrimary: "Kostenlos laden",
    ctaSecondary: "Preis",
    note: "Erfordert macOS 15.2 oder neuer",
  },
  demo: {
    viewFull: "Gesamtansicht",
    viewZoom: "Nahaufnahme",
    notch: {
      eyebrow: "Displays mit Notch",
      title: "Mit Notch wächst sie daraus hervor.",
      body: "Die Insel verschmilzt mit der Notch und breitet sich nach beiden Seiten aus. Klappt sie zu, bleibt nur die Kamera.",
    },
    capsule: {
      eyebrow: "Displays ohne Notch",
      title: "Ohne Notch wird sie zur Kapsel.",
      body: "Dieselben Widgets, dieselbe Bewegung – als abgerundete Kapsel direkt am oberen Bildschirmrand. Gibt es nichts zu zeigen, verschwindet sie vollständig.",
    },
  },
  scenes: {
    idle: {
      title: "Inaktiv",
      notch: "Gibt es nichts zu zeigen, bleibt nur die Notch. Eine leere Insel wird nicht gezeichnet.",
      capsule: "Gibt es nichts zu zeigen, verschwindet die Kapsel vollständig.",
    },
    music: {
      title: "Wiedergabe",
      notch: "Drückst du in „Musik“ auf Wiedergabe, erscheinen Cover und Equalizer auf beiden Seiten der Notch. Bewegst du den Zeiger auf die Insel, entfalten sich Titel, Fortschritt und Steuerung.",
      capsule: "Drückst du in „Musik“ auf Wiedergabe, teilen sich Cover und Equalizer eine schmale Kapsel. Bewegst du den Zeiger darauf, entfalten sich Titel, Fortschritt und Steuerung.",
    },
    copied: {
      title: "Kopiert",
      notch: "Nach dem Kopieren erscheint rechts neben der Notch etwa 1,4 Sekunden lang eine kleine runde Insel.",
      capsule: "Nach dem Kopieren erscheint am oberen Bildschirmrand eine kleine runde Insel.",
    },
    dual: {
      title: "Zwei zugleich",
      notch: "Musik und „Kopiert“ gleichzeitig: Musik im linken Flügel, die runde Insel rechts.",
      capsule: "Musik und „Kopiert“ werden zu zwei Kapseln nebeneinander.",
    },
    focusMedia: {
      title: "Fokus + Musik",
      notch: "Timer und Musik gleichzeitig: Der Timer nimmt den linken Flügel, die Musik den rechten.",
      capsule: "Timer und Musik stehen als zwei Kapseln nebeneinander.",
    },
    focus: {
      title: "Fokus-Timer",
      notch: "Der Countdown liegt als Ring mit der Restzeit auf der Notch. Bewegst du den Zeiger auf die Insel, weicht der Ring einem „+5m“-Chip und einer Stopp-Taste.",
      capsule: "Der Countdown wird zu einer Kapsel. Bewegst du den Zeiger darauf, weicht der Ring einem „+5m“-Chip und einer Stopp-Taste.",
    },
    download: {
      title: "Downloads",
      notch: "Während ein Download läuft, steht links der Status und rechts der Fortschritt. Ist er fertig, öffnet sich die Insel zu einem Panel mit Dateiname, Größe, Ordner und Häkchen.",
      capsule: "Während ein Download läuft, stehen Status, Fortschritt und Prozent in einer Zeile. Ist er fertig, öffnet sich die Kapsel zu einem Panel mit Dateiname, Größe, Ordner und Häkchen.",
    },
    meeting: {
      title: "Terminerinnerung",
      notch: "Vor Beginn des Termins zählt die Insel herunter. Bewegst du den Zeiger auf die Insel, zeigt der linke Flügel den Termin und der rechte wird zur Taste „Beitreten“.",
      capsule: "Vor Beginn des Termins zählt die Insel herunter. Bewegst du den Zeiger auf die Insel, erscheinen Termin und Taste „Beitreten“.",
    },
    tip: {
      title: "Hinweise",
      notch: "Ein Hinweis wie „Akku fast leer“ erscheint auf beiden Seiten der Notch: links das Gerätesymbol, rechts ein kleiner Ladestandsring. Nach etwa zwei Sekunden verschwindet er.",
      capsule: "Ein einzelner Hinweis wird zu einer mittigen Kapsel mit Gerätesymbol und kleinem Ladestandsring und verschwindet nach etwa zwei Sekunden.",
    },
    battery: {
      title: "Mac-Akku",
      notch: "Ist der Akku deines Mac fast leer, öffnet sich die Insel zu einem Panel mit Ladestand und großem Batteriesymbol und verschwindet nach etwa drei Sekunden.",
      capsule: "Ist der Akku deines Mac fast leer, öffnet sich die Kapsel zu einem Panel mit Ladestand und großem Batteriesymbol und verschwindet nach etwa drei Sekunden.",
    },
    network: {
      title: "Netzwerk",
      notch: "Sobald sich WLAN verbindet, erscheinen Netzwerkname und Latenz neben der Notch und verschwinden nach etwa drei Sekunden.",
      capsule: "Sobald sich WLAN verbindet, erscheinen Netzwerkname und Latenz in einer Kapsel und verschwinden nach etwa drei Sekunden.",
    },
    memory: {
      title: "Speicherdruck",
      notch: "Wird der Arbeitsspeicher knapp, erscheint die Auslastung neben der Notch. Bewegst du den Zeiger auf die Insel, kannst du stummschalten oder die Prozesse öffnen.",
      capsule: "Wird der Arbeitsspeicher knapp, erscheint die Auslastung in einer Kapsel. Bewegst du den Zeiger darauf, kannst du stummschalten oder die Prozesse öffnen.",
    },
    screenCapture: {
      title: "Bildschirmfoto",
      notch: "Bildschirmfoto und Scrollen stehen nebeneinander. Bewegst du den Zeiger auf die Insel, wechselst du mit der Tab-Taste zwischen ihnen.",
      capsule: "Bildschirmfoto und Scrollen stehen nebeneinander. Bewegst du den Zeiger auf die Kapsel, wechselst du mit der Tab-Taste zwischen ihnen.",
    },
    screenRecord: {
      title: "Bildschirmaufnahme",
      notch: "Während der Aufnahme siehst du einen roten Punkt und die verstrichene Zeit. Bewegst du den Zeiger auf die Insel, kannst du sie beenden.",
      capsule: "Während der Aufnahme siehst du einen roten Punkt und die verstrichene Zeit. Bewegst du den Zeiger auf die Kapsel, kannst du sie beenden.",
    },
    colorPick: {
      title: "Farbwähler",
      notch: "Solange die Pipette aktiv ist, gehört die Insel ihr allein. Esc bricht ab.",
      capsule: "Solange die Pipette aktiv ist, gehört die Insel ihr allein. Esc bricht ab.",
    },
  },
  island: {
    device: "Magic Mouse",
    downloading: "Wird geladen",
    downloaded: "Download abgeschlossen",
    open: "Öffnen",
    screenshot: "Bildschirmfoto",
    longScreenshot: "Scrollen",
    stop: "Stoppen",
    pickColor: "Klicken zum Aufnehmen",
    cancel: "Abbrechen",
    join: "Beitreten",
    meeting: "Design-Review",
    folder: "Downloads",
    batteryLowTitle: "Akku 12%",
    batteryLowSubtitle: "Netzteil anschließen oder Energiesparmodus aktivieren",
  },
  desktop: {
    finder: "Finder",
    music: "Musik",
    menus: ["Ablage", "Bearbeiten", "Darstellung", "Gehe zu", "Fenster", "Hilfe"],
    sidebar: ["Schreibtisch", "Dokumente", "Downloads"],
    icons: ["Projekte", "Notizen.txt"],
    musicSidebar: ["Startseite", "Radio", "Mediathek"],
  },
  features: {
    title: "Funktionen",
    body: "Alles, was Ridge auf den Bildschirm bringt – nach Aufgabe geordnet.",
    groups: [
      {
        title: "Hinweise",
        body: "Sie erscheinen nur, wenn es etwas zu melden gibt, und verschwinden nach etwa zwei Sekunden. Die Anzeigedauer lässt sich auf 1 bis 10 Sekunden einstellen.",
        items: [
          {
            title: "Kurze Hinweise",
            body: "Kopierte Inhalte, Akku von Zubehör und Mac, Netzwerkwechsel, System-Fokus, Speicherdruck, Sitzpausen und KI-Kontingente laufen über denselben Kanal.",
          },
          {
            title: "Terminerinnerungen",
            body: "Ridge liest deinen Kalender und zählt vor Beginn eines Termins auf der Insel herunter – je näher der Termin rückt, desto deutlicher die Farbe. Bewegst du den Zeiger auf die Insel, trittst du mit einem Klick bei.",
          },
          {
            title: "Downloads",
            body: "Ridge beobachtet Browser-Downloads, zeigt währenddessen den Fortschritt und bietet nach Abschluss an, die Datei zu öffnen.",
          },
        ],
      },
      {
        title: "Immer da",
        body: "Solange sie aktiv sind, bleiben sie am oberen Bildschirmrand und können sich mit einem Hinweis die linke und rechte Seite teilen.",
        items: [
          {
            title: "Wiedergabe",
            body: "Cover und Equalizer sitzen auf beiden Seiten der Notch. Bewegst du den Zeiger auf die Insel, erscheinen Titel, Fortschritt und Steuerung.",
          },
          {
            title: "Fokus-Timer",
            body: "Herunterzählen oder hochzählen, bei Bedarf verlängern – und am Ende siehst du, wie lange du fokussiert warst.",
          },
          {
            title: "Nebeneinander",
            body: "Termine, Downloads, Timer, Musik und „Kopiert“ können gleichzeitig erscheinen und sich nach Priorität die beiden Flügel teilen.",
          },
        ],
      },
      {
        title: "Werkzeuge",
        body: "Du startest sie über ein globales Tastenkürzel oder die Kontrollzentrale in der Menüleiste. Während sie laufen, gehört die Insel ihnen allein.",
        items: [
          {
            title: "Bildschirmfoto und Scroll-Bildschirmfoto",
            body: "⌥⌘S für ein Bildschirmfoto, ⌥⌘L für ein Scroll-Bildschirmfoto. Über einem Fenster rastet die Auswahl ein, per Ziehen wählst du einen beliebigen Bereich. Das Scroll-Bildschirmfoto scrollt selbstständig und setzt die Teile zusammen.",
          },
          {
            title: "Bildschirmaufnahme",
            body: "⌥⌘R, Bereich wählen, und die Aufnahme läuft. Die Insel zeigt die verstrichene Zeit, „Stoppen“ speichert das Video.",
          },
          {
            title: "Farbwähler",
            body: "Nimm mit der Pipette eine beliebige Farbe vom Bildschirm auf. Der Wert wird automatisch kopiert.",
          },
          {
            title: "Texterkennung",
            body: "Ziehe einen Rahmen um einen Bildschirmbereich, um den Text darin zu erkennen. Das Ergebnis wird automatisch kopiert.",
          },
        ],
      },
      {
        title: "Kontrollzentrale in der Menüleiste",
        body: "Klicke auf das Ridge-Symbol in der Menüleiste. Alles Weitere findest du hier.",
        items: [
          {
            title: "Zwischenablage",
            body: "Durchsuche deinen Kopierverlauf und übernimm einen früheren Eintrag mit einem Klick.",
          },
          {
            title: "Weltuhr, Aktien und Lautstärke",
            body: "Angeheftete Städte, deine Merkliste und die Lautstärke je App – alles in einem Bereich.",
          },
          {
            title: "Zubehör-Akku",
            body: "Sieh den Ladestand deines Bluetooth-Zubehörs auf einen Blick. Bei niedrigem Akku, vollem Akku und beim Verbinden erscheint zudem ein Hinweis auf der Insel.",
          },
          {
            title: "AirDrop",
            body: "Zieh eine Datei zur Notch, und die Insel öffnet sich als Ablagefläche. Lass los, um AirDrop zu starten.",
          },
        ],
      },
    ],
  },
  pricing: {
    title: "Preis",
    body: "Einmal kaufen, dauerhaft nutzen.",
    amount: "US$19.9",
    unit: "Einmaliger Kauf · Kein Abonnement",
    items: [
      "Alle vorhandenen Funktionen enthalten",
      "Künftige Updates enthalten",
      "Keine Jahresgebühr, nichts zu verlängern",
      "Kein Konto erforderlich",
      "Berechtigungen werden nur für die Funktionen angefragt, die du einschaltest; standardmäßig ist alles aus",
    ],
    download: "Kostenlos laden",
    buy: "Kaufen (demnächst)",
    trial: "Nach dem Laden 3 Tage kostenlos testen.",
    note: "Erfordert macOS 15.2 oder neuer.",
  },
  dialog: {
    title: "Chip auswählen",
    lead: "Lade den Installer, der zu deinem Mac passt.",
    close: "Schließen",
    apple: { title: "Apple Silicon", detail: "M1 / M2 / M3 / M4 …" },
    intel: { title: "Intel", detail: "Intel-Prozessoren" },
    how: {
      title: "So findest du deinen Chip",
      menu: "Apple-Menü",
      about: "Über diesen Mac",
      chip: "Chip",
      note: "Apple Silicon zeigt M1, M2, M3…; Intel zeigt Intel …",
    },
    about: { title: "Über diesen Mac", chip: "Chip", memory: "Arbeitsspeicher" },
  },
  install: {
    title: "Ridge installieren",
    lead: "Öffne den geladenen Installer und ziehe Ridge in den Ordner „{folder}“.",
    dragHint: "Ziehe das Ridge-Symbol auf den Ordner „{folder}“",
    dropped: "Ridge liegt jetzt im Ordner „{folder}“",
    steps: [
      { title: "Installer öffnen", body: "Doppelklicke im Ordner „{downloads}“ auf den Ridge-Installer, um sein Fenster zu öffnen." },
      { title: "In „{folder}“ ziehen", body: "Ziehe das Ridge-Symbol links auf den Ordner „{folder}“ rechts und lass los, um die Installation abzuschließen." },
      { title: "Erster Start", body: "Wenn macOS meldet, dass die App aus dem Internet oder von einem nicht identifizierten Entwickler stammt, klicke auf „Öffnen“." },
    ],
    back: "Zurück zur Startseite",
  },
  faq: {
    title: "Häufige Fragen",
    items: [
      {
        q: "Woran entscheidet Ridge zwischen Notch und Kapsel?",
        a: "Allein an der Hardware. Hat der Bildschirm eine Notch, verschmilzt die Insel mit ihr. Hat er keine, wird sie zur Kapsel direkt unter dem oberen Rand. Jeder Bildschirm wird für sich beurteilt: An einem MacBook mit Notch bekommt ein externer Monitor also die Kapsel.",
      },
      {
        q: "Welche macOS-Versionen werden unterstützt?",
        a: "macOS 15.2 oder neuer.",
      },
      {
        q: "Ist das ein Abonnement?",
        a: "Nein. Du zahlst einmal US$19.9 und behältst es.",
      },
      {
        q: "Welche Berechtigungen braucht Ridge?",
        a: "Sie werden je Funktion angefragt: Kalender, Bildschirmaufnahme, Bedienungshilfen, Bluetooth, Standort, vollständiger Festplattenzugriff und Eingabeüberwachung. Eine Berechtigung wird erst angefragt, wenn du die zugehörige Funktion einschaltest, und ohne deine Zustimmung funktioniert sie nicht.",
      },
      {
        q: "Werden meine Daten hochgeladen?",
        a: "Einstellungen, Zwischenablage-Verlauf und Fokus-Einträge bleiben auf deinem Mac. Nur Aktienkurse und die Update-Prüfung gehen online.",
      },
      {
        q: "Kann ich Ridge auf mehreren Bildschirmen nutzen?",
        a: "Ja. Jeder Bildschirm bekommt eine eigene Insel, die du einzeln ein- und ausschalten kannst. Hinweise erscheinen auf allen Bildschirmen, aufgeklappt wird nur dort, wo der Zeiger ist.",
      },
      {
        q: "Ist die Demo auf dieser Seite eine Bildschirmaufnahme?",
        a: "Nein. Die Bildschirme sind mit denselben Maßen und Bewegungswerten gezeichnet wie in der App, um zu zeigen, wie beide Formen aussehen.",
      },
      {
        q: "Welche Sprachen unterstützt die App?",
        a: "Die App unterstützt vereinfachtes Chinesisch, traditionelles Chinesisch, Englisch, Japanisch, Koreanisch, Deutsch, Französisch, Spanisch, Portugiesisch (Brasilien), Russisch und Italienisch. Standardmäßig folgt sie der Systemsprache; du kannst sie unter „Einstellungen › Allgemein“ ändern.",
      },
    ],
  },
  footer: {
    note: "Die Insel in diesen Demos ist mit den Maßen und Bewegungswerten der Ridge-App gezeichnet.",
    wallpaper: "Das Hintergrundbild der Demo ist KI-generiert.",
    rights: "© 2026 Ridge",
  },
};
