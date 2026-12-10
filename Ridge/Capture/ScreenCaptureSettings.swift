import Combine
import Foundation

/// 截屏 / 长截屏 / 录屏全局快捷键（PRODUCT §5.5.1；设置 → 小组件库）。
@MainActor
final class ScreenCaptureSettings: ObservableObject {
    static let shared = ScreenCaptureSettings()

    static let screenshotWidgetID = "builtin.screenshot"
    static let screenRecordWidgetID = "builtin.screenRecord"

    private enum Key {
        static let shortChord = "capture.screenshot.hotKey.v1"
        static let longChord = "capture.screenshotLong.hotKey.v1"
        static let recordChord = "capture.screenRecord.hotKey.v1"
    }

    @Published var screenshotHotKey: HotKeyChord {
        didSet {
            guard isLoaded else { return }
            persist(screenshotHotKey, key: Key.shortChord)
        }
    }

    @Published var longScreenshotHotKey: HotKeyChord {
        didSet {
            guard isLoaded else { return }
            persist(longScreenshotHotKey, key: Key.longChord)
        }
    }

    @Published var screenRecordHotKey: HotKeyChord {
        didSet {
            guard isLoaded else { return }
            persist(screenRecordHotKey, key: Key.recordChord)
        }
    }

    private var isLoaded = false

    private init() {
        screenshotHotKey = Self.loadChord(key: Key.shortChord, fallback: .screenshotShortDefault)
        longScreenshotHotKey = Self.loadChord(key: Key.longChord, fallback: .screenshotLongDefault)
        screenRecordHotKey = Self.loadChord(key: Key.recordChord, fallback: .screenRecordDefault)
        isLoaded = true
    }

    func restoreScreenshotDefaults() {
        screenshotHotKey = .screenshotShortDefault
        longScreenshotHotKey = .screenshotLongDefault
        AppLog.warn("ScreenCapture", "截屏快捷键已恢复默认", [
            "short": screenshotHotKey.displayString,
            "long": longScreenshotHotKey.displayString
        ])
    }

    func restoreScreenRecordDefaults() {
        screenRecordHotKey = .screenRecordDefault
        AppLog.warn("ScreenCapture", "录屏快捷键已恢复默认", [
            "record": screenRecordHotKey.displayString
        ])
    }

    func restoreDefaults() {
        restoreScreenshotDefaults()
        restoreScreenRecordDefaults()
    }

    private static func loadChord(key: String, fallback: HotKeyChord) -> HotKeyChord {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(HotKeyChord.self, from: data)
        {
            return decoded
        }
        return fallback
    }

    private func persist(_ chord: HotKeyChord, key: String) {
        if let data = try? JSONEncoder().encode(chord) {
            UserDefaults.standard.set(data, forKey: key)
        }
        AppLog.info("ScreenCapture", "快捷键已保存", [
            "key": key,
            "chord": chord.displayString
        ])
    }
}
