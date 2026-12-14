import AppKit
import SwiftUI

@MainActor
final class MenuBarController: NSObject, NSWindowDelegate {
    /// 供岛在指针落在设置窗上时强制点击穿透，避免挡住设置内按钮。
    private(set) static weak var shared: MenuBarController?

    private var statusItem: NSStatusItem?
    private weak var island: IslandController?
    private var settingsWindowController: NSWindowController?
    private var openSettingsObserver: NSObjectProtocol?
    private var appActiveObserver: NSObjectProtocol?
    private var appResignObserver: NSObjectProtocol?
    private var prewarmWorkItem: DispatchWorkItem?
    /// 从打开到 orderOut 全程为 true；勿仅靠 `isVisible`（关窗竞态时岛会误吞关闭按钮）。
    private(set) var isSettingsPresented = false

    /// 当前设置窗（展示中）。
    var settingsWindow: NSWindow? {
        guard isSettingsPresented else { return nil }
        return settingsWindowController?.window
    }

    /// 屏幕坐标是否落在展示中的设置窗上（含标题栏红灯）。
    func isPointerOverPresentedSettings(_ mouse: NSPoint = NSEvent.mouseLocation) -> Bool {
        guard isSettingsPresented,
              let window = settingsWindowController?.window,
              // 覆盖层期间被临时收起的设置窗不算（否则岛会对一块看不见的窗口区域点击穿透）。
              window.isVisible
        else { return false }
        return window.frame.contains(mouse)
    }

    /// 设置窗被全屏覆盖层临时收起前的现场：结束后据此决定「放回前台」还是「留在后台」。
    private struct SettingsOverlaySnapshot {
        /// 采集开始那一刻本 App 是否就是用户正在用的 App。
        /// 用 frontmostApplication 比对，而不是 `NSApp.isActive`：后者可能滞后（实测出现过
        /// 前台已是访达、`isActive` 仍为 true 的情况）。
        var wasFrontmost: Bool
        var wasKeyWindow: Bool
        var previousFrontApp: NSRunningApplication?
    }

    private var settingsOverlaySnapshot: SettingsOverlaySnapshot?

    /// 截屏 / 框选等全屏覆盖层开始前调用：只记录现场，**不隐藏设置窗**。
    /// 保持可见是为了让设置窗仍在 CG 窗口列表里、能被窗口选中截屏命中（layer == 0）；
    /// 采集期间由 screenSaver 级选区层全屏盖住，结束后在 `resumeSettingsAfterOverlay` 里
    /// 据现场决定恢复前台还是 orderBack 留后台并把前台还给原 App，避免设置窗抢前台。
    func suspendSettingsForOverlay() {
        guard isSettingsPresented,
              let window = settingsWindowController?.window, window.isVisible
        else { return }
        // 覆盖旧快照：上一次采集若异常收尾没走到 resume，以当前状态为准，避免此后再也收不起窗。
        let frontApp = NSWorkspace.shared.frontmostApplication
        settingsOverlaySnapshot = SettingsOverlaySnapshot(
            wasFrontmost: frontApp?.processIdentifier == ProcessInfo.processInfo.processIdentifier,
            wasKeyWindow: window.isKeyWindow,
            previousFrontApp: frontApp
        )
        AppLog.warn("Overlay", "全屏覆盖层开始，记录设置窗现场（保持可见）", [
            "appActive": NSApp.isActive,
            "frontApp": frontApp?.localizedName ?? "",
            "wasFrontmost": settingsOverlaySnapshot?.wasFrontmost ?? false
        ])
    }

    /// 覆盖层结束后恢复设置窗。
    /// 关键：采集前本 App 不在前台时**不能** orderFront——那会把设置窗顶到用户正在用的 App 前面
    /// （「设置页突然冒出来」），并顺带把焦点从别的 App 抢走。此时只把窗放回后台，并把前台还给原 App。
    func resumeSettingsAfterOverlay() {
        guard let snapshot = settingsOverlaySnapshot else { return }
        settingsOverlaySnapshot = nil
        guard isSettingsPresented, let window = settingsWindowController?.window else { return }

        if snapshot.wasFrontmost {
            if snapshot.wasKeyWindow {
                window.makeKeyAndOrderFront(nil)
            } else {
                window.orderFront(nil)
            }
            AppLog.warn("Overlay", "全屏覆盖层结束，恢复设置窗（原在前台）")
            return
        }

        // 关键：只对「当前仍可见」的窗口做 orderBack。
        // `orderBack` 会把已隐藏的窗口重新显示出来——首次截屏时设置窗已被
        // `hideSettingsBeforeTeardown` 隐藏（那一轮没走到钩子），orderBack 就凭空
        // 把它复活并顶到最前（用户看到的「设置页自己跑出来」）。第二次截屏时它
        // 本就可见，走正常路径，所以不抢。
        let visibleBefore = window.isVisible
        if visibleBefore {
            window.orderBack(nil)
        }
        // 采集层的 `NSApp.activate` 把前台从用户正在用的 App 抢走了；这里把激活还回去。
        let wasActive = NSApp.isActive
        if wasActive {
            NSApp.deactivate()
        }
        // 再显式把前台还给原 App：先 deactivate 让系统交出激活，再点名激活原 App，
        // 两步都做才稳定（只做前者偶尔激活回自己；只做后者在 helper 类 App 上常调不动）。
        // 必须同步：本方法由 SelectionController.onWillTeardown 在撤选区层之前调用，
        // 延迟会让设置窗在撤层后仍短暂停在最前（抢前台）。
        var restored = false
        if let previous = snapshot.previousFrontApp,
           previous.processIdentifier != ProcessInfo.processInfo.processIdentifier
        {
            restored = previous.activate(options: [])
        }
        AppLog.warn("Overlay", "全屏覆盖层结束，设置窗压后台", [
            "visibleBefore": visibleBefore,
            "deactivate": wasActive,
            "policy": NSApp.activationPolicy().rawValue,
            "frontApp": snapshot.previousFrontApp?.localizedName ?? "",
            "activateOk": restored,
            "afterFrontApp": NSWorkspace.shared.frontmostApplication?.localizedName ?? "",
            "settingsVisible": window.isVisible,
            "settingsKey": window.isKeyWindow,
            "settingsLevel": window.level.rawValue,
            "appActive": NSApp.isActive
        ])
    }

    /// 撤选区层**之前**：先隐藏设置窗，避免撤层瞬间它以最前姿态闪一帧。
    /// 真正恢复可见由 `resumeSettingsAfterOverlay` 在选区层全部 resignKey 之后完成
    /// （选区层还是 key window 时 `NSApp.deactivate()` 会被系统忽略，Ridge 仍 active，
    /// 设置窗 normal 级就会盖在其他 App 之上）。
    func hideSettingsBeforeTeardown() {
        guard isSettingsPresented,
              let window = settingsWindowController?.window, window.isVisible
        else { return }
        window.orderOut(nil)
        AppLog.warn("Overlay", "撤层前先隐藏设置窗", ["visible": window.isVisible])
    }

    func start(island: IslandController) {
        Self.shared = self
        self.island = island
        // squareLength 比 variableLength 更易点；图标裁切后约 22pt，避免「芝麻粒」。
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            // 菜单栏专用线稿（MenuBarIcon），与程序坞彩色 AppIcon 分开；template 随系统外观着色。
            let fromAsset = NSImage(named: "MenuBarIcon")
            let icon = fromAsset
                ?? NSImage(systemSymbolName: "rectangle.topthird.inset.filled", accessibilityDescription: nil)
            icon?.size = NSSize(width: 22, height: 22)
            icon?.isTemplate = true
            button.image = icon
            button.imagePosition = .imageOnly
            button.toolTip = "Ridge"
            button.target = self
            button.action = #selector(statusItemActivated(_:))
            // 左键开控制中心；右键出设置 / 退出（PRODUCT §6.1）。
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            AppLog.info("Overlay", "菜单栏图标已设置", [
                "asset": fromAsset != nil ? "MenuBarIcon" : "sf.symbol.fallback",
                "pointSize": 22
            ])
        }
        statusItem = item

        openSettingsObserver = NotificationCenter.default.addObserver(
            forName: .ridgeOpenSettings,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let activateApp = (note.userInfo?[SettingsNavigator.activateAppUserInfoKey] as? Bool) ?? true
            Task { @MainActor in
                self?.presentSettings(activateApp: activateApp)
            }
        }

        appResignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self,
                      let window = self.settingsWindowController?.window,
                      window.isVisible
                else { return }
                AppLog.info("Settings", "App 失去前台（设置仍打开）", [
                    "settingsKey": window.isKeyWindow,
                    "key": Self.describeKeyWindow()
                ])
                IslandController.shared?.setSettingsWindowFocused(false)
            }
        }

        appActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let window = self?.settingsWindowController?.window,
                      window.isVisible
                else { return }
                AppLog.info("Settings", "App 回到前台（设置仍打开）", [
                    "settingsKey": window.isKeyWindow,
                    "key": Self.describeKeyWindow()
                ])
                guard window.isKeyWindow else { return }
                IslandController.shared?.setSettingsWindowFocused(true)
            }
        }

        // 空闲时预热设置窗，避免第一次点开卡一下。
        let work = DispatchWorkItem { [weak self] in
            self?.prewarmSettingsWindowIfNeeded()
        }
        prewarmWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: work)

        AppLog.info("Overlay", "菜单栏已就绪")
    }

    func stop() {
        prewarmWorkItem?.cancel()
        prewarmWorkItem = nil
        ControlCenterPanelController.shared.dismiss(reason: "menuBarStop")
        ControlCenterPanelController.shared.dismissBottomSheet(reason: "menuBarStop")
        if let openSettingsObserver {
            NotificationCenter.default.removeObserver(openSettingsObserver)
            self.openSettingsObserver = nil
        }
        if let appResignObserver {
            NotificationCenter.default.removeObserver(appResignObserver)
            self.appResignObserver = nil
        }
        if let appActiveObserver {
            NotificationCenter.default.removeObserver(appActiveObserver)
            self.appActiveObserver = nil
        }
        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
            self.statusItem = nil
        }
    }

    @objc private func statusItemActivated(_ sender: Any?) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp {
            presentStatusContextMenu()
            return
        }
        ControlCenterPanelController.shared.toggle(from: statusItem?.button)
    }

    /// 右键：设置 + 退出（不挂 `statusItem.menu`，以免左键也被菜单吃掉）。
    private func presentStatusContextMenu() {
        ControlCenterPanelController.shared.dismiss(reason: "statusContextMenu")
        guard let button = statusItem?.button else { return }

        let menu = NSMenu()
        let settings = NSMenuItem(
            title: L10n.Common.settings,
            action: #selector(openSettingsFromStatusMenu),
            keyEquivalent: ""
        )
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        let quit = NSMenuItem(
            title: L10n.Common.quitApp,
            action: #selector(quitFromStatusMenu),
            keyEquivalent: ""
        )
        quit.target = self
        menu.addItem(quit)

        AppLog.info("ControlCenter", "菜单栏右键菜单", ["items": "settings,quit"])
        let point = NSPoint(x: button.bounds.midX, y: button.bounds.maxY + 2)
        menu.popUp(positioning: nil, at: point, in: button)
    }

    @objc private func openSettingsFromStatusMenu() {
        AppLog.info("ControlCenter", "右键菜单打开设置")
        presentSettingsFromControlCenter()
    }

    @objc private func quitFromStatusMenu() {
        AppLog.info("Overlay", "右键菜单退出应用")
        NSApp.terminate(nil)
    }

    /// 控制中心「设置」磁贴：关面板后打开设置大窗。
    func presentSettingsFromControlCenter() {
        ControlCenterPanelController.shared.dismiss(reason: "openSettings")
        ControlCenterPanelController.shared.dismissBottomSheet(reason: "openSettings")
        presentSettings(activateApp: true)
    }

    /// - Parameter activateApp: 菜单点开为 true；调试 relaunch 为 false，窗可见但不抢键盘前台。
    private func presentSettings(activateApp: Bool) {
        let openedAt = Date()
        AppLog.warn("Settings", "打开设置窗", ["activateApp": activateApp])
        // 先于 orderFront 标记展示 + 开会话，避免岛窗盖住标题栏时尚未穿透。
        isSettingsPresented = true
        // 设置打开期间进入 regular，才能被 ⌘Tab 切回来；关闭后再变回 accessory。
        promoteForSettingsWindow()
        IslandController.shared?.beginSettingsSessionCollapsed()

        let window = ensureSettingsWindow()
        let screen = Self.activeScreen()
        // 每次打开都套回预设尺寸并相对当前屏居中（避免复用窗留在旧位置/旧宽度）。
        // NavigationSplitView 侧栏会在首帧之后再参与布局，可能把窗往右撑开；
        // 因此先居中一次，orderFront 后再钉尺寸并二次居中。
        applyDefaultSizeAndCenter(window, on: screen)
        if activateApp {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        } else {
            // 只把窗露出来，不 activate：前台键盘仍留在当前 App（如 Cursor）。
            window.orderFrontRegardless()
        }

        // 先把窗画出来，下一拍再钉岛，避免「建窗 + 展开岛」同帧抢主线程。
        DispatchQueue.main.async {
            self.applyDefaultSizeAndCenter(window, on: screen)
            self.syncIslandPreviewForCurrentSection()
            let visible = screen?.visibleFrame ?? .zero
            let frame = window.frame
            AppLog.warn("Settings", activateApp ? "设置窗已前置" : "设置窗已展示（不抢前台）", [
                "ms": Int(Date().timeIntervalSince(openedAt) * 1000),
                "section": SettingsNavigator.shared.section.rawValue,
                "activateApp": activateApp,
                "frameW": Int(frame.width),
                "leftGap": Int(frame.minX - visible.minX),
                "rightGap": Int(visible.maxX - frame.maxX)
            ])
            #if DEBUG
            SettingsVisualVerify.runIfRequested(window: window)
            #endif
        }
    }

    /// 隐藏关闭：保留 hosting，下次打开不再冷启动 SwiftUI。
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard sender === settingsWindowController?.window else { return true }
        AppLog.warn("Settings", "收到关闭请求")
        // 先摘展示标记并 orderOut：否则清会话后岛仍盖在红灯上，点关闭像卡死。
        isSettingsPresented = false
        sender.orderOut(nil)
        WidgetFlyAnimator.shared.cancel()
        ResourceMonitorSession.shared.setSettingsVisible(false)
        IslandController.shared?.setSettingsLivePreview(false, forceCollapseOnEnd: true)
        AppLog.warn("Settings", "设置窗已隐藏（保留实例）")
        demoteAfterSettingsClosed()
        return false
    }

    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow,
              closing === settingsWindowController?.window
        else { return }
        isSettingsPresented = false
        WidgetFlyAnimator.shared.cancel()
        IslandController.shared?.setSettingsLivePreview(false, forceCollapseOnEnd: true)
        AppLog.warn("Settings", "设置窗关闭，结束灵动岛实时预览")
        demoteAfterSettingsClosed()
    }

    func windowDidResignKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow,
              window === settingsWindowController?.window
        else { return }
        AppLog.info("Settings", "设置窗 resignKey", [
            "appActive": NSApp.isActive,
            "visible": window.isVisible,
            "key": Self.describeKeyWindow()
        ])
        IslandController.shared?.setSettingsWindowFocused(false)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow,
              window === settingsWindowController?.window
        else { return }
        AppLog.info("Settings", "设置窗 becomeKey", [
            "appActive": NSApp.isActive,
            "key": Self.describeKeyWindow()
        ])
        IslandController.shared?.setSettingsWindowFocused(true)
    }

    private static func describeKeyWindow() -> String {
        guard let key = NSApp.keyWindow else { return "nil" }
        let title = key.title.isEmpty ? String(describing: type(of: key)) : key.title
        return "\(title)#\(ObjectIdentifier(key))"
    }

    private func promoteForSettingsWindow() {
        guard NSApp.activationPolicy() != .regular else { return }
        NSApp.setActivationPolicy(.regular)
        AppLog.debug("Settings", "activationPolicy → regular")
    }

    private func demoteAfterSettingsClosed() {
        // 下一轮 runloop 再降级，避免关窗动画期间抢焦点异常。
        DispatchQueue.main.async {
            guard !self.isSettingsPresented else { return }
            IslandController.shared?.setSettingsLivePreview(false, forceCollapseOnEnd: true)
            // 引导还在时勿降 accessory，否则引导窗被盖住。
            if OnboardingController.shared.isPresenting {
                AppLog.warn("Settings", "设置窗已关，引导仍在，保持 regular")
                OnboardingController.shared.reassertFrontIfNeeded(reason: "settingsClosed")
                return
            }
            NSApp.setActivationPolicy(.accessory)
            AppLog.warn("Settings", "设置窗已关，activationPolicy → accessory")
        }
    }

    private func ensureSettingsWindow() -> NSWindow {
        if let existing = settingsWindowController?.window {
            return existing
        }
        let window = makeSettingsWindow()
        settingsWindowController = NSWindowController(window: window)
        AppLog.info("Settings", "设置窗已创建", ["chrome": "whitePage-grayCards"])
        return window
    }

    private func prewarmSettingsWindowIfNeeded() {
        guard settingsWindowController?.window == nil else { return }
        let window = makeSettingsWindow()
        // 放到屏外并先 layout 一次，不抢焦点、不切 activationPolicy。
        window.setFrameOrigin(NSPoint(x: -10_000, y: -10_000))
        window.orderBack(nil)
        window.layoutIfNeeded()
        window.contentView?.layoutSubtreeIfNeeded()
        window.orderOut(nil)
        settingsWindowController = NSWindowController(window: window)
        AppLog.info("Settings", "设置窗已预热")
    }

    private func makeSettingsWindow() -> NSWindow {
        let root = SettingsRootView(settings: IslandSettings.shared)
        let hosting = NSHostingController(rootView: root)
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = SettingsChrome.nsPageBackground.cgColor

        let size = SettingsChrome.windowDefaultSize
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        window.title = "Ridge"
        window.titlebarAppearsTransparent = true
        window.backgroundColor = SettingsChrome.nsPageBackground
        window.contentViewController = hosting
        window.isReleasedWhenClosed = false
        window.minSize = SettingsChrome.windowMinSize
        window.setContentSize(size)
        window.delegate = self
        return window
    }

    /// 按当前侧栏页同步岛预览态（打开设置 / 侧栏切页共用）。
    func syncIslandPreviewForCurrentSection() {
        switch SettingsNavigator.shared.section {
        case .widgets:
            ResourceMonitorSession.shared.setSettingsVisible(false)
            // 仅小组件库设计 sticky 挡无自动收 tip 的程序展开（防连震）。
            IslandController.shared?.beginSettingsSessionCollapsed(designSticky: true)
        case .resourceMonitor, .focusInsights:
            ResourceMonitorSession.shared.setSettingsVisible(true)
            IslandController.shared?.beginSettingsSessionCollapsed(designSticky: false)
        case .island, .hotkeys, .general, .about:
            ResourceMonitorSession.shared.setSettingsVisible(false)
            IslandController.shared?.beginSettingsSessionCollapsed(designSticky: false)
        #if DEBUG
        case .islandTestLab:
            // 与灵动岛 / 通用等页相同：非设计 sticky，走正式 tip 展开路径。
            ResourceMonitorSession.shared.setSettingsVisible(false)
            IslandController.shared?.beginSettingsSessionCollapsed(designSticky: false)
        #endif
        }
    }

    /// 钉死内容尺寸后，按「内容矩形 → 外框」居中到指定屏的 visibleFrame。
    private func applyDefaultSizeAndCenter(_ window: NSWindow, on screen: NSScreen?) {
        let contentSize = SettingsChrome.windowDefaultSize
        window.setContentSize(contentSize)
        window.layoutIfNeeded()
        window.contentView?.layoutSubtreeIfNeeded()
        center(window, contentSize: contentSize, on: screen)
    }

    private func center(_ window: NSWindow, contentSize: NSSize, on screen: NSScreen?) {
        guard let screen else {
            window.center()
            return
        }
        // 用 frameRect(forContentRect:) 拿含标题栏的外框，避免只按 content 宽算原点导致视觉偏一侧。
        let frameSize = window.frameRect(
            forContentRect: NSRect(origin: .zero, size: contentSize)
        ).size
        let visible = screen.visibleFrame
        let origin = NSPoint(
            x: visible.midX - frameSize.width / 2,
            y: visible.midY - frameSize.height / 2
        )
        window.setFrame(NSRect(origin: origin, size: frameSize), display: true)
    }

    private static func activeScreen() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    }
}
