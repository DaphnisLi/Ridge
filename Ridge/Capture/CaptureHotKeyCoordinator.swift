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
    /// 设置页正在录制快捷键：暂停全部 Ridge 全局热键，避免 Carbon 抢走 keyDown。
    private(set) var pausedForSettingsRecording = false

    private init() {}

    /// 开始录制前调用：卸掉全部已注册全局热键（含下载完成打开）。
    func pauseForSettingsRecording() {
        guard !pausedForSettingsRecording else { return }
        pausedForSettingsRecording = true
        clearRegistrationCache()
        GlobalHotKeyCenter.shared.unregisterAll()
        TransferCompleteOpenHotKey.refresh()
        AppLog.warn("HotKey", "设置录制中：已暂停全部全局热键")
    }

    /// 结束录制后调用：按当前设置重新注册。
    func resumeAfterSettingsRecording() {
        guard pausedForSettingsRecording else { return }
        pausedForSettingsRecording = false
        sync(reason: "resumeAfterSettingsRecording")
        TransferCompleteOpenHotKey.refresh()
        AppLog.warn("HotKey", "设置录制结束：已恢复全局热键")
    }

    private func clearRegistrationCache() {
        lastColorEnabled = false
        lastOCREnabled = false
        lastScreenshotEnabled = false
        lastScreenRecordEnabled = false
        lastColorChord = nil
        lastOCRChord = nil
        lastScreenshotChord = nil
        lastLongScreenshotChord = nil
        lastScreenRecordChord = nil
    }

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
        if pausedForSettingsRecording {
            AppLog.debug("HotKey", "设置录制中，跳过同步注册", ["reason": reason])
            return
        }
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
