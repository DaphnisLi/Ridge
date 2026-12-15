#if DEBUG
import Foundation

/// 岛测试台中枢：编排专注快进、会议播种、外设、控制台与组合剧本。
@MainActor
final class IslandTestHarness: ObservableObject {
    static let shared = IslandTestHarness()

    @Published private(set) var statusMessage: String = ""
    private init() {}

    // MARK: - Status

    func note(_ message: String) {
        statusMessage = message
        AppLog.info("TestLab", message)
    }

    /// 一键清掉测试台留下的运行时数据（tip / 假媒体 / 外设注入 / 测试会议 / 专注快进等）。
    func clearAllTestData() {
        AppLog.warn("TestLab", "一键清除测试数据开始")

        IslandNoticeCenter.shared.dismiss(id: nil)
        MeetingLeadSession.shared.publish(nil, reason: "testLabClearAll")

        setFakeMediaPlaying(false)
        LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "testLabClearAll")

        BatterySession.shared.debugClearInjectedDevices()
        DownloadCompleteSession.shared.clearPending(reason: "testLabClearAll")

        FocusTimerSession.shared.debugEnterPicking()
        FocusTimerSession.shared.dismissCompletion()

        do {
            let n = try IslandTestLabMeetingSeeder.cleanupAll()
            AppLog.info("TestLab", "已清理测试日历会议", ["count": n])
        } catch {
            AppLog.warn("TestLab", "清理测试会议失败", ["error": error.localizedDescription])
        }

        IslandController.shared?.collapse(reason: "testLabClearAll")

        note(L10n.TestLab.statusClearedAll)
        AppLog.warn("TestLab", "一键清除测试数据完成")
    }

    // MARK: - Media demo

    func setFakeMediaPlaying(_ on: Bool) {
        NowPlayingService.shared.setOnboardingDemoActive(on)
        if on {
            LiveIslandGate.shared.admit(LiveIslandGate.mediaID, reason: "testLabMedia")
        } else {
            LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "testLabMediaOff")
        }
        note(on ? L10n.TestLab.statusFakeMediaOn : L10n.TestLab.statusFakeMediaOff)
    }

    // MARK: - Focus

    func ensureFocusEnabled() {
        let id = FocusTimerWidget.manifest.id
        WidgetSettings.shared.setEnabled(id, enabled: true)
        FocusTimerSession.shared.setWidgetEnabled(true)
    }

    func focusEnterRunning(minutes: Int = 25) {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugEnterRunning(minutes: minutes)
        note(L10n.TestLab.statusFocusRunning(minutes))
    }

    func focusEnterOvertime() {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugEnterOvertime()
        note(L10n.TestLab.statusFocusOvertime)
    }

    func focusEnterCompleted() {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugEnterCompleted()
        note(L10n.TestLab.statusFocusCompleted)
    }

    func focusAdvance(byMinutes minutes: Int) {
        ensureFocusEnabled()
        let session = FocusTimerSession.shared
        // 倒计时工具：若不在倒计时态，先进入计时再快进。
        if session.phase != .running && session.phase != .overtime {
            session.debugEnterRunning(minutes: 25)
        }
        session.debugAdvance(byMinutes: minutes)
        note(L10n.TestLab.statusFocusAdvance(minutes))
    }

    func focusJumpToRemaining(seconds: Int) {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugJumpToRemaining(seconds: seconds)
        note(L10n.TestLab.statusFocusRemain(seconds))
    }

    func focusJumpToEnd() {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugJumpToEnd()
        note(L10n.TestLab.statusFocusEnded)
    }

    func focusJumpIntoOvertime() {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugJumpIntoOvertime()
        note(L10n.TestLab.statusFocusOvertime)
    }

    func focusEnterCountUp(elapsedSeconds: Int = 90) {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugEnterCountUp(elapsedSeconds: elapsedSeconds)
        IslandController.shared?.collapse(reason: "testLabFocusCountUp")
        note(L10n.TestLab.statusFocusCountUp)
    }

    /// 正计时加时：不在正计时态时先进入，再加分钟。
    func focusCountUpAdvance(byMinutes minutes: Int) {
        ensureFocusEnabled()
        let session = FocusTimerSession.shared
        if session.phase != .countUp {
            session.debugEnterCountUp(elapsedSeconds: session.snapshot.elapsedSeconds)
            IslandController.shared?.collapse(reason: "testLabFocusCountUp")
        }
        session.debugAdvance(byMinutes: minutes)
        note(L10n.TestLab.statusFocusCountUpAdvance(minutes))
    }

    func focusCountUpAdvance(byHours hours: Int) {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugAdvanceCountUp(byHours: hours)
        IslandController.shared?.collapse(reason: "testLabFocusCountUp")
        note(L10n.TestLab.statusFocusCountUpAdvanceHours(hours))
    }

    func focusCountUpTogglePause() {
        ensureFocusEnabled()
        let session = FocusTimerSession.shared
        if session.phase != .countUp {
            session.debugEnterCountUp(elapsedSeconds: 90)
            IslandController.shared?.collapse(reason: "testLabFocusCountUp")
        }
        session.toggleCountUpPause()
        note(
            session.snapshot.isPaused
                ? L10n.TestLab.statusFocusCountUpPaused
                : L10n.TestLab.statusFocusCountUpResumed
        )
    }

    func focusCountUpFinish() {
        ensureFocusEnabled()
        let session = FocusTimerSession.shared
        if session.phase != .countUp {
            session.debugEnterCountUp(elapsedSeconds: 90)
        }
        session.finishEarly()
        note(L10n.TestLab.statusFocusEnded)
    }

    // MARK: - Peripheral

    func injectPeripheralDevice(kind: BatteryDeviceKind, percent: Int?, isLow: Bool) {
        BatterySession.shared.debugInjectDevice(
            name: "Lab \(kind.rawValue)",
            kind: kind,
            percent: percent,
            isLow: isLow
        )
        ControlDeckSettings.shared.setModuleEnabled("battery", true)
        note(L10n.TestLab.statusPeripheralInjected(kind.rawValue, percent ?? -1))
    }

    func clearPeripheralInjects() {
        BatterySession.shared.debugClearInjectedDevices()
        note(L10n.TestLab.statusPeripheralCleared)
    }

    func presentPeripheralTip(style: PeripheralTipStyle) {
        let notice: BatteryPeripheralNotice
        let payload: IslandNoticePayload
        switch style {
        case .low:
            notice = BatteryPeripheralNotice(
                id: "battery.low.debug.\(UUID().uuidString.prefix(6))",
                deviceID: "lab.mouse",
                deviceName: L10n.Battery.tipSampleMouse,
                kind: .mouse,
                percent: 12,
                threshold: BatterySettings.shared.lowThresholdPercent,
                detail: L10n.Battery.lowNoticeDetail(12, BatterySettings.shared.lowThresholdPercent)
            )
            payload = .peripheralLowBattery(notice)
        case .full:
            notice = BatteryPeripheralNotice(
                id: "battery.full.debug.\(UUID().uuidString.prefix(6))",
                deviceID: "lab.keyboard",
                deviceName: L10n.Battery.tipSampleKeyboard,
                kind: .keyboard,
                percent: 100,
                threshold: 100,
                detail: L10n.Battery.fullNoticeDetail
            )
            payload = .peripheralFullCharge(notice)
        case .connect:
            notice = BatteryPeripheralNotice(
                id: "battery.connect.debug.\(UUID().uuidString.prefix(6))",
                deviceID: "lab.headphones",
                deviceName: L10n.PeripheralTip.tipSampleHeadphones,
                kind: .headphones,
                percent: 86,
                threshold: 0,
                detail: L10n.PeripheralTip.connectNoticeDetail
            )
            payload = .peripheralConnected(notice)
        }
        IslandNoticeCenter.shared.present(payload)
        note(L10n.TestLab.statusPeripheralTip(style.rawValue))
    }

    enum PeripheralTipStyle: String {
        case low, full, connect
    }

    func presentMacBatteryTip(kind: MacBatteryNotice.Kind) {
        MacBatterySession.shared.presentSample(kind: kind)
        note(L10n.TestLab.statusMacBatteryTip(kind.rawValue))
    }

    func presentNetworkLinkTip(kind: NetworkLinkTipKind) {
        var notice = NetworkLinkNoticeCard.previewNotice(kind: kind)
        notice = NetworkLinkNotice(
            id: "test.network.\(kind.rawValue).\(UUID().uuidString.prefix(6))",
            kind: notice.kind,
            title: notice.title,
            detail: notice.detail,
            ssid: notice.ssid,
            latencyMs: notice.latencyMs
        )
        let payload: IslandNoticePayload
        switch kind {
        case .wifiConnected: payload = .networkWifiConnected(notice)
        case .wiredConnected: payload = .networkWiredConnected(notice)
        case .vpnConnected: payload = .networkVPNConnected(notice)
        case .wifiDisconnected: payload = .networkWifiDisconnected(notice)
        case .vpnDisconnected: payload = .networkVPNDisconnected(notice)
        }
        IslandNoticeCenter.shared.present(payload)
        note(L10n.TestLab.statusNetworkLinkTip(kind.rawValue))
        AppLog.info("TestLab", "已投递网络 tip", ["kind": kind.rawValue])
    }

    func presentSystemFocusTip(kind: SystemFocusTipKind) {
        SystemFocusSession.shared.presentSample(kind: kind)
        note(L10n.TestLab.statusSystemFocusTip(kind.rawValue))
    }

    func presentDownloadCompleteSample() {
        WidgetSettings.shared.setEnabled(DownloadCompleteTipWidget.manifest.id, enabled: true)
        DownloadCompleteSession.shared.presentSample()
        note(L10n.TestLab.statusDownloadComplete)
    }

    func presentDownloadDownloadingSample() {
        WidgetSettings.shared.setEnabled(DownloadCompleteTipWidget.manifest.id, enabled: true)
        DownloadCompleteSession.shared.presentDownloadingSample()
        note(L10n.TestLab.statusDownloadDownloading)
    }

    func presentDownloadForceCompleteSample() {
        WidgetSettings.shared.setEnabled(DownloadCompleteTipWidget.manifest.id, enabled: true)
        DownloadCompleteSession.shared.presentForceCompleteFromDownloading()
        note(L10n.TestLab.statusDownloadComplete)
    }

    func clearDownloadCompleteSample() {
        DownloadCompleteSession.shared.clearPending(reason: "testLabClear")
        note(L10n.TestLab.statusDownloadCleared)
    }

    // MARK: - Control deck

    func openControlDeck(pane: ControlDeckSettings.Pane) {
        ControlDeckSettings.shared.setModuleEnabled(pane.rawValue, true)
        ControlDeckSettings.shared.activePane = pane
        WidgetRuntime.shared.focusControlDeck(pane: pane)
        IslandController.shared?.expand(reason: "testLabDeck")
        note(L10n.TestLab.statusDeckOpened(pane.title))
    }

    // MARK: - Combos / 半岛五员（会议 > 下载 > 计时 > 音乐 > 已复制）

    func comboMediaPlusFocus() {
        setFakeMediaPlaying(true)
        focusEnterRunning(minutes: 25)
        focusJumpToRemaining(seconds: 90)
        IslandController.shared?.collapse(reason: "testLabPeninsulaMediaFocus")
        note(L10n.TestLab.statusComboMediaFocus)
    }

    func comboMediaFocusPlusC() {
        comboMediaPlusFocus()
        note(L10n.TestLab.statusComboMediaFocusC)
    }

    /// 左会议 · 右音乐半岛。
    func presentPeninsulaMeetingWithMedia(urgency: MeetingLeadUrgency = .warning) {
        presentMediaStandby()
        presentMeetingTip(urgency: urgency)
        IslandController.shared?.collapse(reason: "testLabPeninsulaMeetingMedia")
        note(L10n.TestLab.statusPeninsulaMeetingMedia)
    }

    /// 左下载 · 右计时半岛。
    func presentPeninsulaDownloadWithFocus() {
        focusEnterRunning(minutes: 25)
        focusJumpToRemaining(seconds: 90)
        presentDownloadDownloadingSample()
        IslandController.shared?.collapse(reason: "testLabPeninsulaDownloadFocus")
        note(L10n.TestLab.statusPeninsulaDownloadFocus)
    }

    /// 左音乐 · 右已复制圆岛半岛。
    func presentPeninsulaMediaWithCopied() {
        presentMediaStandby()
        presentCopiedTip()
        note(L10n.TestLab.statusPeninsulaMediaCopied)
    }

    // MARK: - 全状态上岛（真岛投递）

    func focusEnterPicking() {
        ensureFocusEnabled()
        FocusTimerSession.shared.debugEnterPicking()
        note(L10n.TestLab.statusFocusPicking)
    }

    func presentMeetingTip(urgency: MeetingLeadUrgency) {
        WidgetSettings.shared.setEnabled(MeetingCountdownWidget.manifest.id, enabled: true)
        MeetingLeadSession.shared.debugPresentSample(urgency: urgency)
        note(L10n.TestLab.statusMeetingTip(urgency.stageTitle))
    }

    func focusApplyPreviewTab(_ tab: FocusTimerPreviewTab) {
        switch tab {
        case .standby:
            focusEnterRunning(minutes: 25)
            IslandController.shared?.collapse(reason: "testLabFocusStandby")
            note(L10n.TestLab.statusFocusStandby)
        case .picking:
            focusEnterPicking()
            IslandController.shared?.expand(reason: "testLabFocusPicking")
        case .overtime:
            focusEnterOvertime()
            IslandController.shared?.collapse(reason: "testLabFocusOvertime")
            note(L10n.TestLab.statusFocusOvertime)
        case .countUp:
            focusEnterCountUp(elapsedSeconds: 1 * 3600 + 27 * 60 + 32)
        case .completed:
            focusEnterCompleted()
            IslandController.shared?.expand(reason: "testLabFocusCompleted")
        }
    }

    func presentMediaStandby() {
        WidgetSettings.shared.setEnabled(MediaNowPlayingWidget.manifest.id, enabled: true)
        setFakeMediaPlaying(true)
        IslandController.shared?.collapse(reason: "testLabMediaStandby")
        note(L10n.TestLab.statusMediaStandby)
    }

    func presentMediaExpanded() {
        WidgetSettings.shared.setEnabled(MediaNowPlayingWidget.manifest.id, enabled: true)
        setFakeMediaPlaying(true)
        WidgetRuntime.shared.focusForSettings(MediaNowPlayingWidget.manifest.id)
        IslandController.shared?.expand(reason: "testLabMediaExpanded")
        note(L10n.TestLab.statusMediaExpanded)
    }

    func presentAITip(stage: AIUsageStage) {
        WidgetSettings.shared.setEnabled(AIUsageWidget.manifest.id, enabled: true)
        let settings = AIUsageSettings.shared
        let remaining: Int
        let resetOffset: TimeInterval
        switch stage {
        case .abundant:
            remaining = settings.abundantThreshold
            resetOffset = 14 * 86_400
        case .warning:
            remaining = settings.warningThreshold
            resetOffset = 9 * 3600
        case .critical:
            remaining = settings.criticalThreshold
            resetOffset = 47 * 60
        case .unknown:
            remaining = 0
            resetOffset = 3600
        }
        let id = "aiUsage.lab.\(stage.rawValue).\(UUID().uuidString.prefix(6))"
        IslandNoticeCenter.shared.present(
            .aiUsageAlert(
                id: id,
                providerName: L10n.AIUsage.providerCursor,
                remainingPercent: remaining,
                stage: stage,
                resetsAt: Date().addingTimeInterval(resetOffset)
            )
        )
        note(L10n.TestLab.statusAITip(stage.label))
    }

    func presentMoveReminderTip() {
        WidgetSettings.shared.setEnabled("builtin.moveReminder", enabled: true)
        let settings = MoveReminderSettings.shared
        let notice = MoveReminderSession.Notice(
            id: "moveReminder.lab.\(UUID().uuidString.prefix(6))",
            activeMinutes: settings.activeTriggerMinutes,
            restMinutes: settings.suggestedRestMinutes
        )
        IslandNoticeCenter.shared.present(.moveReminder(notice))
        note(L10n.TestLab.statusMoveTip)
    }

    func presentRAMTip() {
        let notice = ResourceRAMPressureNotice(
            id: "resource.ram.lab.\(UUID().uuidString.prefix(6))",
            ramUsedBytes: 28_000_000_000,
            ramPercent: 96,
            topAppName: "Xcode",
            topAppBundleID: "com.apple.dt.Xcode",
            topAppMemoryBytes: 4_200_000_000
        )
        IslandNoticeCenter.shared.present(.ramPressure(notice))
        note(L10n.TestLab.statusRAMTip)
    }

    func presentCopiedTip() {
        WidgetSettings.shared.setEnabled(ClipboardCopiedNoticeGate.widgetID, enabled: true)
        let tipID = "copy.text.lab.\(UUID().uuidString)"
        IslandNoticeCenter.shared.present(
            .clipboardCaptureHint(
                id: tipID,
                text: L10n.Shelf.copied,
                symbol: "text.alignleft"
            )
        )
        note(L10n.TestLab.statusCopiedTip)
    }

    func presentColorPickTip() {
        WidgetSettings.shared.setEnabled("builtin.colorPick", enabled: true)
        IslandNoticeCenter.shared.present(.colorPickTip)
        note(L10n.TestLab.statusColorPickTip)
    }

    func presentOCRTip() {
        WidgetSettings.shared.setEnabled("builtin.ocrSelect", enabled: true)
        IslandNoticeCenter.shared.present(.ocrSelectTip)
        note(L10n.TestLab.statusOCRTip)
    }

    func dismissManualTips() {
        IslandNoticeCenter.shared.dismiss(id: IslandNoticePayload.colorPickTipID)
        IslandNoticeCenter.shared.dismiss(id: IslandNoticePayload.ocrSelectTipID)
        note(L10n.TestLab.statusManualTipsDismissed)
    }

    func openPanelWidget(id: WidgetID, title: String) {
        WidgetSettings.shared.setEnabled(id, enabled: true)
        WidgetRuntime.shared.focusForSettings(id)
        IslandController.shared?.expand(reason: "testLabPanel:\(id)")
        note(L10n.TestLab.statusPanelOpened(title))
    }

    // MARK: - 按名触发（调试脚本逐态上岛）

    /// 动作名 → 测试台动作；未知动作返回 false。
    @discardableResult
    func run(named action: String) -> Bool {
        let parts = action.split(separator: ":", maxSplits: 1).map(String.init)
        let head = parts.first ?? ""
        let arg = parts.count > 1 ? parts[1] : ""

        func stage<T: RawRepresentable>(_ raw: String, _ type: T.Type) -> T? where T.RawValue == String {
            T(rawValue: raw)
        }

        switch head {
        case "clearAll":
            clearAllTestData()
        case "dismissManual":
            dismissManualTips()
        case "meeting":
            guard let urgency = stage(arg, MeetingLeadUrgency.self) else { return false }
            presentMeetingTip(urgency: urgency)
        case "ai":
            guard let value = stage(arg, AIUsageStage.self) else { return false }
            presentAITip(stage: value)
        case "move":
            presentMoveReminderTip()
        case "ram":
            presentRAMTip()
        case "peripheral":
            guard let style = stage(arg, PeripheralTipStyle.self) else { return false }
            presentPeripheralTip(style: style)
        case "macBattery":
            guard let kind = stage(arg, MacBatteryNotice.Kind.self) else { return false }
            presentMacBatteryTip(kind: kind)
        case "network":
            guard let kind = stage(arg, NetworkLinkTipKind.self) else { return false }
            presentNetworkLinkTip(kind: kind)
        case "systemFocus":
            guard let kind = stage(arg, SystemFocusTipKind.self) else { return false }
            presentSystemFocusTip(kind: kind)
        case "download":
            switch arg {
            case "downloading": presentDownloadDownloadingSample()
            case "complete": presentDownloadCompleteSample()
            case "forceComplete": presentDownloadForceCompleteSample()
            case "clear": clearDownloadCompleteSample()
            default: return false
            }
        case "copied":
            presentCopiedTip()
        case "colorPick":
            presentColorPickTip()
        case "ocr":
            presentOCRTip()
        case "screenCaptureTip":
            presentCaptureGuideTip(.screenCaptureTip)
        case "screenRecordTip":
            presentCaptureGuideTip(.screenRecordTip)
        case "media":
            switch arg {
            case "standby": presentMediaStandby()
            case "expanded": presentMediaExpanded()
            case "off": setFakeMediaPlaying(false)
            default: return false
            }
        case "focus":
            switch arg {
            case "picking": focusApplyPreviewTab(.picking)
            case "standby": focusApplyPreviewTab(.standby)
            case "overtime": focusApplyPreviewTab(.overtime)
            case "completed": focusApplyPreviewTab(.completed)
            case "countUpMMSS": focusEnterCountUp(elapsedSeconds: 90)
            case "countUpHHMMSS": focusEnterCountUp(elapsedSeconds: 1 * 3600 + 27 * 60 + 32)
            case "countUpZero": focusEnterCountUp(elapsedSeconds: 0)
            default: return false
            }
        case "peninsula":
            switch arg {
            case "meetingMedia": presentPeninsulaMeetingWithMedia()
            case "mediaFocus": comboMediaPlusFocus()
            case "downloadFocus": presentPeninsulaDownloadWithFocus()
            case "mediaCopied": presentPeninsulaMediaWithCopied()
            default: return false
            }
        case "deck":
            guard let pane = stage(arg, ControlDeckSettings.Pane.self) else { return false }
            openControlDeck(pane: pane)
        case "console":
            switch arg {
            case "open": ControlCenterPanelController.shared.present(from: nil)
            case "dismiss": ControlCenterPanelController.shared.dismiss(reason: "testLab")
            default: return false
            }
        case "capture":
            switch arg {
            case "screenshot": ScreenCaptureSession.shared.beginScreenshot()
            case "screenshotLong": ScreenCaptureSession.shared.beginScreenshot(initialMode: .long)
            case "screenRecord": ScreenCaptureSession.shared.beginRecording()
            case "ocr": ShelfCaptureTools.shared.beginOCR()
            case "colorPick": ShelfCaptureTools.shared.beginColorPick()
            default: return false
            }
        case "worldClock":
            openPanelWidget(id: WorldClockWidget.manifest.id, title: L10n.TestLab.galleryWorldClock)
        case "stocks":
            openPanelWidget(id: StockWidget.manifest.id, title: L10n.TestLab.galleryStocks)
        default:
            AppLog.warn("TestLab", "未知调试动作", ["action": action])
            return false
        }
        AppLog.warn("TestLab", "调试动作已执行", ["action": action])
        return true
    }

    /// 截屏 / 录屏引导 tip（测试台无按钮；真流程由 `ScreenCaptureSession` 投递）。
    private func presentCaptureGuideTip(_ payload: IslandNoticePayload) {
        IslandNoticeCenter.shared.present(payload)
        note(L10n.TestLab.statusCaptureGuideTip(payload.sourceTag))
    }
}
#endif
