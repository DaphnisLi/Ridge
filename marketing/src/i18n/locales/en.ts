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
  nav: { demo: "Demo", features: "Features", pricing: "Pricing", faq: "FAQ" },
  hero: {
    eyebrow: "Dynamic Island for macOS",
    lead: "On notched displays it hugs the notch. Everywhere else it becomes a capsule at the top edge. Alerts, music, focus and screen capture, all in one place.",
    ctaPrimary: "See it in action",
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
    tip: {
      title: "Alerts",
      notch: "A low-battery alert appears on both sides of the notch and clears after about two seconds.",
      capsule: "A single alert becomes one centered capsule and clears after about two seconds.",
    },
    copied: {
      title: "Copied",
      notch: "After a copy, a small round island appears to the right of the notch for about 1.4 seconds.",
      capsule: "After a copy, a small round island appears at the top of the screen.",
    },
    dual: {
      title: "Two at once",
      notch: "Music and a copied item at the same time: music on the left wing, the round island on the right.",
      capsule: "Two capsules side by side, with a 2 pt gap between them.",
    },
    mediaStandby: {
      title: "Now playing",
      notch: "While music plays, the artwork and the equalizer sit on either side of the notch.",
      capsule: "While music plays, a narrow capsule holds the artwork and the equalizer.",
    },
    mediaExpanded: {
      title: "Music, expanded",
      notch: "Move the pointer onto the island to reveal the track, the progress bar and playback controls.",
      capsule: "Expanded, it keeps even margins on all sides and fully rounded corners.",
    },
    focusMedia: {
      title: "Focus + music",
      notch: "A timer and music at the same time: the timer takes the left wing, music the right.",
      capsule: "The timer and music sit side by side as two capsules.",
    },
    focus: {
      title: "Focus timer",
      notch: "The countdown rests on the notch, with buttons to extend or stop it.",
      capsule: "The countdown becomes one capsule, with buttons to extend or stop it.",
    },
    downloadProgress: {
      title: "Downloading",
      notch: "While a download runs, the status sits on the left and the progress on the right.",
      capsule: "While a download runs, status, progress and percentage run in one line.",
    },
    downloadDone: {
      title: "Download complete",
      notch: "When it finishes, an Open button appears for a couple of seconds.",
      capsule: "When it finishes, an Open button appears for a couple of seconds.",
    },
    meeting: {
      title: "Meeting reminder",
      notch: "A countdown appears before the meeting starts. Move the pointer onto the island and the right wing turns into a Join button.",
      capsule: "A countdown appears before the meeting starts. Move the pointer onto the island to get a Join button.",
    },
    screenCapture: {
      title: "Screenshot",
      notch: "Screenshot and scrolling capture sit side by side. Press Tab to switch between them.",
      capsule: "Screenshot and scrolling capture sit side by side. Press Tab to switch between them.",
    },
    screenRecord: {
      title: "Screen recording",
      notch: "While recording, a red dot and the elapsed time are shown. Press Stop to finish.",
      capsule: "While recording, a red dot and the elapsed time are shown. Press Stop to finish.",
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
  },
  desktop: {
    finder: "Finder",
    menus: ["File", "Edit", "View", "Go", "Window", "Help"],
    sidebar: ["Desktop", "Documents", "Downloads"],
    icons: ["Projects", "Notes.txt"],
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
    note: "Requires macOS 15.2 or later.",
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
