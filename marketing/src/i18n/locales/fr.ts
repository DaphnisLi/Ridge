import type { Dict } from "../types";

export const fr: Dict = {
  meta: {
    title: "Ridge — Dynamic Island pour macOS",
    description:
      "Ridge apporte Dynamic Island au Mac. Sur les écrans avec encoche, l’île se fond dans l’encoche ; sur les autres, elle devient une capsule au bord supérieur. Alertes, musique, minuteur de concentration et captures d’écran au même endroit. US$19.9, achat unique.",
  },
  a11y: {
    brand: "Accueil de Ridge",
    nav: "Navigation principale",
    lang: "Langue",
    pause: "Mettre la démo en pause",
    play: "Lire la démo",
    scenes: "Scènes de la démo",
    stageNotch: "Écran de MacBook avec encoche reconstitué, montrant Ridge dans sa forme encoche.",
    stageCapsule: "Écran externe sans encoche reconstitué, montrant Ridge dans sa forme capsule.",
  },
  nav: { demo: "Démo", features: "Fonctionnalités", pricing: "Prix", faq: "FAQ", download: "Télécharger" },
  hero: {
    eyebrow: "Dynamic Island pour macOS",
    lead: "Avec une encoche, elle s’y fond. Sans encoche, elle devient une capsule au bord supérieur de l’écran. Alertes, musique, concentration et captures d’écran, tout au même endroit.",
    ctaPrimary: "Télécharger gratuitement",
    ctaSecondary: "Prix",
    note: "Nécessite macOS 15.2 ou ultérieur",
  },
  demo: {
    viewFull: "Vue d’ensemble",
    viewZoom: "Gros plan",
    notch: {
      eyebrow: "Écrans avec encoche",
      title: "Avec une encoche, elle en surgit.",
      body: "L’île se fond dans l’encoche et s’étend de part et d’autre. Une fois refermée, seule la caméra reste visible.",
    },
    capsule: {
      eyebrow: "Écrans sans encoche",
      title: "Sans encoche, elle devient une capsule.",
      body: "Les mêmes widgets, les mêmes animations, dessinés en capsule aux coins arrondis tout en haut de l’écran. Quand il n’y a rien à afficher, elle disparaît complètement.",
    },
  },
  scenes: {
    idle: {
      title: "Au repos",
      notch: "Quand il n’y a rien à afficher, seule l’encoche reste visible. Aucune île vide n’est dessinée.",
      capsule: "Quand il n’y a rien à afficher, la capsule disparaît complètement.",
    },
    music: {
      title: "Lecture en cours",
      notch: "Appuyez sur Lecture dans Musique : la pochette et l’égaliseur apparaissent de part et d’autre de l’encoche. Amenez le pointeur sur l’île pour afficher le titre, la progression et les commandes.",
      capsule: "Appuyez sur Lecture dans Musique : la pochette et l’égaliseur se partagent une capsule étroite. Amenez le pointeur sur la capsule pour afficher le titre, la progression et les commandes.",
    },
    copied: {
      title: "Copié",
      notch: "Après une copie, une petite île ronde apparaît à droite de l’encoche pendant environ 1,4 seconde.",
      capsule: "Après une copie, une petite île ronde apparaît en haut de l’écran.",
    },
    dual: {
      title: "Deux à la fois",
      notch: "Musique et « Copié » en même temps : la musique sur l’aile gauche, l’île ronde à droite.",
      capsule: "La musique et « Copié » forment deux capsules côte à côte.",
    },
    focusMedia: {
      title: "Concentration + musique",
      notch: "Minuteur et musique en même temps : le minuteur prend l’aile gauche, la musique la droite.",
      capsule: "Le minuteur et la musique se placent côte à côte dans deux capsules.",
    },
    focus: {
      title: "Minuteur de concentration",
      notch: "Le compte à rebours repose sur l’encoche sous forme d’anneau et de temps restant. Amenez le pointeur sur l’île : l’anneau cède la place à « +5m » et à un bouton Arrêter.",
      capsule: "Le compte à rebours devient une capsule. Amenez le pointeur sur la capsule : l’anneau cède la place à « +5m » et à un bouton Arrêter.",
    },
    download: {
      title: "Téléchargements",
      notch: "Pendant un téléchargement, l’état est à gauche et la progression à droite. Une fois terminé, l’île s’ouvre en panneau avec le nom du fichier, sa taille, son dossier et une coche.",
      capsule: "Pendant un téléchargement, l’état, la progression et le pourcentage tiennent sur une ligne. Une fois terminé, la capsule s’ouvre en panneau avec le nom du fichier, sa taille, son dossier et une coche.",
    },
    meeting: {
      title: "Rappel de réunion",
      notch: "Avant le début de la réunion, l’île affiche un compte à rebours. Amenez le pointeur sur l’île : l’aile gauche affiche le nom de la réunion et l’aile droite devient un bouton « Rejoindre ».",
      capsule: "Avant le début de la réunion, l’île affiche un compte à rebours. Amenez le pointeur sur l’île pour voir le nom de la réunion et un bouton « Rejoindre ».",
    },
    tip: {
      title: "Alertes",
      notch: "Une alerte comme « Batterie faible » apparaît de part et d’autre de l’encoche : l’icône de l’accessoire à gauche, un petit anneau de charge à droite. Elle se referme au bout d’environ deux secondes.",
      capsule: "Une alerte seule devient une capsule centrée, avec l’icône de l’accessoire et un petit anneau de charge, puis se referme au bout d’environ deux secondes.",
    },
    battery: {
      title: "Batterie du Mac",
      notch: "Lorsque la batterie de votre Mac est faible, l’île s’ouvre en panneau avec le niveau de charge et une grande icône de batterie, puis disparaît au bout d’environ trois secondes.",
      capsule: "Lorsque la batterie de votre Mac est faible, la capsule s’ouvre en panneau avec le niveau de charge et une grande icône de batterie, puis disparaît au bout d’environ trois secondes.",
    },
    network: {
      title: "Réseau",
      notch: "Une fois le Wi-Fi connecté, le nom du réseau et la latence apparaissent près de l’encoche, puis disparaissent au bout d’environ trois secondes.",
      capsule: "Une fois le Wi-Fi connecté, le nom du réseau et la latence apparaissent dans une capsule, puis disparaissent au bout d’environ trois secondes.",
    },
    memory: {
      title: "Pression mémoire",
      notch: "Lorsque la mémoire est insuffisante, l’utilisation apparaît près de l’encoche. Amenez le pointeur sur l’île pour couper les alertes ou ouvrir les processus.",
      capsule: "Lorsque la mémoire est insuffisante, l’utilisation apparaît dans une capsule. Amenez le pointeur sur la capsule pour couper les alertes ou ouvrir les processus.",
    },
    screenCapture: {
      title: "Capture d’écran",
      notch: "Capture et défilement sont côte à côte. Amenez le pointeur sur l’île, puis appuyez sur Tab pour passer de l’une à l’autre.",
      capsule: "Capture et défilement sont côte à côte. Amenez le pointeur sur la capsule, puis appuyez sur Tab pour passer de l’une à l’autre.",
    },
    screenRecord: {
      title: "Enregistrement de l’écran",
      notch: "Pendant l’enregistrement, un point rouge et la durée sont affichés. Amenez le pointeur sur l’île pour arrêter.",
      capsule: "Pendant l’enregistrement, un point rouge et la durée sont affichés. Amenez le pointeur sur la capsule pour arrêter.",
    },
    colorPick: {
      title: "Pipette",
      notch: "Tant que la pipette est active, l’île lui est réservée. Échap annule.",
      capsule: "Tant que la pipette est active, l’île lui est réservée. Échap annule.",
    },
  },
  island: {
    device: "Magic Mouse",
    downloading: "Téléchargement en cours",
    downloaded: "Téléchargement terminé",
    open: "Ouvrir",
    screenshot: "Capture",
    longScreenshot: "Défilement",
    stop: "Arrêter",
    pickColor: "Cliquer pour prélever",
    cancel: "Annuler",
    join: "Rejoindre",
    meeting: "Revue de design",
    folder: "Téléchargements",
    batteryLowTitle: "Batterie 12%",
    batteryLowSubtitle: "Branchez l’adaptateur ou activez le mode Économie d’énergie",
  },
  desktop: {
    finder: "Finder",
    music: "Musique",
    menus: ["Fichier", "Édition", "Présentation", "Aller", "Fenêtre", "Aide"],
    sidebar: ["Bureau", "Documents", "Téléchargements"],
    icons: ["Projets", "Notes.txt"],
    musicSidebar: ["Accueil", "Radio", "Bibliothèque"],
  },
  features: {
    title: "Fonctionnalités",
    body: "Tout ce que Ridge affiche à l’écran, regroupé par usage.",
    groups: [
      {
        title: "Alertes",
        body: "Elles n’apparaissent que lorsque c’est nécessaire et se referment au bout d’environ deux secondes. La durée d’affichage est réglable de 1 à 10 secondes.",
        items: [
          {
            title: "Alertes instantanées",
            body: "Éléments copiés, batterie des accessoires et du Mac, changements de réseau, mode Concentration du système, pression mémoire, rappels d’assise et quotas IA passent par le même canal.",
          },
          {
            title: "Rappels de réunion",
            body: "Ridge lit votre calendrier et affiche un compte à rebours sur l’île avant le début d’une réunion, avec une couleur qui s’intensifie à mesure qu’elle approche. Amenez le pointeur sur l’île pour rejoindre la réunion en un clic.",
          },
          {
            title: "Téléchargements",
            body: "Ridge suit les téléchargements du navigateur, affiche la progression en cours et propose d’ouvrir le fichier à la fin.",
          },
        ],
      },
      {
        title: "Toujours présents",
        body: "Tant qu’ils sont actifs, ils restent en haut de l’écran et peuvent partager la place avec une alerte, à gauche et à droite.",
        items: [
          {
            title: "Lecture en cours",
            body: "La pochette et l’égaliseur se placent de part et d’autre de l’encoche. Amenez le pointeur sur l’île pour afficher le titre, la progression et les commandes.",
          },
          {
            title: "Minuteur de concentration",
            body: "Compte à rebours ou chronomètre, prolongeable si besoin, et la durée de votre session s’affiche à la fin.",
          },
          {
            title: "Côte à côte",
            body: "Réunions, téléchargements, minuteurs, musique et « Copié » peuvent apparaître ensemble et se répartir les deux ailes selon leur priorité.",
          },
        ],
      },
      {
        title: "Outils",
        body: "Lancez-les avec un raccourci global ou depuis le centre de contrôle de la barre des menus. Pendant qu’ils sont actifs, l’île leur est réservée.",
        items: [
          {
            title: "Capture d’écran et capture défilante",
            body: "⌥⌘S pour une capture d’écran, ⌥⌘L pour une capture défilante. Survolez une fenêtre pour vous y accrocher, ou faites glisser pour sélectionner une zone libre. La capture défilante fait défiler la page et assemble les images automatiquement.",
          },
          {
            title: "Enregistrement de l’écran",
            body: "⌥⌘R, sélectionnez une zone et l’enregistrement démarre. L’île affiche la durée, et « Arrêter » enregistre la vidéo.",
          },
          {
            title: "Pipette",
            body: "Prélevez n’importe quelle couleur à l’écran. Sa valeur est copiée automatiquement.",
          },
          {
            title: "Reconnaissance de texte",
            body: "Tracez un cadre autour d’une zone de l’écran pour en reconnaître le texte. Le résultat est copié automatiquement.",
          },
        ],
      },
      {
        title: "Centre de contrôle de la barre des menus",
        body: "Cliquez sur l’icône Ridge dans la barre des menus. Tout le reste se trouve ici.",
        items: [
          {
            title: "Presse-papiers",
            body: "Recherchez dans votre historique de copie et reprenez un élément précédent en un clic.",
          },
          {
            title: "Horloge mondiale, actions et volume",
            body: "Villes épinglées, votre liste de suivi et le volume par application, dans le même panneau.",
          },
          {
            title: "Batterie des accessoires",
            body: "Voyez d’un coup d’œil la charge de vos accessoires Bluetooth. Batterie faible, pleine ou connexion s’affichent aussi sur l’île.",
          },
          {
            title: "AirDrop",
            body: "Faites glisser un fichier vers l’encoche : l’île s’ouvre comme zone de dépôt. Relâchez pour lancer un AirDrop.",
          },
        ],
      },
    ],
  },
  pricing: {
    title: "Prix",
    body: "Payez une fois, utilisez pour toujours.",
    amount: "US$19.9",
    unit: "Achat unique · Sans abonnement",
    items: [
      "Toutes les fonctionnalités existantes sont incluses",
      "Les futures mises à jour sont incluses",
      "Aucun frais annuel, rien à renouveler",
      "Aucun compte à créer",
      "Les autorisations ne sont demandées que pour les fonctionnalités que vous activez ; tout est désactivé par défaut",
    ],
    download: "Télécharger gratuitement",
    buy: "Acheter (bientôt disponible)",
    trial: "Essai gratuit de 3 jours après le téléchargement.",
    note: "Nécessite macOS 15.2 ou ultérieur.",
  },
  dialog: {
    title: "Choisissez votre puce",
    lead: "Téléchargez le programme d’installation correspondant à votre Mac.",
    close: "Fermer",
    apple: { title: "Puce Apple", detail: "M1 / M2 / M3 / M4 …" },
    intel: { title: "Intel", detail: "Processeurs Intel" },
    how: {
      title: "Comment identifier votre puce",
      menu: "menu Apple",
      about: "À propos de ce Mac",
      chip: "Puce",
      note: "Apple affiche M1, M2, M3… ; Intel affiche Intel …",
    },
    about: { title: "À propos de ce Mac", chip: "Puce", memory: "Mémoire" },
  },
  install: {
    title: "Installer Ridge",
    lead: "Ouvrez le programme d’installation téléchargé, puis glissez Ridge dans le dossier « {folder} ».",
    dragHint: "Glissez l’icône de Ridge sur le dossier « {folder} »",
    dropped: "Ridge se trouve maintenant dans le dossier « {folder} »",
    steps: [
      { title: "Ouvrir le programme d’installation", body: "Double-cliquez sur le programme d’installation de Ridge dans votre dossier « {downloads} » pour ouvrir sa fenêtre." },
      { title: "Glisser dans « {folder} »", body: "Glissez l’icône de Ridge, à gauche, sur le dossier « {folder} », à droite, puis relâchez pour terminer l’installation." },
      { title: "Premier lancement", body: "Si macOS indique que l’application provient d’Internet ou d’un développeur non identifié, cliquez sur « Ouvrir »." },
    ],
    back: "Retour à l’accueil",
  },
  faq: {
    title: "Questions fréquentes",
    items: [
      {
        q: "Comment Ridge choisit-il entre l’encoche et la capsule ?",
        a: "Il ne regarde que le matériel. Si l’écran a une encoche, l’île s’y fond. S’il n’en a pas, elle devient une capsule juste sous le bord supérieur. Chaque écran est évalué séparément : sur un MacBook avec encoche, un écran externe affiche donc la capsule.",
      },
      {
        q: "Quelles versions de macOS sont prises en charge ?",
        a: "macOS 15.2 ou ultérieur.",
      },
      {
        q: "S’agit-il d’un abonnement ?",
        a: "Non. Vous payez US$19.9 une fois et c’est acquis.",
      },
      {
        q: "De quelles autorisations Ridge a-t-il besoin ?",
        a: "Elles sont demandées par fonctionnalité : calendrier, enregistrement de l’écran, accessibilité, Bluetooth, localisation, accès complet au disque et surveillance de la saisie. Une autorisation n’est demandée que lorsque vous activez la fonctionnalité correspondante, et rien ne fonctionne sans votre accord.",
      },
      {
        q: "Mes données sont-elles envoyées en ligne ?",
        a: "Vos réglages, l’historique du presse-papiers et vos sessions de concentration restent sur votre Mac. Seuls les cours de bourse et la recherche de mises à jour nécessitent une connexion.",
      },
      {
        q: "Puis-je l’utiliser sur plusieurs écrans ?",
        a: "Oui. Chaque écran a sa propre île, que vous pouvez activer ou désactiver individuellement. Les alertes apparaissent sur tous les écrans ; le déploiement n’a lieu que là où se trouve le pointeur.",
      },
      {
        q: "La démo de cette page est-elle un enregistrement d’écran ?",
        a: "Non. Les écrans sont dessinés avec les mêmes dimensions et les mêmes valeurs d’animation que l’application, pour montrer l’allure des deux formes.",
      },
      {
        q: "Quelles langues l’application prend-elle en charge ?",
        a: "L’app prend en charge le chinois simplifié, le chinois traditionnel, l’anglais, le japonais, le coréen, l’allemand, le français, l’espagnol, le portugais (Brésil), le russe et l’italien. Elle suit la langue du système par défaut ; vous pouvez la changer dans Réglages › Général.",
      },
    ],
  },
  footer: {
    note: "L’île de ces démos est dessinée avec les dimensions et les valeurs d’animation de l’application Ridge.",
    wallpaper: "Le fond d’écran de la démo est généré par IA.",
    rights: "© 2026 Ridge",
  },
};
