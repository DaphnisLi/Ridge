import AppKit
import QuartzCore
import SwiftUI

/// 菜单栏控制中心面板 + 倒计时二级面板 + 屏底弹层（PRODUCT §6.1）。
@MainActor
final class ControlCenterPanelController {
    static let shared = ControlCenterPanelController()

    private var panel: NSPanel?
    /// 吞点击根视图下的 SwiftUI host（勿只挂 view，否则 controller 会被释放）。
    private var panelHosting: NSViewController?
    private var detailPanel: NSPanel?
    private var detailHosting: NSViewController?
    private var sheetPanel: NSPanel?
    private weak var lastStatusButton: NSStatusBarButton?
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var detailLocalMonitor: Any?
    private var detailGlobalMonitor: Any?
    private var sheetLocalMonitor: Any?
    private var sheetGlobalMonitor: Any?
    /// 二级面板打开期间钉住 key，避免失焦玻璃发灰。
    private var detailKeyObserver: NSObjectProtocol?
    /// 等菜单栏那次点按松开后再夺焦点 / 装点外（否则 key 会被同一击抢回去）。
    private var detailFocusMouseUpMonitor: Any?
    private var detailFocusFallbackWork: DispatchWorkItem?
    private var lastDetailKeyClaimAt: Date = .distantPast
    /// 截屏 / 录屏选区进行中：保留主面板可见，禁点外关闭（PRODUCT §5.5.1）。
    private var retainVisibleForCapture = false
    private var panelBehaviorBeforeCapture: NSWindow.CollectionBehavior?

    private init() {}

    var isPresented: Bool {
        panel?.isVisible == true || detailPanel?.isVisible == true
    }

    /// 选区层成为 key 前调用：去掉 `.transient` 并钉住面板，避免系统自动收起。
    func beginRetainVisibleForCapture(reason: String) {
        guard let panel, panel.isVisible else {
            AppLog.debug("ControlCenter", "截屏保留跳过：面板未开", ["reason": reason])
            return
        }
        if !retainVisibleForCapture {
            panelBehaviorBeforeCapture = panel.collectionBehavior
            // transient 在其它窗成为 key 时会被系统收起——截屏期间必须拿掉。
            var next = panel.collectionBehavior
            next.remove(.transient)
            panel.collectionBehavior = next
            retainVisibleForCapture = true
        }
        panel.orderFrontRegardless()
        AppLog.warn("ControlCenter", "截屏期间保留控制中心", [
            "reason": reason,
            "retained": retainVisibleForCapture
        ])
    }

    /// 选区结束后恢复原先 collectionBehavior；不主动关面板。
    func endRetainVisibleForCapture(reason: String) {
        guard retainVisibleForCapture else { return }
        retainVisibleForCapture = false
        if let panel, let saved = panelBehaviorBeforeCapture {
            panel.collectionBehavior = saved
        }
        panelBehaviorBeforeCapture = nil
        AppLog.info("ControlCenter", "截屏期间保留结束", [
            "reason": reason,
            "stillVisible": panel?.isVisible == true
        ])
    }

    func toggle(from statusButton: NSStatusBarButton?) {
        if isPresented {
            dismiss(reason: "toggle")
        } else {
            present(from: statusButton)
        }
    }

    func present(from statusButton: NSStatusBarButton?) {
        dismissDetail(reason: "presentCenter")
        dismissBottomSheet(reason: "presentCenter")
        lastStatusButton = statusButton

        // 先测内容高（无雾羽化），再加 bleed，避免雾被窗缘裁成硬卡片。
        let contentHeight = measurePreferredHeight(
            ControlCenterRootView(drawsPanelBackground: false),
            fallback: ControlCenterChrome.estimatedPanelHeight
        )
        let place = placement(preferredHeight: contentHeight, statusButton: statusButton)
        let hosting: NSViewController
        if place.needsScroll {
            hosting = makeHosting(
                ControlCenterScrollHost(maxHeight: place.size.height) {
                    ControlCenterRootView(drawsPanelBackground: false)
                }
            )
            AppLog.info("ControlCenter", "面板过高，已限高可滚", [
                "preferred": Int(contentHeight),
                "clamped": Int(place.size.height)
            ])
        } else {
            hosting = makeHosting(ControlCenterRootView(drawsPanelBackground: true))
        }
        let framed = Self.frameWithFogBleed(contentPlacement: place)
        let panel = makeGlassPanel(size: framed.size, hosting: hosting)
        panel.setFrameOrigin(framed.origin)
        panel.orderFrontRegardless()
        IslandInteractionFocus.makeKeyOnly(window: panel, reason: "controlCenterPresent")
        self.panel = panel
        self.panelHosting = hosting
        installClickOutsideMonitors()
        AppLog.info("ControlCenter", "控制中心已打开", [
            "x": Int(framed.origin.x),
            "y": Int(framed.origin.y),
            "h": Int(framed.size.height),
            "scroll": place.needsScroll,
            "fogHardShape": ControlCenterChrome.panelFogUsesHardShape ? 1 : 0,
            "absorbClicks": ControlCenterChrome.panelAbsorbsClicksInBounds ? 1 : 0
        ])
        #if DEBUG
        SettingsVisualVerify.dumpWindowIfRequested(
            panel,
            flagKey: "ridge.debug.dumpControlCenter",
            path: "/tmp/ridge-shot-control-center.png"
        )
        #endif
    }

    /// 关主面板，打开倒计时二级同款弹窗。
    func presentCountdownPicker() {
        presentSecondaryPanel(
            reason: "countdownPicker",
            fallbackHeight: ControlCenterChrome.estimatedCountdownPanelHeight
        ) {
            ControlCenterCountdownPanelView(drawsPanelBackground: false)
        }
    }

    /// 关主面板，打开与倒计时同款的二级面板（剪贴板 / 股票 / 音量等）。
    func presentSecondaryPanel<Content: View>(
        reason: String,
        fallbackHeight: CGFloat,
        @ViewBuilder content: @escaping () -> Content
    ) {
        dismissBottomSheet(reason: reason)
        dismissMain(reason: reason)
        // 测高只用固有高内容，禁止包 TopPinnedHost（会按提案高撑满）。
        let contentHeight = measurePreferredHeight(content(), fallback: fallbackHeight)
        let place = placement(preferredHeight: contentHeight, statusButton: lastStatusButton)
        let hosting: NSViewController
        if place.needsScroll {
            hosting = makeHosting(
                ControlCenterScrollHost(maxHeight: place.size.height) {
                    content()
                }
            )
        } else {
            hosting = makeHosting(
                ControlCenterTopPinnedHost(height: place.size.height) {
                    content()
                }
            )
        }
        let framed = Self.frameWithFogBleed(contentPlacement: place)
        let panel = makeGlassPanel(size: framed.size, hosting: hosting, claimsFocus: true)
        let locked = NSRect(origin: framed.origin, size: framed.size)
        panel.setFrame(locked, display: true)
        panel.lockedFrame = locked
        panel.orderFrontRegardless()
        detailPanel = panel
        detailHosting = hosting
        // 点外监视等松手后再装，避免召唤那一击把面板秒关 / 抢 key。
        armSecondaryFocusWhenIdle(panel: panel, reason: reason)
        AppLog.info("ControlCenter", "二级面板已打开", [
            "reason": reason,
            "x": Int(locked.origin.x),
            "y": Int(locked.origin.y),
            "h": Int(locked.size.height),
            "scroll": place.needsScroll,
            "pinnedTop": 1,
            "isKey": panel.isKeyWindow,
            "buttons": NSEvent.pressedMouseButtons
        ])
    }

    /// 菜单栏点按松开后再夺焦点：把指针移到面板中心，并装点外关闭。
    private func armSecondaryFocusWhenIdle(panel: NSPanel, reason: String) {
        panel.becomesKeyOnlyIfNeeded = false
        removeSecondaryFocusArm()

        let apply: () -> Void = { [weak self, weak panel] in
            guard let self, let panel, self.detailPanel === panel, panel.isVisible else { return }
            self.removeSecondaryFocusArm()
            self.applySecondaryPanelFocus(panel, reason: reason)
            self.installDetailClickOutsideMonitors()
            self.installDetailKeyHold(for: panel, reason: reason)
        }

        if NSEvent.pressedMouseButtons == 0 {
            apply()
            return
        }

        AppLog.warn("ControlCenter", "二级面板等松手后再夺焦点", [
            "reason": reason,
            "buttons": NSEvent.pressedMouseButtons
        ])
        detailFocusMouseUpMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseUp, .rightMouseUp]
        ) { event in
            apply()
            return event
        }
        let fallback = DispatchWorkItem(block: apply)
        detailFocusFallbackWork = fallback
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: fallback)
    }

    private func applySecondaryPanelFocus(_ panel: NSPanel, reason: String) {
        lastDetailKeyClaimAt = Date()
        IslandInteractionFocus.prepare(window: panel, reason: "secondaryFocus:\(reason)")
        Self.warpCursorToCenter(of: panel)
        DispatchQueue.main.async { [weak self, weak panel] in
            guard let self, let panel, self.detailPanel === panel, panel.isVisible else { return }
            if !panel.isKeyWindow || !NSApp.isActive {
                self.lastDetailKeyClaimAt = Date()
                IslandInteractionFocus.prepare(window: panel, reason: "secondaryFocusRetry:\(reason)")
            }
            AppLog.warn("ControlCenter", "二级面板焦点已钉住", [
                "reason": reason,
                "isKey": panel.isKeyWindow,
                "appActive": NSApp.isActive
            ])
        }
    }

    private func removeSecondaryFocusArm() {
        if let detailFocusMouseUpMonitor {
            NSEvent.removeMonitor(detailFocusMouseUpMonitor)
            self.detailFocusMouseUpMonitor = nil
        }
        detailFocusFallbackWork?.cancel()
        detailFocusFallbackWork = nil
    }

    private func installDetailKeyHold(for panel: NSPanel, reason: String) {
        removeDetailKeyHold()
        detailKeyObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, let detail = self.detailPanel, detail === panel, detail.isVisible else { return }
                // 搜索/自定义分钟编辑中：禁止 prepare（会结束编辑、抖焦点）；仅必要时 makeKey。
                if IslandInteractionFocus.isEditing(in: detail) {
                    if !detail.isKeyWindow {
                        detail.makeKey()
                        AppLog.debug("ControlCenter", "编辑中仅 makeKey，跳过 prepare", ["reason": reason])
                    }
                    return
                }
                // 指针已离开面板：勿死抢 key（会跟点外关闭 / 其它窗互撕导致玻璃跳色）。
                guard Self.hitsContent(of: detail, point: NSEvent.mouseLocation) else {
                    AppLog.debug("ControlCenter", "二级面板失焦且指针在外，不夺回", ["reason": reason])
                    return
                }
                // 防抖：刚夺过就又 resign，多半是 activate 抖动，稍后再试。
                if Date().timeIntervalSince(self.lastDetailKeyClaimAt) < 0.25 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { [weak self] in
                        guard let self, let d = self.detailPanel, d === panel, d.isVisible else { return }
                        if IslandInteractionFocus.isEditing(in: d) { return }
                        guard Self.hitsContent(of: d, point: NSEvent.mouseLocation) else { return }
                        guard !d.isKeyWindow else { return }
                        self.lastDetailKeyClaimAt = Date()
                        IslandInteractionFocus.makeKeyOnly(window: d, reason: "secondaryHoldKeyDebounced:\(reason)")
                        AppLog.warn("ControlCenter", "二级面板失焦防抖后夺回", [
                            "reason": reason,
                            "isKey": d.isKeyWindow
                        ])
                    }
                    return
                }
                self.lastDetailKeyClaimAt = Date()
                IslandInteractionFocus.makeKeyOnly(window: detail, reason: "secondaryHoldKey:\(reason)")
                AppLog.warn("ControlCenter", "二级面板失焦后已夺回", [
                    "reason": reason,
                    "isKey": detail.isKeyWindow
                ])
            }
        }
    }

    private func removeDetailKeyHold() {
        if let detailKeyObserver {
            NotificationCenter.default.removeObserver(detailKeyObserver)
            self.detailKeyObserver = nil
        }
    }

    /// AppKit 坐标 → Quartz，把指针移到窗中心。
    private static func warpCursorToCenter(of window: NSWindow) {
        let mid = NSPoint(x: window.frame.midX, y: window.frame.midY)
        guard let primary = NSScreen.screens.first else { return }
        let quartz = CGPoint(x: mid.x, y: primary.frame.maxY - mid.y)
        CGWarpMouseCursorPosition(quartz)
        CGAssociateMouseAndMouseCursorPosition(1)
        AppLog.debug("ControlCenter", "指针已移到二级面板中心", [
            "x": Int(mid.x),
            "y": Int(mid.y)
        ])
    }

    func dismiss(reason: String) {
        dismissMain(reason: reason)
        dismissDetail(reason: reason)
    }

    func presentBottomSheet(_ sheet: ControlCenterActions.BottomSheet) {
        dismissBottomSheet(reason: "replace", animated: false)
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let place = ControlCenterChrome.bottomSheetPlacement(
            screenFrame: screen.frame,
            visibleFrame: screen.visibleFrame
        )
        let root = ControlCenterBottomSheetRoot(
            sheet: sheet,
            contentBottomInset: place.contentBottomInset,
            contentHeight: place.contentHeight
        ) { [weak self] in
            self?.dismissBottomSheet(reason: "userClose")
        }
        let hosting = NSHostingController(rootView: root)
        // 禁止按理想内容缩窗高，否则玻璃只包 200pt、坞带空白。
        hosting.sizingOptions = []
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor

        // 整窗自屏幕最底之下滑入；落定玻璃贴屏底、内容在坞上、坞带点穿。
        let resting = place.travelFrame
        let start = ControlCenterChrome.bottomSheetOffscreenFrame(
            screenFrame: screen.frame,
            travelFrame: resting
        )
        // 须可成为 key：无边框默认不能 key → 用 BottomSheetPanel；禁 transient；点外滑入后再装。
        let panel = ControlCenterBottomSheetPanel(
            contentRect: start,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        // popUpMenu(101) > 程序坞(20)；整窗偏白半透明，坞带点穿。
        panel.level = ControlCenterChrome.bottomSheetWindowLevel
        panel.collectionBehavior = ControlCenterChrome.bottomSheetCollectionBehavior
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        // 浅色外观，配合偏白半透明罩。
        panel.appearance = NSAppearance(named: .vibrantLight)
        let pass = ControlCenterBottomSheetPassthroughView(frame: NSRect(origin: .zero, size: resting.size))
        pass.passthroughHeight = place.contentBottomInset
        pass.allowsDockPassthrough = false
        pass.wantsLayer = true
        pass.layer?.backgroundColor = NSColor.clear.cgColor
        hosting.view.frame = pass.bounds
        hosting.view.autoresizingMask = [.width, .height]
        pass.addSubview(hosting.view)
        panel.contentView = pass
        panel.setFrame(start, display: true)
        panel.orderFrontRegardless()
        sheetPanel = panel
        // 剪贴板搜索要 IME：升 regular 后下一拍再 makeKeyAndOrderFront（同帧 isKey 常假）。
        if sheet == .shelf {
            if NSApp.activationPolicy() != .regular {
                NSApp.setActivationPolicy(.regular)
                AppLog.warn("ControlCenter", "剪贴板弹层已升 regular（IME）")
            }
            Self.assertSheetKeyWindow(panel, reason: "shelfPresent")
        } else {
            panel.makeKey()
            AppLog.warn("ControlCenter", "底栏弹层 makeKey", [
                "sheet": sheet.rawValue,
                "isKey": panel.isKeyWindow,
                "canBecomeKey": panel.canBecomeKey,
                "becomesKeyOnlyIfNeeded": panel.becomesKeyOnlyIfNeeded,
                "appActive": NSApp.isActive
            ])
        }

        let duration = ControlCenterChrome.bottomSheetSlideDuration
        // 滑入未完成时窗框还在屏底外：若立刻装点外监视，指针仍在菜单栏磁贴处会被当成「点外」秒关。
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = duration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().setFrame(resting, display: true)
        }, completionHandler: { [weak self, weak panel] in
            guard let self, let panel, self.sheetPanel === panel else { return }
            (panel.contentView as? ControlCenterBottomSheetPassthroughView)?
                .allowsDockPassthrough = true
            if sheet == .shelf {
                Self.assertSheetKeyWindow(panel, reason: "shelfSettled")
            } else if !panel.isKeyWindow {
                panel.makeKey()
            }
            // 松手后再装点外：避免召唤那一击的残留按下被当成点外。
            // 只经 self.sheetPanel 取窗，禁止对 panel 参数做 weak 嵌套闭包（曾 EXC_BAD_ACCESS）。
            self.armSheetClickOutsideWhenIdle(sheet: sheet)
        })
        AppLog.warn("ControlCenter", "底栏弹层已打开", [
            "sheet": sheet.rawValue,
            "x": Int(resting.minX),
            "y": Int(resting.minY),
            "w": Int(resting.width),
            "h": Int(resting.height),
            "fromScreenBottom": 1,
            "glassToScreenBottom": 1,
            "windowLevel": panel.level.rawValue,
            "dockLevel": Int(CGWindowLevelForKey(.dockWindow)),
            "contentBottomInset": Int(place.contentBottomInset),
            "aboveDock": Int(ControlCenterChrome.bottomSheetDockClearance),
            "topCorner": Int(ControlCenterChrome.bottomSheetTopCornerRadius),
            "transient": panel.collectionBehavior.contains(.transient) ? 1 : 0,
            "hidesOnDeactivate": panel.hidesOnDeactivate ? 1 : 0,
            "clickOutsideDeferredMs": Int(duration * 1000)
        ])
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "ridge.debug.dumpBottomSheet") {
            UserDefaults.standard.set(false, forKey: "ridge.debug.dumpBottomSheet")
            let midPath = "/tmp/ridge-shot-bottom-\(sheet.rawValue)-mid.png"
            let settledPath = "/tmp/ridge-shot-bottom-\(sheet.rawValue)-settled.png"
            let metaPath = "/tmp/ridge-shot-bottom-\(sheet.rawValue)-meta.json"
            let meta: [String: Any] = [
                "sheet": sheet.rawValue,
                "startY": start.minY,
                "travelX": resting.minX,
                "travelY": resting.minY,
                "travelW": resting.width,
                "travelH": resting.height,
                "contentBottomInset": place.contentBottomInset,
                "contentHeight": place.contentHeight,
                "contentMinY": resting.minY + place.contentBottomInset,
                "glassMinY": resting.minY,
                "screenMinY": screen.frame.minY,
                "visibleMinY": screen.visibleFrame.minY
            ]
            if let data = try? JSONSerialization.data(withJSONObject: meta, options: [.prettyPrinted, .sortedKeys]) {
                try? data.write(to: URL(fileURLWithPath: metaPath), options: .atomic)
            }
            // 动画中段（应已越过屏底、仍在抬升）+ 落定。
            DispatchQueue.main.asyncAfter(deadline: .now() + duration * 0.45) { [weak panel] in
                guard let panel else { return }
                SettingsVisualVerify.captureVisibleContent(panel, to: midPath, label: "bottomSheetMid")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.08) { [weak panel] in
                guard let panel else { return }
                SettingsVisualVerify.captureVisibleContent(panel, to: settledPath, label: "bottomSheetSettled")
                let livePath = "/tmp/ridge-verify-bottom-live.png"
                SettingsVisualVerify.captureScreenBottom(to: livePath, heightPoints: 420)
                AppLog.warn("ControlCenter", "底栏弹层验收截图已写", [
                    "mid": midPath,
                    "settled": settledPath,
                    "live": livePath,
                    "meta": metaPath,
                    "panelY": Int(panel.frame.minY),
                    "panelH": Int(panel.frame.height)
                ])
            }
        }
        #endif
    }

    func dismissBottomSheet(reason: String, animated: Bool = true) {
        removeSheetClickOutsideMonitors()
        guard let panel = sheetPanel else { return }
        sheetPanel = nil
        ShelfClipboardSearchFocus.resetIfNeeded(window: panel)
        (panel.contentView as? ControlCenterBottomSheetPassthroughView)?
            .allowsDockPassthrough = false
        let finish: () -> Void = {
            panel.orderOut(nil)
            panel.contentView = nil
            Self.demoteActivationAfterSheetIfNeeded(reason: reason)
            AppLog.warn("ControlCenter", "底栏弹层已关闭", ["reason": reason])
        }
        guard animated, let screen = panel.screen ?? NSScreen.main else {
            finish()
            return
        }
        let out = ControlCenterChrome.bottomSheetOffscreenFrame(
            screenFrame: screen.frame,
            travelFrame: panel.frame
        )
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = ControlCenterChrome.bottomSheetSlideDuration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().setFrame(out, display: true)
        }, completionHandler: finish)
    }

    /// 搜索曾升 regular；关弹层后若无设置/引导，降回 accessory。
    /// `replace` 立刻会再开新弹层：禁止异步 demote 冲掉刚升的 regular（否则搜索无 inputContext）。
    private static func demoteActivationAfterSheetIfNeeded(reason: String) {
        if reason == "replace" {
            AppLog.debug("ControlCenter", "替换弹层跳过降 accessory", ["reason": reason])
            return
        }
        DispatchQueue.main.async {
            if MenuBarController.shared?.isSettingsPresented == true { return }
            if OnboardingController.shared.isPresenting { return }
            // 新弹层已打开且仍要 IME：勿降。
            if ControlCenterPanelController.shared.sheetPanel != nil { return }
            guard NSApp.activationPolicy() == .regular else { return }
            NSApp.setActivationPolicy(.accessory)
            AppLog.warn("ControlCenter", "底栏关闭后降回 accessory", ["reason": reason])
        }
    }

    /// 升 regular → 下一拍 activate + makeKeyAndOrderFront；仍非 key 再重试一次。
    private static func assertSheetKeyWindow(_ panel: NSPanel, reason: String, attempt: Int = 0) {
        if NSApp.activationPolicy() != .regular {
            NSApp.setActivationPolicy(.regular)
        }
        DispatchQueue.main.async {
            guard ControlCenterPanelController.shared.sheetPanel === panel else { return }
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
            AppLog.warn("ControlCenter", "底栏弹层 makeKey", [
                "sheet": "shelf",
                "reason": reason,
                "attempt": attempt,
                "isKey": panel.isKeyWindow,
                "canBecomeKey": panel.canBecomeKey,
                "becomesKeyOnlyIfNeeded": panel.becomesKeyOnlyIfNeeded,
                "appActive": NSApp.isActive,
                "policy": NSApp.activationPolicy() == .regular ? "regular" : "other"
            ])
            if !panel.isKeyWindow, attempt < 2 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    Self.assertSheetKeyWindow(panel, reason: reason, attempt: attempt + 1)
                }
            }
        }
    }

    /// 滑入落定后：等鼠标按键松开再装点外监视，避免召唤点击误关。
    private func armSheetClickOutsideWhenIdle(sheet: ControlCenterActions.BottomSheet) {
        guard let panel = sheetPanel else { return }
        if NSEvent.pressedMouseButtons != 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                self?.armSheetClickOutsideWhenIdle(sheet: sheet)
            }
            return
        }
        installSheetClickOutsideMonitors()
        if !panel.isKeyWindow {
            panel.makeKey()
        }
        AppLog.warn("ControlCenter", "底栏弹层已落定并启用点外关闭", [
            "sheet": sheet.rawValue,
            "y": Int(panel.frame.minY),
            "isKey": panel.isKeyWindow,
            "canBecomeKey": panel.canBecomeKey ? 1 : 0,
            "visible": panel.isVisible ? 1 : 0
        ])
    }

    // MARK: - Panel factory

    private func makeHosting<Content: View>(_ root: Content) -> NSHostingController<Content> {
        let hosting = NSHostingController(rootView: root)
        // 禁止随 SwiftUI 固有高自动改窗：剪贴板搜索筛矮后若缩窗且原点贴底，顶边下沉 → 顶距暴增。
        // 窗高只在 present / relayout 里按顶锚重算（与屏底 `sizingOptions = []` 同因）。
        hosting.sizingOptions = []
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor
        // 雾蒙底无硬外形：禁止圆角裁切把淡雾裁成卡片。
        hosting.view.layer?.cornerRadius = 0
        hosting.view.layer?.masksToBounds = false
        return hosting
    }

    private func makeGlassPanel(
        size: NSSize,
        hosting: NSViewController,
        claimsFocus: Bool = false
    ) -> ControlCenterGlassPanel {
        // 须可 becomeKey：浮层上 NSGlassEffectView 才有液态折射。
        // 二级面板去掉 nonactivating：打开即能真正拿到焦点（与主面板点按路径区分）。
        let style: NSWindow.StyleMask = claimsFocus
            ? [.borderless]
            : [.borderless, .nonactivatingPanel]
        let panel = ControlCenterGlassPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: style,
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        // 禁 `.transient`：失焦时系统易改窗态，液态玻璃会随「指针在不在面板上」跳色（二级面板尤明显）。
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        // 二级：false 才能一打开就 key；主面板仍 onlyIfNeeded。
        panel.becomesKeyOnlyIfNeeded = !claimsFocus
        panel.ignoresMouseEvents = false
        // 根视图吞缝隙点击：透明窗上空白区默认会穿透到浏览器。
        let absorb = ControlCenterHitAbsorbingView(frame: NSRect(origin: .zero, size: size))
        absorb.wantsLayer = true
        absorb.layer?.backgroundColor = NSColor.clear.cgColor
        hosting.view.frame = absorb.bounds
        hosting.view.autoresizingMask = [.width, .height]
        absorb.addSubview(hosting.view)
        panel.contentView = absorb
        panel.setContentSize(size)
        AppLog.debug("ControlCenter", "面板命中层已装", [
            "absorb": ControlCenterChrome.panelAbsorbsClicksInBounds ? 1 : 0,
            "hitInset": Int(ControlCenterChrome.panelHitContentInset),
            "w": Int(size.width),
            "h": Int(size.height)
        ])
        return panel
    }

    /// 编辑显隐 / 加减磁贴后按内容重测并换皮（保持打开、保留编辑态）。
    func relayoutMainIfPresented(reason: String) {
        guard panel != nil else { return }
        let contentHeight = measurePreferredHeight(
            ControlCenterRootView(drawsPanelBackground: false),
            fallback: ControlCenterChrome.estimatedPanelHeight
        )
        let place = placement(preferredHeight: contentHeight, statusButton: lastStatusButton)
        let hosting: NSViewController
        if place.needsScroll {
            hosting = makeHosting(
                ControlCenterScrollHost(maxHeight: place.size.height) {
                    ControlCenterRootView(drawsPanelBackground: false)
                }
            )
        } else {
            hosting = makeHosting(ControlCenterRootView(drawsPanelBackground: true))
        }
        let framed = Self.frameWithFogBleed(contentPlacement: place)
        let next = makeGlassPanel(size: framed.size, hosting: hosting)
        next.setFrameOrigin(framed.origin)
        next.orderFrontRegardless()
        IslandInteractionFocus.makeKeyOnly(window: next, reason: "controlCenterRelayout")
        let old = panel
        panel = next
        panelHosting = hosting
        old?.orderOut(nil)
        old?.contentView = nil
        installClickOutsideMonitors()
        AppLog.info("ControlCenter", "控制中心已重排", [
            "reason": reason,
            "h": Int(framed.size.height),
            "scroll": place.needsScroll
        ])
    }

    private func dismissMain(reason: String) {
        removeClickOutsideMonitors()
        // 显式关闭时清掉截屏保留态，避免残旗。
        if retainVisibleForCapture {
            retainVisibleForCapture = false
            panelBehaviorBeforeCapture = nil
        }
        ControlCenterLayoutStore.shared.resetEditingOnDismiss()
        guard let panel else { return }
        panel.orderOut(nil)
        panel.contentView = nil
        panelHosting = nil
        self.panel = nil
        AppLog.info("ControlCenter", "控制中心已关闭", ["reason": reason])
    }

    private func dismissDetail(reason: String) {
        removeDetailClickOutsideMonitors()
        removeDetailKeyHold()
        removeSecondaryFocusArm()
        guard let detailPanel else { return }
        if let glass = detailPanel as? ControlCenterGlassPanel {
            glass.lockedFrame = nil
        }
        detailPanel.orderOut(nil)
        detailPanel.contentView = nil
        detailHosting = nil
        self.detailPanel = nil
        AppLog.info("ControlCenter", "二级面板已关闭", ["reason": reason])
    }

    /// 测内容固有高（随内容收束；禁把无限高提案当成面板高）。
    private func measurePreferredHeight<Content: View>(
        _ root: Content,
        fallback: CGFloat
    ) -> CGFloat {
        let hosting = NSHostingController(rootView: root)
        let width = ControlCenterChrome.panelWidth
        // 用较大但有限的提案高测固有尺寸；再取 fitting，避免 GeometryReader/infinity 撑满屏。
        let propose = NSSize(width: width, height: 2_400)
        hosting.view.frame = NSRect(origin: .zero, size: propose)
        hosting.view.layoutSubtreeIfNeeded()
        let fitted = hosting.sizeThatFits(in: propose)
        let fitting = hosting.view.fittingSize.height
        var height = max(fitted.height, fitting)
        if height < 120 || height >= ControlCenterChrome.panelMeasureInflateThreshold {
            AppLog.warn("ControlCenter", "内容测高异常，使用兜底", [
                "fitted": Int(fitted.height),
                "fitting": Int(fitting),
                "fallback": Int(fallback)
            ])
            height = fallback
        }
        AppLog.debug("ControlCenter", "面板测高", [
            "h": Int(ceil(height)),
            "fitted": Int(fitted.height),
            "fitting": Int(fitting)
        ])
        return ceil(height)
    }

    /// 内容框外扩雾羽化余量（原点下移、尺寸加大）。
    private static func frameWithFogBleed(
        contentPlacement: ControlCenterPanelLayout.Placement
    ) -> (origin: NSPoint, size: NSSize) {
        let bleed = ControlCenterChrome.panelFogBleed
        return (
            origin: NSPoint(
                x: contentPlacement.origin.x - bleed,
                y: contentPlacement.origin.y - bleed
            ),
            size: NSSize(
                width: contentPlacement.size.width + bleed * 2,
                height: contentPlacement.size.height + bleed * 2
            )
        )
    }

    /// 顶边锚在菜单栏按钮下；过高限高，禁止整板上推盖顶。
    private func placement(
        preferredHeight: CGFloat,
        statusButton: NSStatusBarButton?
    ) -> ControlCenterPanelLayout.Placement {
        let width = ControlCenterChrome.panelWidth
        if let button = statusButton,
           let window = button.window
        {
            let buttonRect = button.convert(button.bounds, to: nil)
            let screenRect = window.convertToScreen(buttonRect)
            let screen = window.screen ?? NSScreen.main
            let visible = screen?.visibleFrame ?? .zero
            let anchorTopY = screenRect.minY - ControlCenterChrome.panelStatusItemGap
            return ControlCenterPanelLayout.placement(
                preferredHeight: preferredHeight,
                width: width,
                anchorTopY: anchorTopY,
                visibleFrame: visible,
                preferredMidX: screenRect.midX
            )
        }
        let visible = NSScreen.main?.visibleFrame ?? .zero
        let anchorTopY = visible.maxY - 28
        return ControlCenterPanelLayout.placement(
            preferredHeight: preferredHeight,
            width: width,
            anchorTopY: anchorTopY,
            visibleFrame: visible,
            preferredMidX: visible.midX
        )
    }

    // MARK: - Click outside

    private func installClickOutsideMonitors() {
        removeClickOutsideMonitors()
        let handler: (NSEvent) -> NSEvent? = { [weak self] event in
            guard let self, let panel = self.panel, panel.isVisible else { return event }
            // 截屏选区覆盖全屏时点按勿关面板，否则截不到控制中心。
            if self.retainVisibleForCapture { return event }
            let point = NSEvent.mouseLocation
            // 仅内容框算「面板内」；羽化区点穿并关面板（含点到菜单栏）。
            if Self.hitsContent(of: panel, point: point) { return event }
            if let detail = self.detailPanel, detail.isVisible, Self.hitsContent(of: detail, point: point) {
                return event
            }
            if let sheet = self.sheetPanel, sheet.isVisible, sheet.frame.contains(point) {
                return event
            }
            self.dismiss(reason: "clickOutside")
            return event
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: handler)
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self, let panel = self.panel, panel.isVisible else { return }
            if self.retainVisibleForCapture { return }
            let point = NSEvent.mouseLocation
            if Self.hitsContent(of: panel, point: point) { return }
            if let detail = self.detailPanel, detail.isVisible, Self.hitsContent(of: detail, point: point) { return }
            if let sheet = self.sheetPanel, sheet.isVisible, sheet.frame.contains(point) { return }
            self.dismiss(reason: "clickOutsideGlobal")
        }
    }

    private static func hitsContent(of panel: NSPanel, point: NSPoint) -> Bool {
        ControlCenterChrome.contentHitFrame(forPanelFrame: panel.frame).contains(point)
    }

    private func removeClickOutsideMonitors() {
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
    }

    private func installDetailClickOutsideMonitors() {
        removeDetailClickOutsideMonitors()
        let handler: (NSEvent) -> NSEvent? = { [weak self] event in
            guard let self, let detail = self.detailPanel, detail.isVisible else { return event }
            if Self.hitsContent(of: detail, point: NSEvent.mouseLocation) { return event }
            self.dismissDetail(reason: "clickOutside")
            return event
        }
        detailLocalMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown],
            handler: handler
        )
        detailGlobalMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            guard let self, let detail = self.detailPanel, detail.isVisible else { return }
            if Self.hitsContent(of: detail, point: NSEvent.mouseLocation) { return }
            self.dismissDetail(reason: "clickOutsideGlobal")
        }
    }

    private func removeDetailClickOutsideMonitors() {
        if let detailLocalMonitor {
            NSEvent.removeMonitor(detailLocalMonitor)
            self.detailLocalMonitor = nil
        }
        if let detailGlobalMonitor {
            NSEvent.removeMonitor(detailGlobalMonitor)
            self.detailGlobalMonitor = nil
        }
    }

    private func installSheetClickOutsideMonitors() {
        removeSheetClickOutsideMonitors()
        let handler: (NSEvent) -> NSEvent? = { [weak self] event in
            guard let self, let sheet = self.sheetPanel, sheet.isVisible else { return event }
            if Self.hitsBottomSheetContent(sheet, point: NSEvent.mouseLocation) { return event }
            self.dismissBottomSheet(reason: "clickOutside")
            return event
        }
        sheetLocalMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown],
            handler: handler
        )
        sheetGlobalMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            guard let self, let sheet = self.sheetPanel, sheet.isVisible else { return }
            if Self.hitsBottomSheetContent(sheet, point: NSEvent.mouseLocation) { return }
            self.dismissBottomSheet(reason: "clickOutsideGlobal")
        }
    }

    /// 落定后坞带不算弹层内容（可点穿 / 点坞收起）。
    private static func hitsBottomSheetContent(_ sheet: NSPanel, point: NSPoint) -> Bool {
        guard sheet.frame.contains(point) else { return false }
        guard let pass = sheet.contentView as? ControlCenterBottomSheetPassthroughView,
              pass.allowsDockPassthrough,
              pass.passthroughHeight > 0
        else {
            return true
        }
        let localY = point.y - sheet.frame.minY
        return localY >= pass.passthroughHeight
    }

    private func removeSheetClickOutsideMonitors() {
        if let sheetLocalMonitor {
            NSEvent.removeMonitor(sheetLocalMonitor)
            self.sheetLocalMonitor = nil
        }
        if let sheetGlobalMonitor {
            NSEvent.removeMonitor(sheetGlobalMonitor)
            self.sheetGlobalMonitor = nil
        }
    }
}
