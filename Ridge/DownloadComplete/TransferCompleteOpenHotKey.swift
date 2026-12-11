import Foundation

/// 下载完成态全局快捷键（`DownloadCompleteSettings.hotKey`）。
@MainActor
enum TransferCompleteOpenHotKey {
    private static let hotKeyID = "builtin.downloadComplete.openTransient"
    private static var registeredChord: HotKeyChord?

    static func refresh() {
        // 设置页录制中：禁止再挂全局热键，否则会抢 keyDown。
        if CaptureHotKeyCoordinator.shared.pausedForSettingsRecording {
            uninstall()
            return
        }
        let settings = DownloadCompleteSettings.shared
        let downloadReady = DownloadCompleteSession.shared.pending?.phase == .completed
            && DownloadCompleteSession.shared.showsCompactStandby

        // 快捷键页已无单独开关：完成态驻留期间始终可注册（PRODUCT §5 / §7）。
        _ = settings.keyboardShortcutEnabled
        guard downloadReady else {
            uninstall()
            return
        }

        let chord = settings.hotKey
        if registeredChord == chord { return }
        uninstall()
        GlobalHotKeyCenter.shared.register(id: hotKeyID, chord: chord) {
            Task { @MainActor in
                guard DownloadCompleteSession.shared.pending?.phase == .completed else { return }
                AppLog.warn("Download", "全局快捷键打开下载完成项", [
                    "chord": DownloadCompleteSettings.shared.hotKey.displayString
                ])
                _ = DownloadCompleteSession.shared.handleClick()
            }
        }
        registeredChord = chord
        AppLog.warn("Download", "已注册完成态全局快捷键", [
            "chord": chord.displayString
        ])
    }

    private static func uninstall() {
        guard registeredChord != nil else { return }
        GlobalHotKeyCenter.shared.unregister(id: hotKeyID)
        registeredChord = nil
        AppLog.debug("Download", "已注销完成态全局快捷键")
    }
}
