import AppKit
import Foundation

/// 控制中心磁贴动作（关面板 → 启动能力 / 开底栏弹层）。
@MainActor
enum ControlCenterActions {
    enum BottomSheet: String, Identifiable, CaseIterable {
        case shelf
        case stocks
        case volume

        var id: String { rawValue }
    }

    static func beginColorPick() {
        AppLog.info("ControlCenter", "启动取色")
        ControlCenterPanelController.shared.dismiss(reason: "colorPick")
        ShelfCaptureTools.shared.beginColorPick()
    }

    static func beginOCR() {
        AppLog.info("ControlCenter", "启动框选 OCR")
        ControlCenterPanelController.shared.dismiss(reason: "ocr")
        ShelfCaptureTools.shared.beginOCR()
    }

    static func beginScreenshot() {
        guard WidgetSettings.shared.isEnabled(ScreenCaptureSettings.screenshotWidgetID) else {
            AppLog.warn("ControlCenter", "截屏忽略：库开关关闭")
            return
        }
        AppLog.info("ControlCenter", "启动截屏")
        ControlCenterPanelController.shared.dismiss(reason: "screenshot")
        ScreenCaptureSession.shared.beginScreenshot()
    }

    static func beginScreenRecord() {
        guard WidgetSettings.shared.isEnabled(ScreenCaptureSettings.screenRecordWidgetID) else {
            AppLog.warn("ControlCenter", "录屏忽略：库开关关闭")
            return
        }
        AppLog.info("ControlCenter", "启动录屏")
        ControlCenterPanelController.shared.dismiss(reason: "screenRecord")
        ScreenCaptureSession.shared.beginRecording()
    }

    static func startCountUp() {
        AppLog.info("ControlCenter", "开始正计时")
        ControlCenterPanelController.shared.dismiss(reason: "countUp")
        FocusTimerSession.shared.startCountUpTimer()
    }

    static func startCountdown(minutes: Int, title: String?) {
        AppLog.info("ControlCenter", "开始倒计时", ["minutes": minutes])
        ControlCenterPanelController.shared.dismiss(reason: "countdown")
        FocusTimerSession.shared.startTimer(
            minutes: minutes,
            title: title,
            kind: .preset
        )
    }

    /// 自定义分钟倒计时（单位：分钟，1–180）。
    static func startCustomCountdown(minutes: Int) {
        let clamped = min(max(minutes, 1), 180)
        AppLog.info("ControlCenter", "开始自定义倒计时", ["minutes": clamped])
        ControlCenterPanelController.shared.dismiss(reason: "countdownCustom")
        FocusTimerSession.shared.setCustomMinutes(clamped)
        FocusTimerSession.shared.startCustomTimer()
    }

    /// 关控制中心 → 打开倒计时二级同款弹窗。
    static func presentCountdownPicker() {
        AppLog.info("ControlCenter", "打开倒计时二级面板")
        ControlCenterPanelController.shared.presentCountdownPicker()
    }

    static func presentBottomSheet(_ sheet: BottomSheet) {
        // 兼容旧调用：剪贴板 / 股票 / 音量已改二级面板。
        switch sheet {
        case .shelf: presentShelfPanel()
        case .stocks: presentStocksPanel()
        case .volume: presentVolumePanel()
        }
    }

    /// 剪贴板历史 → 倒计时同款二级面板。
    static func presentShelfPanel() {
        AppLog.warn("ControlCenter", "打开剪贴板二级面板")
        ControlCenterPanelController.shared.presentSecondaryPanel(
            reason: "shelf",
            fallbackHeight: ControlCenterChrome.estimatedSecondaryDeckPanelHeight
        ) {
            ControlCenterShelfPanelView()
        }
    }

    /// 股票行情 → 倒计时同款二级面板。
    static func presentStocksPanel() {
        AppLog.warn("ControlCenter", "打开股票二级面板")
        ControlCenterPanelController.shared.presentSecondaryPanel(
            reason: "stocks",
            fallbackHeight: ControlCenterChrome.estimatedSecondaryDeckPanelHeight
        ) {
            ControlCenterStocksPanelView()
        }
    }

    /// 输出音量 → 倒计时同款二级面板。
    static func presentVolumePanel() {
        AppLog.warn("ControlCenter", "打开音量二级面板")
        ControlCenterPanelController.shared.presentSecondaryPanel(
            reason: "volume",
            fallbackHeight: ControlCenterChrome.estimatedSecondaryDeckPanelHeight
        ) {
            ControlCenterVolumePanelView()
        }
    }

    /// 底栏「设置」：关面板后打开设置大窗（同右键菜单）。
    static func openSettings() {
        AppLog.info("ControlCenter", "底栏打开设置")
        MenuBarController.shared?.presentSettingsFromControlCenter()
    }

    /// 底栏「退出」：结束应用。
    static func quitApp() {
        AppLog.info("ControlCenter", "底栏退出应用")
        ControlCenterPanelController.shared.dismiss(reason: "quit")
        NSApp.terminate(nil)
    }

    /// 世界时钟摘要 → 关控制中心并打开设置配置页（无屏底弹层）。
    static func openWorldClockSettings() {
        AppLog.info("ControlCenter", "世界时钟摘要打开设置")
        ControlCenterPanelController.shared.dismiss(reason: "worldClockSettings")
        ControlCenterPanelController.shared.dismissBottomSheet(reason: "worldClockSettings")
        SettingsNavigator.shared.openWidgetPreview("builtin.worldClock")
    }

    /// 本机电池钮 → 系统电池设置。
    static func openMacBatterySettings() {
        AppLog.info("ControlCenter", "打开本机电池设置")
        ControlCenterPanelController.shared.dismiss(reason: "macBatterySettings")
        BatterySession.shared.openMacBatteryPreferences(reason: "controlCenterMac")
    }

    /// 外设钮：按设置打开蓝牙或仅刷新。
    static func handlePeripheralDeviceTap(deviceID: String) {
        let action = BatterySettings.shared.peripheralClickAction
        AppLog.info("ControlCenter", "外设钮点按", [
            "device": String(deviceID.prefix(24)),
            "action": action.rawValue
        ])
        switch action {
        case .openBluetoothSettings:
            ControlCenterPanelController.shared.dismiss(reason: "peripheralBluetooth")
            BatterySession.shared.openBluetoothPreferences(
                reason: "controlCenter:\(deviceID.prefix(12))"
            )
        case .refreshBatteryOnly:
            BatterySession.shared.refresh(
                reason: "controlCenterRefresh:\(deviceID.prefix(12))"
            )
        }
    }
}
