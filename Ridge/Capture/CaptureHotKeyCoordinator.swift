import Combine
import Foundation

/// 按小组件开关与设置和弦，同步注册取色 / OCR / 截屏 / 长截屏 / 录屏全局快捷键。
@MainActor
final class CaptureHotKeyCoordinator {
    static let shared = CaptureHotKeyCoordinator()

    static let colorPickHotKeyID = "builtin.colorPick"
    static let ocrSelectHotKeyID = "builtin.ocrSelect"
    static let screenshotWidgetID = ScreenCaptureSettings.screenshotWidgetID
    static let screenRecordWidgetID = ScreenCaptureSettings.screenRecordWidgetID
    static let screenshotHotKeyID = HotKeyOwnerID.screenshot.rawValue
    static let screenshotLongHotKeyID = HotKeyOwnerID.screenshotLong.rawValue
    static let screenRecordHotKeyID = HotKeyOwnerID.screenRecord.rawValue

    private var started = false
    private var observers: Set<AnyCancellable> = []
    private var lastColorEnabled = false
    private var lastOCREnabled = false
    private var lastScreenshotEnabled = false
    private var lastScreenRecordEnabled = false
    private var lastColorChord: HotKeyChord?
    private var lastOCRChord: HotKeyChord?
    private var lastScreenshotChord: HotKeyChord?
    private var lastLongScreenshotChord: HotKeyChord?
    private var lastScreenRecordChord: HotKeyChord?

    private init() {}

    func start() {
        guard !started else { return }
        started = true

        WidgetSettings.shared.$disabledIDs
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.sync(reason: "widgetEnabled")
            }
            .store(in: &observers)

        ColorPickSettings.shared.$hotKey
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.sync(reason: "colorPickChord")
            }
            .store(in: &observers)

        OCRSelectSettings.shared.$hotKey
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.sync(reason: "ocrSelectChord")
            }
            .store(in: &observers)

        ScreenCaptureSettings.shared.$screenshotHotKey
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.sync(reason: "screenshotChord")
            }
            .store(in: &observers)

        ScreenCaptureSettings.shared.$longScreenshotHotKey
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.sync(reason: "longScreenshotChord")
            }
            .store(in: &observers)

        ScreenCaptureSettings.shared.$screenRecordHotKey
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.sync(reason: "screenRecordChord")
            }
            .store(in: &observers)

        sync(reason: "start")
        AppLog.warn("HotKey", "采集快捷键协调器已启动")
    }

    func sync(reason: String) {
        let widgets = WidgetSettings.shared
        let hotKeys = GlobalHotKeyCenter.shared
        let capture = ScreenCaptureSettings.shared
        var changed = false

        let colorEnabled = widgets.isEnabled(Self.colorPickHotKeyID)
        let colorChord = ColorPickSettings.shared.hotKey
        if colorEnabled {
            if !lastColorEnabled || lastColorChord != colorChord {
                hotKeys.register(id: Self.colorPickHotKeyID, chord: colorChord) {
                    ShelfCaptureTools.shared.beginColorPick()
                }
                lastColorEnabled = true
                lastColorChord = colorChord
                changed = true
            }
        } else if lastColorEnabled {
            hotKeys.unregister(id: Self.colorPickHotKeyID)
            lastColorEnabled = false
            lastColorChord = nil
            changed = true
        }

        let ocrEnabled = widgets.isEnabled(Self.ocrSelectHotKeyID)
        let ocrChord = OCRSelectSettings.shared.hotKey
        if ocrEnabled {
            if !lastOCREnabled || lastOCRChord != ocrChord {
                hotKeys.register(id: Self.ocrSelectHotKeyID, chord: ocrChord) {
                    ShelfCaptureTools.shared.beginOCR()
                }
                lastOCREnabled = true
                lastOCRChord = ocrChord
                changed = true
            }
        } else if lastOCREnabled {
            hotKeys.unregister(id: Self.ocrSelectHotKeyID)
            lastOCREnabled = false
            lastOCRChord = nil
            changed = true
        }

        // 截屏 / 长截屏跟 builtin.screenshot 库开关。
        let screenshotEnabled = widgets.isEnabled(Self.screenshotWidgetID)
        let shortChord = capture.screenshotHotKey
        let longChord = capture.longScreenshotHotKey
        if screenshotEnabled {
            if !lastScreenshotEnabled || lastScreenshotChord != shortChord {
                hotKeys.register(id: Self.screenshotHotKeyID, chord: shortChord) {
                    ScreenCaptureSession.shared.beginScreenshot(initialMode: .short)
                }
                lastScreenshotChord = shortChord
                changed = true
            }
            if !lastScreenshotEnabled || lastLongScreenshotChord != longChord {
                hotKeys.register(id: Self.screenshotLongHotKeyID, chord: longChord) {
                    ScreenCaptureSession.shared.beginScreenshot(initialMode: .long)
                }
                lastLongScreenshotChord = longChord
                changed = true
            }
            lastScreenshotEnabled = true
        } else if lastScreenshotEnabled {
            hotKeys.unregister(id: Self.screenshotHotKeyID)
            hotKeys.unregister(id: Self.screenshotLongHotKeyID)
            lastScreenshotEnabled = false
            lastScreenshotChord = nil
            lastLongScreenshotChord = nil
            changed = true
        }

        let screenRecordEnabled = widgets.isEnabled(Self.screenRecordWidgetID)
        let recordChord = capture.screenRecordHotKey
        if screenRecordEnabled {
            if !lastScreenRecordEnabled || lastScreenRecordChord != recordChord {
                hotKeys.register(id: Self.screenRecordHotKeyID, chord: recordChord) {
                    ScreenCaptureSession.shared.beginRecording()
                }
                lastScreenRecordEnabled = true
                lastScreenRecordChord = recordChord
                changed = true
            }
        } else if lastScreenRecordEnabled {
            hotKeys.unregister(id: Self.screenRecordHotKeyID)
            lastScreenRecordEnabled = false
            lastScreenRecordChord = nil
            changed = true
        }

        if changed {
            AppLog.warn("HotKey", "采集快捷键已同步", [
                "reason": reason,
                "colorPick": colorEnabled,
                "ocrSelect": ocrEnabled,
                "screenshot": screenshotEnabled,
                "screenRecord": screenRecordEnabled,
                "colorChord": colorChord.displayString,
                "ocrChord": ocrChord.displayString,
                "shortChord": shortChord.displayString,
                "longChord": longChord.displayString,
                "recordChord": recordChord.displayString
            ])
        } else {
            AppLog.debug("HotKey", "采集快捷键无变化", ["reason": reason])
        }
    }
}
