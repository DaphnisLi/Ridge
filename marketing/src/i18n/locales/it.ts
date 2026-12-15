import type { Dict } from "../types";

export const it: Dict = {
  meta: {
    title: "Ridge — Dynamic Island per macOS",
    description:
      "Ridge porta Dynamic Island sul Mac. Sugli schermi con tacca si fonde con la tacca; su tutti gli altri diventa una capsula sul bordo superiore. Avvisi, musica, timer di concentrazione e screenshot in un unico posto. US$19.9, acquisto unico.",
  },
  a11y: {
    brand: "Home di Ridge",
    nav: "Navigazione principale",
    lang: "Lingua",
    pause: "Metti in pausa la demo",
    play: "Riproduci la demo",
    scenes: "Scene della demo",
    stageNotch: "Schermo di MacBook con tacca ricreato, con Ridge nella forma a tacca.",
    stageCapsule: "Schermo esterno senza tacca ricreato, con Ridge nella forma a capsula.",
  },
  nav: { demo: "Demo", features: "Funzioni", pricing: "Prezzo", faq: "Domande frequenti", download: "Scarica" },
  hero: {
    eyebrow: "Dynamic Island per macOS",
    lead: "Con la tacca si fonde con lei. Senza tacca diventa una capsula sul bordo superiore dello schermo. Avvisi, musica, concentrazione e screenshot, tutto in un unico posto.",
    ctaPrimary: "Scarica gratis",
    ctaSecondary: "Prezzo",
    note: "Richiede macOS 15.2 o successivo",
  },
  demo: {
    viewFull: "Vista completa",
    viewZoom: "Primo piano",
    notch: {
      eyebrow: "Schermi con tacca",
      title: "Con la tacca, cresce da lei.",
      body: "L’isola si fonde con la tacca e si estende su entrambi i lati. Quando si richiude, resta solo la fotocamera.",
    },
    capsule: {
      eyebrow: "Schermi senza tacca",
      title: "Senza tacca, diventa una capsula.",
      body: "Gli stessi widget e lo stesso movimento, disegnati come una capsula dagli angoli arrotondati nella parte superiore dello schermo. Quando non c’è nulla da mostrare, scompare del tutto.",
    },
  },
  scenes: {
    idle: {
      title: "A riposo",
      notch: "Quando non c’è nulla da mostrare, resta solo la tacca. Nessuna isola vuota viene disegnata.",
      capsule: "Quando non c’è nulla da mostrare, la capsula scompare del tutto.",
    },
    music: {
      title: "In riproduzione",
      notch: "Premi Riproduci in Musica: la copertina e l’equalizzatore compaiono ai due lati della tacca. Porta il puntatore sull’isola per espandere titolo, avanzamento e controlli.",
      capsule: "Premi Riproduci in Musica: la copertina e l’equalizzatore condividono una capsula stretta. Porta il puntatore sulla capsula per espandere titolo, avanzamento e controlli.",
    },
    copied: {
      title: "Copiato",
      notch: "Dopo una copia, una piccola isola rotonda compare a destra della tacca per circa 1,4 secondi.",
      capsule: "Dopo una copia, una piccola isola rotonda compare in cima allo schermo.",
    },
    dual: {
      title: "Due insieme",
      notch: "Musica e «Copiato» insieme: la musica sull’ala sinistra, l’isola rotonda a destra.",
      capsule: "Musica e «Copiato» formano due capsule affiancate.",
    },
    focusMedia: {
      title: "Concentrazione + musica",
      notch: "Timer e musica insieme: il timer prende l’ala sinistra, la musica la destra.",
      capsule: "Il timer e la musica si affiancano in due capsule.",
    },
    focus: {
      title: "Timer di concentrazione",
      notch: "Il conto alla rovescia poggia sulla tacca come un anello con il tempo rimasto. Porta il puntatore sull’isola e l’anello lascia il posto a «+5m» e a un pulsante di stop.",
      capsule: "Il conto alla rovescia diventa una capsula. Porta il puntatore sulla capsula e l’anello lascia il posto a «+5m» e a un pulsante di stop.",
    },
    download: {
      title: "Download",
      notch: "Durante un download, a sinistra c’è lo stato e a destra l’avanzamento. Al termine l’isola si apre in un pannello con il nome del file, la dimensione, la cartella e una spunta.",
      capsule: "Durante un download, stato, avanzamento e percentuale stanno su una riga. Al termine la capsula si apre in un pannello con il nome del file, la dimensione, la cartella e una spunta.",
    },
    meeting: {
      title: "Promemoria riunione",
      notch: "Prima che inizi la riunione, l’isola mostra un conto alla rovescia. Porta il puntatore sull’isola: l’ala sinistra mostra il nome della riunione e la destra diventa un pulsante «Partecipa».",
      capsule: "Prima che inizi la riunione, l’isola mostra un conto alla rovescia. Porta il puntatore sull’isola per vedere il nome della riunione e un pulsante «Partecipa».",
    },
    tip: {
      title: "Avvisi",
      notch: "Un avviso come «Batteria scarica» compare ai due lati della tacca: a sinistra l’icona dell’accessorio, a destra un piccolo anello di carica. Si richiude dopo circa due secondi.",
      capsule: "Un singolo avviso diventa una capsula centrata, con l’icona dell’accessorio e un piccolo anello di carica, e si richiude dopo circa due secondi.",
    },
    battery: {
      title: "Batteria del Mac",
      notch: "Quando la batteria del Mac è quasi scarica, l’isola si apre in un pannello con il livello di carica e una grande icona della batteria, e scompare dopo circa tre secondi.",
      capsule: "Quando la batteria del Mac è quasi scarica, la capsula si apre in un pannello con il livello di carica e una grande icona della batteria, e scompare dopo circa tre secondi.",
    },
    network: {
      title: "Rete",
      notch: "Quando il Wi-Fi si connette, il nome della rete e la latenza compaiono accanto alla tacca e scompaiono dopo circa tre secondi.",
      capsule: "Quando il Wi-Fi si connette, il nome della rete e la latenza compaiono in una capsula e scompaiono dopo circa tre secondi.",
    },
    memory: {
      title: "Pressione sulla memoria",
      notch: "Quando la memoria scarseggia, l’utilizzo compare accanto alla tacca. Porta il puntatore sull’isola per silenziare gli avvisi o aprire i processi.",
      capsule: "Quando la memoria scarseggia, l’utilizzo compare in una capsula. Porta il puntatore sulla capsula per silenziare gli avvisi o aprire i processi.",
    },
    screenCapture: {
      title: "Screenshot",
      notch: "Screenshot e scorrimento sono affiancati. Porta il puntatore sull’isola, poi premi Tab per passare dall’uno all’altro.",
      capsule: "Screenshot e scorrimento sono affiancati. Porta il puntatore sulla capsula, poi premi Tab per passare dall’uno all’altro.",
    },
    screenRecord: {
      title: "Registrazione dello schermo",
      notch: "Durante la registrazione compaiono un puntino rosso e il tempo trascorso. Porta il puntatore sull’isola per interromperla.",
      capsule: "Durante la registrazione compaiono un puntino rosso e il tempo trascorso. Porta il puntatore sulla capsula per interromperla.",
    },
    colorPick: {
      title: "Selettore colori",
      notch: "Finché il selettore è attivo, l’isola è tutta sua. Esc annulla.",
      capsule: "Finché il selettore è attivo, l’isola è tutta sua. Esc annulla.",
    },
  },
  island: {
    device: "Magic Mouse",
    downloading: "Download in corso",
    downloaded: "Download completato",
    open: "Apri",
    screenshot: "Screenshot",
    longScreenshot: "Scorrimento",
    stop: "Interrompi",
    pickColor: "Clic per prelevare",
    cancel: "Annulla",
    join: "Partecipa",
    meeting: "Revisione del design",
    folder: "Download",
    batteryLowTitle: "Batteria 12%",
    batteryLowSubtitle: "Collega l’alimentatore o attiva la modalità a basso consumo",
  },
  desktop: {
    finder: "Finder",
    music: "Musica",
    menus: ["File", "Modifica", "Vista", "Vai", "Finestra", "Aiuto"],
    sidebar: ["Scrivania", "Documenti", "Download"],
    icons: ["Progetti", "Note.txt"],
    musicSidebar: ["Home", "Radio", "Libreria"],
  },
  features: {
    title: "Funzioni",
    body: "Tutto ciò che Ridge mette sullo schermo, raccolto per utilizzo.",
    groups: [
      {
        title: "Avvisi",
        body: "Compaiono solo quando servono e si richiudono dopo circa due secondi. Il tempo di permanenza si regola da 1 a 10 secondi.",
        items: [
          {
            title: "Avvisi istantanei",
            body: "Elementi copiati, batteria degli accessori e del Mac, cambi di rete, modalità Concentrazione di sistema, pressione sulla memoria, promemoria per alzarsi e quote IA passano dallo stesso canale.",
          },
          {
            title: "Promemoria delle riunioni",
            body: "Ridge legge il tuo calendario e mostra un conto alla rovescia sull’isola prima che inizi una riunione, con un colore che si fa più deciso man mano che si avvicina. Porta il puntatore sull’isola per partecipare con un clic.",
          },
          {
            title: "Download",
            body: "Ridge segue i download del browser, mostra l’avanzamento mentre sono in corso e al termine propone di aprire il file.",
          },
        ],
      },
      {
        title: "Sempre presenti",
        body: "Finché sono attivi restano in cima allo schermo e possono dividere lo spazio con un avviso, a sinistra e a destra.",
        items: [
          {
            title: "In riproduzione",
            body: "La copertina e l’equalizzatore stanno ai due lati della tacca. Porta il puntatore sull’isola per vedere titolo, avanzamento e controlli di riproduzione.",
          },
          {
            title: "Timer di concentrazione",
            body: "Conto alla rovescia o cronometro, prolungabile quando serve; alla fine vedi per quanto tempo ti sei concentrato.",
          },
          {
            title: "Affiancati",
            body: "Riunioni, download, timer, musica e «Copiato» possono comparire insieme e dividersi le due ali in base alla priorità.",
          },
        ],
      },
      {
        title: "Strumenti",
        body: "Si avviano con una scorciatoia globale o dal centro di controllo nella barra dei menu. Mentre sono attivi, l’isola è tutta loro.",
        items: [
          {
            title: "Screenshot e screenshot a scorrimento",
            body: "⌥⌘S per uno screenshot, ⌥⌘L per uno screenshot a scorrimento. Passa su una finestra per agganciarla, oppure trascina per selezionare un’area libera. Lo screenshot a scorrimento scorre da solo e unisce le parti.",
          },
          {
            title: "Registrazione dello schermo",
            body: "⌥⌘R, seleziona un’area e la registrazione parte. L’isola mostra il tempo trascorso e «Interrompi» salva il video.",
          },
          {
            title: "Selettore colori",
            body: "Preleva qualsiasi colore dallo schermo con il contagocce. Il valore viene copiato automaticamente.",
          },
          {
            title: "Riconoscimento testo",
            body: "Disegna un riquadro su un’area dello schermo per riconoscerne il testo. Il risultato viene copiato automaticamente.",
          },
        ],
      },
      {
        title: "Centro di controllo nella barra dei menu",
        body: "Fai clic sull’icona di Ridge nella barra dei menu. Tutto il resto è qui.",
        items: [
          {
            title: "Appunti",
            body: "Cerca nella cronologia delle copie e recupera una voce precedente con un clic.",
          },
          {
            title: "Orologio mondiale, azioni e volume",
            body: "Città fissate, il tuo elenco di titoli e il volume per app, nello stesso pannello.",
          },
          {
            title: "Batteria degli accessori",
            body: "Vedi a colpo d’occhio la carica degli accessori Bluetooth. Batteria scarica, carica completa e connessione compaiono anche sull’isola.",
          },
          {
            title: "AirDrop",
            body: "Trascina un file verso la tacca e l’isola si apre come area di rilascio. Rilascia per avviare un AirDrop.",
          },
        ],
      },
    ],
  },
  pricing: {
    title: "Prezzo",
    body: "Paghi una volta e lo usi per sempre.",
    amount: "US$19.9",
    unit: "Acquisto unico · Nessun abbonamento",
    items: [
      "Tutte le funzioni attuali sono incluse",
      "I futuri aggiornamenti sono inclusi",
      "Nessun canone annuale e nulla da rinnovare",
      "Non serve creare un account",
      "I permessi vengono richiesti solo per le funzioni che attivi; all’inizio è tutto spento",
    ],
    download: "Scarica gratis",
    buy: "Acquista (prossimamente)",
    trial: "Prova gratuita di 3 giorni dopo il download.",
    note: "Richiede macOS 15.2 o successivo.",
  },
  dialog: {
    title: "Scegli il tuo chip",
    lead: "Scarica il programma di installazione adatto al tuo Mac.",
    close: "Chiudi",
    apple: { title: "Chip Apple", detail: "M1 / M2 / M3 / M4 …" },
    intel: { title: "Intel", detail: "Processori Intel" },
    how: {
      title: "Come verificare il tuo chip",
      menu: "menu Apple",
      about: "Informazioni su questo Mac",
      chip: "Chip",
      note: "Apple mostra M1, M2, M3…; Intel mostra Intel …",
    },
    about: { title: "Informazioni su questo Mac", chip: "Chip", memory: "Memoria" },
  },
  install: {
    title: "Installa Ridge",
    lead: "Apri il programma di installazione scaricato e trascina Ridge nella cartella “{folder}”.",
    dragHint: "Trascina l’icona di Ridge sulla cartella “{folder}”",
    dropped: "Ridge ora si trova nella cartella “{folder}”",
    steps: [
      { title: "Apri il programma di installazione", body: "Fai doppio clic sul programma di installazione di Ridge nella cartella “{downloads}” per aprirne la finestra." },
      { title: "Trascina in “{folder}”", body: "Trascina l’icona di Ridge a sinistra sulla cartella “{folder}” a destra e rilascia per completare l’installazione." },
      { title: "Primo avvio", body: "Se macOS segnala che l’app proviene da Internet o da uno sviluppatore non identificato, fai clic su “Apri”." },
    ],
    back: "Torna alla home",
  },
  faq: {
    title: "Domande frequenti",
    items: [
      {
        q: "Come decide Ridge tra tacca e capsula?",
        a: "Guarda solo l’hardware. Se lo schermo ha la tacca, l’isola si fonde con lei. Se non ce l’ha, diventa una capsula appena sotto il bordo superiore. Ogni schermo viene valutato separatamente: su un MacBook con tacca, un monitor esterno mostra la capsula.",
      },
      {
        q: "Quali versioni di macOS sono supportate?",
        a: "macOS 15.2 o successivo.",
      },
      {
        q: "È un abbonamento?",
        a: "No. Paghi US$19.9 una volta e resta tuo.",
      },
      {
        q: "Di quali permessi ha bisogno Ridge?",
        a: "Vengono richiesti per funzione: calendario, registrazione dello schermo, accessibilità, Bluetooth, posizione, accesso completo al disco e monitoraggio input. Un permesso viene richiesto solo quando attivi la funzione corrispondente e senza il tuo consenso quella funzione non funziona.",
      },
      {
        q: "I miei dati vengono caricati online?",
        a: "Impostazioni, cronologia degli Appunti e sessioni di concentrazione restano sul tuo Mac. Solo le quotazioni azionarie e il controllo degli aggiornamenti vanno online.",
      },
      {
        q: "Posso usarlo su più schermi?",
        a: "Sì. Ogni schermo ha la sua isola e puoi attivarle o disattivarle una per una. Gli avvisi compaiono su tutti gli schermi; l’espansione avviene solo dove si trova il puntatore.",
      },
      {
        q: "La demo di questa pagina è una registrazione dello schermo?",
        a: "No. Gli schermi sono disegnati con le stesse misure e gli stessi valori di animazione dell’app, per mostrare come appaiono le due forme.",
      },
      {
        q: "Quali lingue supporta l’app?",
        a: "L’app supporta cinese semplificato, cinese tradizionale, inglese, giapponese, coreano, tedesco, francese, spagnolo, portoghese (Brasile), russo e italiano. Per impostazione predefinita segue la lingua di sistema; puoi cambiarla in Impostazioni › Generali.",
      },
    ],
  },
  footer: {
    note: "L’isola di queste demo è disegnata con le misure e i valori di animazione dell’app Ridge.",
    wallpaper: "Lo sfondo della demo è generato dall’IA.",
    rights: "© 2026 Ridge",
  },
};
