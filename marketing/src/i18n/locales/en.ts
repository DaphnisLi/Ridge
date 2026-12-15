import type { Dict } from "../types";

export const en: Dict = {
  meta: {
    title: "Ridge — Dynamic Island for macOS",
    description:
      "Ridge brings the Dynamic Island to your Mac. On notched displays it hugs the notch; on every other screen it becomes a capsule at the top edge. Alerts, music, focus timers and screen capture, all in one place. US$19.9, one-time purchase.",
  },
  a11y: {
    brand: "Ridge home",
    nav: "Main navigation",
    lang: "Language",
    pause: "Pause demo",
    play: "Play demo",
    scenes: "Demo scenes",
    stageNotch: "Simulated MacBook screen with a notch, showing Ridge in its notch form.",
    stageCapsule: "Simulated external display without a notch, showing Ridge in its capsule form.",
  },
  nav: { demo: "Demo", features: "Features", pricing: "Pricing", faq: "FAQ", download: "Download" },
  hero: {
    eyebrow: "Dynamic Island for macOS",
    lead: "On notched displays it hugs the notch. Everywhere else it becomes a capsule at the top edge. Alerts, music, focus and screen capture, all in one place.",
    ctaPrimary: "Free download",
    ctaSecondary: "Pricing",
    note: "Requires macOS 15.2 or later",
  },
  demo: {
    viewFull: "Full view",
    viewZoom: "Close-up",
    notch: {
      eyebrow: "Notched display",
      title: "With a notch, it grows out of it.",
      body: "The island merges with the hardware notch and spreads to either side. When it collapses, nothing is left but the camera.",
    },
    capsule: {
      eyebrow: "Displays without a notch",
      title: "Without a notch, it becomes a capsule.",
      body: "The same widgets and the same motion, drawn as a rounded capsule at the top of the screen. With nothing to show, it disappears completely.",
    },
  },
  scenes: {
    idle: {
      title: "Idle",
      notch: "With nothing to show, only the hardware notch remains. No empty island is drawn.",
      capsule: "With nothing to show, the capsule hides completely.",
    },
    music: {
      title: "Now playing",
      notch: "Press play in the Music app and the artwork and equalizer appear on either side of the notch. Move the pointer onto the island to expand it into the track, progress and playback controls.",
      capsule: "Press play in the Music app and the artwork and equalizer share one narrow capsule. Move the pointer onto it to expand into the track, progress and playback controls.",
    },
    copied: {
      title: "Copied",
      notch: "After a copy, a small round island appears to the right of the notch for about 1.4 seconds.",
      capsule: "After a copy, a small round island appears at the top of the screen.",
    },
    dual: {
      title: "Two at once",
      notch: "Music and a copied item at the same time: music on the left wing, the round island on the right.",
      capsule: "Music and a copied item become two capsules side by side.",
    },
    focusMedia: {
      title: "Focus + music",
      notch: "A timer and music at the same time: the timer takes the left wing, music the right.",
      capsule: "The timer and music sit side by side as two capsules.",
    },
    focus: {
      title: "Focus timer",
      notch: "The countdown rests on the notch as a ring and the time left. Move the pointer onto the island and the ring gives way to +5m and a stop button.",
      capsule: "The countdown becomes one capsule. Move the pointer onto it and the ring gives way to +5m and a stop button.",
    },
    download: {
      title: "Downloads",
      notch: "While a download runs, the status sits on the left and the progress on the right. When it finishes, the island opens into a panel with the file, its size and folder, and a check mark.",
      capsule: "While a download runs, status, progress and percentage run in one line. When it finishes, the capsule opens into a panel with the file, its size and folder, and a check mark.",
    },
    meeting: {
      title: "Meeting reminder",
      notch: "A countdown appears before the meeting starts. Move the pointer onto the island and the left wing shows the meeting name while the right wing turns into a Join button.",
      capsule: "A countdown appears before the meeting starts. Move the pointer onto the island to see the meeting name and a Join button.",
    },
    tip: {
      title: "Alerts",
      notch: "A low-battery alert shows the accessory on the left wing and a small charge ring on the right, then clears after about two seconds.",
      capsule: "A single alert becomes one centered capsule, with the accessory and a small charge ring, and clears after about two seconds.",
    },
    battery: {
      title: "Mac battery",
      notch: "When your Mac's battery runs low, the island opens into a panel with the charge level and a large battery icon, then clears after about three seconds.",
      capsule: "When your Mac's battery runs low, the capsule opens into a panel with the charge level and a large battery icon, then clears after about three seconds.",
    },
    network: {
      title: "Network",
      notch: "When Wi-Fi connects, the network name and latency appear beside the notch and clear after about three seconds.",
      capsule: "When Wi-Fi connects, the network name and latency appear in one capsule and clear after about three seconds.",
    },
    memory: {
      title: "Memory pressure",
      notch: "When memory runs short, the usage appears beside the notch. Move the pointer onto the island for mute and process controls.",
      capsule: "When memory runs short, the usage appears in one capsule. Move the pointer onto it for mute and process controls.",
    },
    screenCapture: {
      title: "Screenshot",
      notch: "Screenshot and scrolling capture sit side by side. Move the pointer onto the island, then press Tab to switch between them.",
      capsule: "Screenshot and scrolling capture sit side by side. Move the pointer onto the island, then press Tab to switch between them.",
    },
    screenRecord: {
      title: "Screen recording",
      notch: "While recording, a red dot and the elapsed time are shown. Move the pointer onto the island to stop.",
      capsule: "While recording, a red dot and the elapsed time are shown. Move the pointer onto the island to stop.",
    },
    colorPick: {
      title: "Color picker",
      notch: "The island is reserved for the picker while it is active. Press Esc to cancel.",
      capsule: "The island is reserved for the picker while it is active. Press Esc to cancel.",
    },
  },
  island: {
    device: "Magic Mouse",
    downloading: "Downloading",
    downloaded: "Download complete",
    open: "Open",
    screenshot: "Screenshot",
    longScreenshot: "Scrolling",
    stop: "Stop",
    pickColor: "Click to pick",
    cancel: "Cancel",
    join: "Join",
    meeting: "Design review",
    folder: "Downloads",
    batteryLowTitle: "12% Battery",
    batteryLowSubtitle: "Plug in or enable Low Power Mode",
  },
  desktop: {
    finder: "Finder",
    music: "Music",
    menus: ["File", "Edit", "View", "Go", "Window", "Help"],
    sidebar: ["Desktop", "Documents", "Downloads"],
    icons: ["Projects", "Notes.txt"],
    musicSidebar: ["Home", "Radio", "Library"],
  },
  features: {
    title: "Features",
    body: "Everything Ridge puts on screen, grouped by what it does.",
    groups: [
      {
        title: "Alerts",
        body: "They appear only when needed and clear after about two seconds. You can set the dwell time anywhere from 1 to 10 seconds.",
        items: [
          {
            title: "Instant alerts",
            body: "Copied items, accessory and Mac battery, network changes, system Focus, memory pressure, sitting reminders and AI quota all share one alert channel.",
          },
          {
            title: "Meeting reminders",
            body: "Ridge reads your calendar and counts down on the island before a meeting starts, changing color as it gets close. Move the pointer onto the island to join with one click.",
          },
          {
            title: "Downloads",
            body: "Ridge watches browser downloads, shows progress while they run and offers to open the file when they finish.",
          },
        ],
      },
      {
        title: "Always there",
        body: "These stay at the top of the screen while they are active, and can share it with an alert as left and right wings.",
        items: [
          {
            title: "Now Playing",
            body: "The artwork and equalizer sit on either side of the notch. Move the pointer onto the island for the track, progress and playback controls.",
          },
          {
            title: "Focus timer",
            body: "Count down or count up, extend when you need more time, and see how long you focused when the session ends.",
          },
          {
            title: "Side by side",
            body: "Meetings, downloads, timers, music and copied items can appear together, taking a wing each by priority.",
          },
        ],
      },
      {
        title: "Tools",
        body: "Start them with a global shortcut or from the menu bar. While one is active, it has the island to itself.",
        items: [
          {
            title: "Screenshot and scrolling capture",
            body: "⌥⌘S for a screenshot, ⌥⌘L for a scrolling capture. Hover to snap to a window, drag to select any area; scrolling capture scrolls and stitches automatically.",
          },
          {
            title: "Screen recording",
            body: "⌥⌘R, select an area and recording starts. The island shows the elapsed time, and Stop saves the video.",
          },
          {
            title: "Color picker",
            body: "Pick any color on screen with the eyedropper. The value is copied automatically.",
          },
          {
            title: "Text selection",
            body: "Drag over an area of the screen to recognize its text. The result is copied automatically.",
          },
        ],
      },
      {
        title: "Menu bar control center",
        body: "Click the Ridge icon in the menu bar. Everything else lives here.",
        items: [
          {
            title: "Clipboard",
            body: "Search your copy history and paste any earlier item with a click.",
          },
          {
            title: "World clock, stocks and volume",
            body: "Pinned cities, your watchlist and per-app volume, all in the same panel.",
          },
          {
            title: "Accessory battery",
            body: "See the charge of your Bluetooth accessories at a glance. Low, full and connected events also appear on the island.",
          },
          {
            title: "AirDrop",
            body: "Drag a file toward the notch and the island opens as a drop target. Let go to start an AirDrop.",
          },
        ],
      },
    ],
  },
  pricing: {
    title: "Pricing",
    body: "Pay once, use forever.",
    amount: "US$19.9",
    unit: "One-time purchase · No subscription",
    items: [
      "Every existing feature included",
      "Future updates included",
      "No yearly fee and nothing to renew",
      "No account to create",
      "Permissions are requested only for the features you turn on; everything starts switched off",
    ],
    download: "Free download",
    buy: "Buy (coming soon)",
    trial: "Try it free for 3 days after downloading.",
    note: "Requires macOS 15.2 or later.",
  },
  dialog: {
    title: "Choose your chip",
    lead: "Download the installer that matches your Mac.",
    close: "Close",
    apple: { title: "Apple silicon", detail: "M1 / M2 / M3 / M4 …" },
    intel: { title: "Intel", detail: "Intel processors" },
    how: {
      title: "How to check your chip",
      menu: "Apple menu",
      about: "About This Mac",
      chip: "Chip",
      note: "Apple silicon shows M1, M2, M3…; Intel shows Intel …",
    },
    about: { title: "About This Mac", chip: "Chip", memory: "Memory" },
  },
  install: {
    title: "Install Ridge",
    lead: "Open the downloaded installer and drag Ridge into the {folder} folder.",
    dragHint: "Drag the Ridge icon onto the {folder} folder",
    dropped: "Ridge is now in the {folder} folder",
    steps: [
      { title: "Open the installer", body: "Double-click the Ridge installer in your {downloads} folder to open its window." },
      { title: "Drag it into {folder}", body: "Drag the Ridge icon on the left onto the {folder} folder on the right, then let go to finish." },
      { title: "First launch", body: "If macOS says the app is from the Internet or from an unidentified developer, click Open." },
    ],
    back: "Back to home",
  },
  faq: {
    title: "Frequently asked questions",
    items: [
      {
        q: "How does Ridge decide between the notch and the capsule?",
        a: "It looks at the hardware only. If the screen has a notch, the island merges with it. If it does not, the island becomes a capsule just below the top edge. Each display is judged on its own, so an external monitor next to a notched MacBook gets the capsule.",
      },
      {
        q: "Which macOS versions are supported?",
        a: "macOS 15.2 or later.",
      },
      {
        q: "Is it a subscription?",
        a: "No. You pay US$19.9 once and keep it.",
      },
      {
        q: "What permissions does Ridge need?",
        a: "It asks for them per feature: calendar, screen recording, accessibility, Bluetooth, location, full disk access and input monitoring. A permission is requested only when you turn on the feature that needs it, and nothing works without your consent.",
      },
      {
        q: "Is my data uploaded?",
        a: "Your settings, clipboard history and focus records stay on your Mac. The only features that go online are stock quotes and update checks.",
      },
      {
        q: "Can I use it on more than one display?",
        a: "Yes. Each display gets its own island, and you can turn them on or off one by one. Alerts appear on every display; expanding the island happens only where the pointer is.",
      },
      {
        q: "Is the demo on this page a screen recording?",
        a: "No. The screens are drawn with the same sizes and motion values as the app, to show how the two forms look.",
      },
      {
        q: "Which languages does the app support?",
        a: "The app supports Simplified Chinese, Traditional Chinese, English, Japanese, Korean, German, French, Spanish, Portuguese (Brazil), Russian and Italian. It follows the system language by default, and you can switch it in Settings › General.",
      },
    ],
  },
  footer: {
    note: "The island in these demos is drawn with the sizes and motion values from the Ridge app.",
    wallpaper: "The demo wallpaper is AI-generated.",
    rights: "© 2026 Ridge",
  },
};
