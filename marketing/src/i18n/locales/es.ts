import type { Dict } from "../types";

export const es: Dict = {
  meta: {
    title: "Ridge — Isla Dinámica para macOS",
    description:
      "Ridge lleva la Isla Dinámica al Mac. En pantallas con muesca se funde con ella; en el resto se convierte en una cápsula en el borde superior. Avisos, música, temporizador de concentración y capturas de pantalla en un mismo sitio. US$19.9, pago único.",
  },
  a11y: {
    brand: "Inicio de Ridge",
    nav: "Navegación principal",
    lang: "Idioma",
    pause: "Pausar la demo",
    play: "Reproducir la demo",
    scenes: "Escenas de la demo",
    stageNotch: "Pantalla de MacBook con muesca recreada, con Ridge en su forma de muesca.",
    stageCapsule: "Pantalla externa sin muesca recreada, con Ridge en su forma de cápsula.",
  },
  nav: { demo: "Demo", features: "Funciones", pricing: "Precio", faq: "Preguntas frecuentes", download: "Descargar" },
  hero: {
    eyebrow: "Isla Dinámica para macOS",
    lead: "Con muesca, se funde con ella. Sin muesca, se convierte en una cápsula en el borde superior de la pantalla. Avisos, música, concentración y capturas de pantalla, todo en un mismo sitio.",
    ctaPrimary: "Descargar gratis",
    ctaSecondary: "Precio",
    note: "Requiere macOS 15.2 o posterior",
  },
  demo: {
    viewFull: "Vista completa",
    viewZoom: "Primer plano",
    notch: {
      eyebrow: "Pantallas con muesca",
      title: "Con muesca, crece a partir de ella.",
      body: "La isla se funde con la muesca y se extiende a ambos lados. Al recogerse, solo queda la cámara.",
    },
    capsule: {
      eyebrow: "Pantallas sin muesca",
      title: "Sin muesca, se convierte en una cápsula.",
      body: "Los mismos widgets y el mismo movimiento, dibujados como una cápsula de esquinas redondeadas en la parte superior de la pantalla. Cuando no hay nada que mostrar, desaparece por completo.",
    },
  },
  scenes: {
    idle: {
      title: "En reposo",
      notch: "Cuando no hay nada que mostrar, solo queda la muesca. No se dibuja ninguna isla vacía.",
      capsule: "Cuando no hay nada que mostrar, la cápsula se oculta por completo.",
    },
    music: {
      title: "Reproduciendo",
      notch: "Pulsa Reproducir en Música: la carátula y el ecualizador aparecen a ambos lados de la muesca. Lleva el puntero a la isla para desplegar el título, el progreso y los controles.",
      capsule: "Pulsa Reproducir en Música: la carátula y el ecualizador comparten una cápsula estrecha. Lleva el puntero a la cápsula para desplegar el título, el progreso y los controles.",
    },
    copied: {
      title: "Copiado",
      notch: "Al copiar, aparece una pequeña isla redonda a la derecha de la muesca durante unos 1,4 segundos.",
      capsule: "Al copiar, aparece una pequeña isla redonda en la parte superior de la pantalla.",
    },
    dual: {
      title: "Dos a la vez",
      notch: "Música y «Copiado» a la vez: la música en el ala izquierda y la isla redonda a la derecha.",
      capsule: "La música y «Copiado» forman dos cápsulas una junto a otra.",
    },
    focusMedia: {
      title: "Concentración + música",
      notch: "Temporizador y música a la vez: el temporizador ocupa el ala izquierda y la música, la derecha.",
      capsule: "El temporizador y la música se colocan uno junto al otro en dos cápsulas.",
    },
    focus: {
      title: "Temporizador de concentración",
      notch: "La cuenta atrás descansa sobre la muesca como un anillo y el tiempo restante. Lleva el puntero a la isla y el anillo deja paso a «+5m» y a un botón para detener.",
      capsule: "La cuenta atrás se convierte en una cápsula. Lleva el puntero a la cápsula y el anillo deja paso a «+5m» y a un botón para detener.",
    },
    download: {
      title: "Descargas",
      notch: "Mientras una descarga está en curso, el estado queda a la izquierda y el progreso a la derecha. Al terminar, la isla se abre en un panel con el nombre del archivo, su tamaño, la carpeta y una marca de verificación.",
      capsule: "Mientras una descarga está en curso, el estado, el progreso y el porcentaje van en una línea. Al terminar, la cápsula se abre en un panel con el nombre del archivo, su tamaño, la carpeta y una marca de verificación.",
    },
    meeting: {
      title: "Recordatorio de reunión",
      notch: "Antes de que empiece la reunión, la isla muestra una cuenta atrás. Lleva el puntero a la isla y el ala izquierda muestra el nombre de la reunión mientras la derecha se convierte en un botón «Unirse».",
      capsule: "Antes de que empiece la reunión, la isla muestra una cuenta atrás. Lleva el puntero a la isla para ver el nombre de la reunión y un botón «Unirse».",
    },
    tip: {
      title: "Avisos",
      notch: "Un aviso como «Batería baja» aparece a ambos lados de la muesca: el icono del accesorio a la izquierda y un pequeño anillo de carga a la derecha. Se recoge al cabo de unos dos segundos.",
      capsule: "Un aviso suelto se convierte en una cápsula centrada, con el icono del accesorio y un pequeño anillo de carga, y se recoge al cabo de unos dos segundos.",
    },
    battery: {
      title: "Batería del Mac",
      notch: "Cuando la batería de tu Mac está baja, la isla se abre en un panel con el nivel de carga y un icono de batería grande, y se oculta al cabo de unos tres segundos.",
      capsule: "Cuando la batería de tu Mac está baja, la cápsula se abre en un panel con el nivel de carga y un icono de batería grande, y se oculta al cabo de unos tres segundos.",
    },
    network: {
      title: "Red",
      notch: "Cuando se conecta el Wi-Fi, el nombre de la red y la latencia aparecen junto a la muesca y se ocultan al cabo de unos tres segundos.",
      capsule: "Cuando se conecta el Wi-Fi, el nombre de la red y la latencia aparecen en una cápsula y se ocultan al cabo de unos tres segundos.",
    },
    memory: {
      title: "Presión de memoria",
      notch: "Cuando falta memoria, el uso aparece junto a la muesca. Lleva el puntero a la isla para silenciar los avisos o abrir los procesos.",
      capsule: "Cuando falta memoria, el uso aparece en una cápsula. Lleva el puntero a la cápsula para silenciar los avisos o abrir los procesos.",
    },
    screenCapture: {
      title: "Captura de pantalla",
      notch: "Captura y desplazar están una junto a otra. Lleva el puntero a la isla y pulsa Tab para cambiar entre ellas.",
      capsule: "Captura y desplazar están una junto a otra. Lleva el puntero a la cápsula y pulsa Tab para cambiar entre ellas.",
    },
    screenRecord: {
      title: "Grabación de pantalla",
      notch: "Mientras grabas, se muestran un punto rojo y el tiempo transcurrido. Lleva el puntero a la isla para detener la grabación.",
      capsule: "Mientras grabas, se muestran un punto rojo y el tiempo transcurrido. Lleva el puntero a la cápsula para detener la grabación.",
    },
    colorPick: {
      title: "Selector de color",
      notch: "Mientras el selector está activo, la isla es solo suya. Esc lo cancela.",
      capsule: "Mientras el selector está activo, la isla es solo suya. Esc lo cancela.",
    },
  },
  island: {
    device: "Magic Mouse",
    downloading: "Descargando",
    downloaded: "Descarga completada",
    open: "Abrir",
    screenshot: "Captura",
    longScreenshot: "Desplazar",
    stop: "Detener",
    pickColor: "Clic para elegir",
    cancel: "Cancelar",
    join: "Unirse",
    meeting: "Revisión de diseño",
    folder: "Descargas",
    batteryLowTitle: "Batería 12%",
    batteryLowSubtitle: "Conecta el cargador o activa el modo de bajo consumo",
  },
  desktop: {
    finder: "Finder",
    music: "Música",
    menus: ["Archivo", "Edición", "Visualización", "Ir", "Ventana", "Ayuda"],
    sidebar: ["Escritorio", "Documentos", "Descargas"],
    icons: ["Proyectos", "Notas.txt"],
    musicSidebar: ["Inicio", "Radio", "Biblioteca"],
  },
  features: {
    title: "Funciones",
    body: "Todo lo que Ridge muestra en pantalla, agrupado por uso.",
    groups: [
      {
        title: "Avisos",
        body: "Solo aparecen cuando hacen falta y se recogen al cabo de unos dos segundos. Puedes ajustar el tiempo de visualización entre 1 y 10 segundos.",
        items: [
          {
            title: "Avisos instantáneos",
            body: "Elementos copiados, batería de los accesorios y del Mac, cambios de red, modo Concentración del sistema, presión de memoria, recordatorios para levantarte y cuotas de IA comparten el mismo canal.",
          },
          {
            title: "Recordatorios de reuniones",
            body: "Ridge lee tu calendario y muestra una cuenta atrás en la isla antes de que empiece una reunión, con un color que se intensifica cuanto más cerca está. Lleva el puntero a la isla para unirte con un clic.",
          },
          {
            title: "Descargas",
            body: "Ridge vigila las descargas del navegador, muestra el progreso mientras se ejecutan y ofrece abrir el archivo al terminar.",
          },
        ],
      },
      {
        title: "Siempre presentes",
        body: "Mientras están activos, permanecen en la parte superior de la pantalla y pueden compartir sitio con un aviso, a izquierda y derecha.",
        items: [
          {
            title: "Reproduciendo",
            body: "La carátula y el ecualizador se sitúan a ambos lados de la muesca. Lleva el puntero a la isla para ver el título, el progreso y los controles de reproducción.",
          },
          {
            title: "Temporizador de concentración",
            body: "Cuenta atrás o cronómetro, ampliable cuando lo necesites, y al terminar verás cuánto tiempo has estado concentrado.",
          },
          {
            title: "Uno junto a otro",
            body: "Reuniones, descargas, temporizadores, música y «Copiado» pueden aparecer a la vez y repartirse las dos alas según su prioridad.",
          },
        ],
      },
      {
        title: "Herramientas",
        body: "Se inician con un atajo global o desde el centro de control de la barra de menús. Mientras están activas, la isla es solo suya.",
        items: [
          {
            title: "Captura de pantalla y captura con desplazamiento",
            body: "⌥⌘S para una captura de pantalla y ⌥⌘L para una captura con desplazamiento. Pasa el puntero sobre una ventana para ajustarte a ella, o arrastra para seleccionar una zona libre. La captura con desplazamiento se desplaza sola y une las imágenes.",
          },
          {
            title: "Grabación de pantalla",
            body: "⌥⌘R, selecciona una zona y empieza la grabación. La isla muestra el tiempo transcurrido y «Detener» guarda el vídeo.",
          },
          {
            title: "Selector de color",
            body: "Elige cualquier color de la pantalla con el cuentagotas. El valor se copia automáticamente.",
          },
          {
            title: "Reconocimiento de texto",
            body: "Dibuja un recuadro sobre una zona de la pantalla para reconocer su texto. El resultado se copia automáticamente.",
          },
        ],
      },
      {
        title: "Centro de control de la barra de menús",
        body: "Haz clic en el icono de Ridge de la barra de menús. Todo lo demás está aquí.",
        items: [
          {
            title: "Portapapeles",
            body: "Busca en tu historial de copias y recupera cualquier elemento anterior con un clic.",
          },
          {
            title: "Reloj mundial, bolsa y volumen",
            body: "Ciudades fijadas, tu lista de valores y el volumen por aplicación, en el mismo panel.",
          },
          {
            title: "Batería de los accesorios",
            body: "Consulta de un vistazo la carga de tus accesorios Bluetooth. Si la batería está baja, llena o se conectan, también aparece un aviso en la isla.",
          },
          {
            title: "AirDrop",
            body: "Arrastra un archivo hacia la muesca y la isla se abre como zona de entrega. Suéltalo para iniciar un AirDrop.",
          },
        ],
      },
    ],
  },
  pricing: {
    title: "Precio",
    body: "Paga una vez y úsalo para siempre.",
    amount: "US$19.9",
    unit: "Pago único · Sin suscripción",
    items: [
      "Todas las funciones actuales están incluidas",
      "Las próximas actualizaciones están incluidas",
      "Sin cuota anual ni renovaciones",
      "No hace falta crear ninguna cuenta",
      "Los permisos solo se piden para las funciones que actives; todo viene desactivado de serie",
    ],
    download: "Descargar gratis",
    buy: "Comprar (próximamente)",
    trial: "Prueba gratis durante 3 días después de descargar.",
    note: "Requiere macOS 15.2 o posterior.",
  },
  dialog: {
    title: "Elige tu chip",
    lead: "Descarga el instalador que corresponde a tu Mac.",
    close: "Cerrar",
    apple: { title: "Chip de Apple", detail: "M1 / M2 / M3 / M4 …" },
    intel: { title: "Intel", detail: "Procesadores Intel" },
    how: {
      title: "Cómo saber qué chip tienes",
      menu: "menú Apple",
      about: "Acerca de este Mac",
      chip: "Chip",
      note: "Apple muestra M1, M2, M3…; Intel muestra Intel …",
    },
    about: { title: "Acerca de este Mac", chip: "Chip", memory: "Memoria" },
  },
  install: {
    title: "Instalar Ridge",
    lead: "Abre el instalador descargado y arrastra Ridge a la carpeta «{folder}».",
    dragHint: "Arrastra el icono de Ridge a la carpeta «{folder}»",
    dropped: "Ridge ya está en la carpeta «{folder}»",
    steps: [
      { title: "Abrir el instalador", body: "Haz doble clic en el instalador de Ridge de la carpeta «{downloads}» para abrir su ventana." },
      { title: "Arrastrar a «{folder}»", body: "Arrastra el icono de Ridge de la izquierda a la carpeta «{folder}» de la derecha y suelta para terminar la instalación." },
      { title: "Primera apertura", body: "Si macOS indica que la app procede de Internet o de un desarrollador no identificado, haz clic en «Abrir»." },
    ],
    back: "Volver al inicio",
  },
  faq: {
    title: "Preguntas frecuentes",
    items: [
      {
        q: "¿Cómo decide Ridge entre la muesca y la cápsula?",
        a: "Solo mira el hardware. Si la pantalla tiene muesca, la isla se funde con ella. Si no la tiene, se convierte en una cápsula justo debajo del borde superior. Cada pantalla se evalúa por separado: en un MacBook con muesca, un monitor externo muestra la cápsula.",
      },
      {
        q: "¿Qué versiones de macOS admite?",
        a: "macOS 15.2 o posterior.",
      },
      {
        q: "¿Es una suscripción?",
        a: "No. Pagas US$19.9 una vez y es tuyo.",
      },
      {
        q: "¿Qué permisos necesita Ridge?",
        a: "Se piden por función: calendario, grabación de pantalla, accesibilidad, Bluetooth, ubicación, acceso total al disco y monitorización de entrada. Un permiso solo se solicita cuando activas la función que lo necesita, y sin tu autorización esa función no funciona.",
      },
      {
        q: "¿Se suben mis datos?",
        a: "Tus ajustes, el historial del portapapeles y los registros de concentración se quedan en tu Mac. Solo las cotizaciones de bolsa y la comprobación de actualizaciones necesitan conexión.",
      },
      {
        q: "¿Puedo usarlo en varias pantallas?",
        a: "Sí. Cada pantalla tiene su propia isla y puedes activarlas o desactivarlas por separado. Los avisos aparecen en todas las pantallas; el despliegue solo ocurre en la que está el puntero.",
      },
      {
        q: "¿La demo de esta página es una grabación de pantalla?",
        a: "No. Las pantallas están dibujadas con las mismas medidas y valores de animación que la app, para mostrar cómo se ven las dos formas.",
      },
      {
        q: "¿Qué idiomas admite la app?",
        a: "La app admite chino simplificado, chino tradicional, inglés, japonés, coreano, alemán, francés, español, portugués (Brasil), ruso e italiano. De forma predeterminada sigue el idioma del sistema; puedes cambiarlo en Configuración › General.",
      },
    ],
  },
  footer: {
    note: "La isla de estas demos está dibujada con las medidas y los valores de animación de la app Ridge.",
    wallpaper: "El fondo de pantalla de la demo está generado con IA.",
    rights: "© 2026 Ridge",
  },
};
