import AppKit
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let island = IslandController()
    private let menuBar = MenuBarController()
    private var purchaseObserver: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        AppLog.warn("Overlay", "Ridge 启动", [
            "version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        ])
        let purchase = PurchaseStore.shared
        purchase.startObserving()
        guard purchase.isFeatureUnlocked else {
            // 试用已到期：岛与全部内容会话不启动；菜单栏只留购买窗与退出入口。
            menuBar.start(island: island)
            SettingsNavigator.shared.open(.purchase)
            return
        }
        observePurchaseExpiry()
        // 冷启动先开静默：外设/网络/本机电首轮扫描会连发 tip，约 12s 内不投递（取色/复制仍放行）。
        IslandNoticeCenter.shared.beginLaunchQuietPeriod()
        // 清掉额度 / 久坐调试常驻，避免挡住正常瞬时通知。
        UserDefaults.standard.removeObject(forKey: "aiUsage.debugStickyWarning")
        UserDefaults.standard.removeObject(forKey: "aiUsage.debugForceWarning")
        UserDefaults.standard.removeObject(forKey: "aiUsage.debugStage")
        UserDefaults.standard.removeObject(forKey: "moveReminder.debugSticky")
        for stage in ["abundant", "warning", "critical"] {
            IslandNoticeCenter.shared.dismiss(id: "aiUsage.debug.\(stage)")
        }
        IslandNoticeCenter.shared.dismiss(id: "moveReminder.debug.sticky")
        IslandNoticeCenter.shared.dismiss(id: "resource.ram.debug.sticky")

        island.start()
        menuBar.start(island: island)
        // 恢复上次退出时仍在进行的专注会话（按墙钟推进；已到点则静默结算入库）。
        FocusTimerSession.shared.restorePersistedSessionIfNeeded()
        // Now Playing 无 TCC；日历 / 混音等有权限需求的会话按小组件开关再 start。
        NowPlayingService.shared.start()
        if WidgetSettings.shared.isEnabled("builtin.meeting") {
            MeetingCalendarService.shared.start()
        }
        if ControlDeckSettings.shared.isModuleEnabled("volume") {
            SoundSession.shared.start()
        }
        // 资源监控：系统采样 + 焦点；击键须进「专注与击键」页或授权后才装 tap。
        ResourceMonitorSession.shared.start()
        if WidgetSettings.shared.isEnabled("builtin.aiUsage") {
            AIUsageSession.shared.start()
        }
        if WidgetSettings.shared.isEnabled("builtin.moveReminder") {
            MoveReminderSession.shared.start()
        }
        if WidgetSettings.shared.isEnabled(MacBatteryTipWidget.manifest.id) {
            MacBatterySession.shared.start()
        }
        if WidgetSettings.shared.isEnabled(NetworkLinkTipWidget.manifest.id) {
            NetworkLinkSession.shared.start()
        }
        if WidgetSettings.shared.isEnabled(SystemFocusTipWidget.manifest.id) {
            SystemFocusSession.shared.start()
        }
        if WidgetSettings.shared.isEnabled(DownloadCompleteTipWidget.manifest.id) {
            DownloadCompleteSession.shared.start()
        }
        LoginItemService.shared.refresh()
        UpdateService.shared.start()
        // 待引导时尽早提成 regular，否则延迟出窗时仍是 accessory，易被其它 App 盖住。
        OnboardingController.shared.prepareActivationPolicyIfNeeded()
        // 首次启动引导：下一拍再出，避免与岛初始化抢主线程。
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            OnboardingController.shared.presentIfNeeded()
        }
        #if DEBUG
        // 开发 relaunch：`OPEN_SETTINGS` / `OPEN_WIDGET` → UserDefaults → 启动后打开对应设置页。
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            Self.consumeDebugOpenSettingsRequest()
            Self.consumeDebugControlCenterRequest()
        }
        // 调试动作轮询：脚本写 `ridge.debug.testLabAction` → 按名触发测试台，免逐个点按钮。
        Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { _ in
            MainActor.assumeIsolated { Self.consumeDebugTestLabAction() }
        }
        #endif
    }

    #if DEBUG
    /// 读并清除 `ridge.debug.openSettingsSection` / `ridge.debug.openWidgetPreviewID`。
    private static func consumeDebugOpenSettingsRequest() {
        let defaults = UserDefaults.standard
        let widgetKey = "ridge.debug.openWidgetPreviewID"
        let sectionKey = "ridge.debug.openSettingsSection"
        if let widgetID = defaults.string(forKey: widgetKey), !widgetID.isEmpty {
            defaults.removeObject(forKey: widgetKey)
            defaults.removeObject(forKey: sectionKey)
            AppLog.warn("Settings", "调试启动：打开小组件预览（不抢前台）", ["id": widgetID])
            SettingsNavigator.shared.openWidgetPreview(widgetID, activateApp: false)
            return
        }
        guard let raw = defaults.string(forKey: sectionKey), !raw.isEmpty else { return }
        defaults.removeObject(forKey: sectionKey)
        guard let section = SettingsSection(rawValue: raw) else {
            AppLog.warn("Settings", "调试启动：未知设置分区", ["raw": raw])
            return
        }
        AppLog.warn("Settings", "调试启动：打开设置分区（不抢前台）", ["section": raw])
        SettingsNavigator.shared.open(section, activateApp: false)
    }

    /// `ridge.debug.openControlCenter` / `ridge.debug.openBottomSheet`。
    private static func consumeDebugControlCenterRequest() {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "ridge.debug.controlCenterEditing") {
            ControlCenterLayoutStore.shared.setEditing(true)
        }
        if defaults.bool(forKey: "ridge.debug.openControlCenter") {
            defaults.set(false, forKey: "ridge.debug.openControlCenter")
            AppLog.warn("Settings", "调试启动：打开控制中心")
            ControlCenterPanelController.shared.present(from: nil)
        }
        if let raw = defaults.string(forKey: "ridge.debug.openBottomSheet"),
           let sheet = ControlCenterActions.BottomSheet(rawValue: raw) {
            defaults.removeObject(forKey: "ridge.debug.openBottomSheet")
            AppLog.warn("Settings", "调试启动：打开底栏", ["sheet": raw])
            ControlCenterPanelController.shared.presentBottomSheet(sheet)
        }
    }

    /// 读并清除 `ridge.debug.testLabAction`：按名触发测试台动作（脚本逐态上岛量测用）。
    private static func consumeDebugTestLabAction() {
        let defaults = UserDefaults.standard
        guard let action = defaults.string(forKey: IslandDebugOverrides.testLabActionKey),
              !action.isEmpty
        else { return }
        defaults.removeObject(forKey: IslandDebugOverrides.testLabActionKey)
        IslandTestHarness.shared.run(named: action)
    }
    #endif

    func applicationDidBecomeActive(_ notification: Notification) {
        // 从系统设置授权返回 / Dock 点回时再钉引导窗，避免仍被设置或其它 App 盖住。
        OnboardingController.shared.reassertFrontIfNeeded(reason: "appDidBecomeActive")
    }

    func applicationWillResignActive(_ notification: Notification) {
        // 系统设置 / 授权框抢前台时，引导窗主动让路，勿用浮动层压住它们。
        OnboardingController.shared.yieldFrontForSystemUI(reason: "appWillResignActive")
    }

    func applicationWillTerminate(_ notification: Notification) {
        if WidgetSettings.shared.isEnabled("builtin.moveReminder") {
            MoveReminderSession.shared.stop()
        }
        // 退出前把运行中专注会话、当前焦点段与待写击键一并落盘（重启不丢）。
        FocusTimerSession.shared.persistNow()
        ResourceMonitorSession.shared.stop()
        ResourceActivityStore.shared.flushAndPersistNow()
        SoundSession.shared.stop()
        NowPlayingService.shared.stop()
        MeetingCalendarService.shared.stop()
        island.stop()
        AppLog.info("Overlay", "Ridge 即将退出")
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// 运行中试用到期：立即停掉全部功能并弹出购买窗。
    private func observePurchaseExpiry() {
        purchaseObserver = PurchaseStore.shared.$status
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] status in
                guard case .expired = status else { return }
                self?.lockFeaturesForExpiredTrial()
            }
    }

    /// 试用到期：岛、全局热键与全部内容会话一律停掉，Ridge 不再可用；随后弹出购买窗。
    private func lockFeaturesForExpiredTrial() {
        AppLog.warn("Purchase", "试用已到期，停止全部功能")
        ControlCenterPanelController.shared.dismiss(reason: "trialExpired")
        ControlCenterPanelController.shared.dismissBottomSheet(reason: "trialExpired")
        GlobalHotKeyCenter.shared.unregisterAll()
        if WidgetSettings.shared.isEnabled("builtin.moveReminder") {
            MoveReminderSession.shared.stop()
        }
        MacBatterySession.shared.stop()
        NetworkLinkSession.shared.stop()
        SystemFocusSession.shared.stop()
        DownloadCompleteSession.shared.stop()
        FocusTimerSession.shared.persistNow()
        ResourceMonitorSession.shared.stop()
        ResourceActivityStore.shared.flushAndPersistNow()
        SoundSession.shared.stop()
        NowPlayingService.shared.stop()
        MeetingCalendarService.shared.stop()
        island.stop()
        SettingsNavigator.shared.open(.purchase)
    }
}
