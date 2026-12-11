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

    /// 选区结束后恢复 transient；不主动关面板。
    func endRetainVisibleForCapture(reason: String) {
        guard retainVisibleForCapture else { return }
        retainVisibleForCapture = false
        if let panel {
            if let saved = panelBehaviorBeforeCapture {
                panel.collectionBehavior = saved
            } else {
                var next = panel.collectionBehavior
                next.insert(.transient)
                panel.collectionBehavior = next
            }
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
        dismissBottomSheet(reason: "countdownPicker")
        dismissMain(reason: "countdownPicker")
        let contentHeight = measurePreferredHeight(
            ControlCenterCountdownPanelView(drawsPanelBackground: false),
            fallback: ControlCenterChrome.estimatedCountdownPanelHeight
        )
        let place = placement(preferredHeight: contentHeight, statusButton: lastStatusButton)
        let hosting: NSViewController
        if place.needsScroll {
            hosting = makeHosting(
                ControlCenterScrollHost(maxHeight: place.size.height) {
                    ControlCenterCountdownPanelView(drawsPanelBackground: false)
                }
            )
        } else {
            hosting = makeHosting(ControlCenterCountdownPanelView(drawsPanelBackground: true))
        }
        let framed = Self.frameWithFogBleed(contentPlacement: place)
        let panel = makeGlassPanel(size: framed.size, hosting: hosting)
        panel.setFrameOrigin(framed.origin)
        panel.orderFrontRegardless()
        IslandInteractionFocus.makeKeyOnly(window: panel, reason: "controlCenterCountdown")
        detailPanel = panel
        detailHosting = hosting
        installDetailClickOutsideMonitors()
        AppLog.info("ControlCenter", "倒计时二级面板已打开", [
            "x": Int(framed.origin.x),
            "y": Int(framed.origin.y),
            "h": Int(framed.size.height),
            "scroll": place.needsScroll
        ])
    }

    func dismiss(reason: String) {
        dismissMain(reason: reason)
        dismissDetail(reason: reason)
    }

    func presentBottomSheet(_ sheet: ControlCenterActions.BottomSheet) {
        dismissBottomSheet(reason: "replace", animated: false)
        let root = ControlCenterBottomSheetRoot(sheet: sheet) { [weak self] in
            self?.dismissBottomSheet(reason: "userClose")
        }
        let hosting = NSHostingController(rootView: root)
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor

        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let resting = ControlCenterChrome.bottomSheetFrame(visibleFrame: screen.visibleFrame)
        let start = ControlCenterChrome.bottomSheetOffscreenFrame(
            screenFrame: screen.frame,
            restingFrame: resting
        )
        let panel = NSPanel(
            contentRect: start,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.contentViewController = hosting
        panel.setFrame(start, display: true)
        panel.orderFrontRegardless()
        sheetPanel = panel
        installSheetClickOutsideMonitors()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = ControlCenterChrome.bottomSheetSlideDuration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().setFrame(resting, display: true)
        }
        AppLog.info("ControlCenter", "底栏弹层已打开", [
            "sheet": sheet.rawValue,
            "x": Int(resting.minX),
            "y": Int(resting.minY),
            "w": Int(resting.width),
            "h": Int(resting.height),
            "fromScreenBottom": 1,
            "aboveDock": Int(ControlCenterChrome.bottomSheetDockClearance),
            "topCorner": Int(ControlCenterChrome.bottomSheetTopCornerRadius)
        ])
        #if DEBUG
        SettingsVisualVerify.dumpWindowIfRequested(
            panel,
            flagKey: "ridge.debug.dumpBottomSheet",
            path: "/tmp/ridge-shot-bottom-\(sheet.rawValue).png"
        )
        #endif
    }

    func dismissBottomSheet(reason: String, animated: Bool = true) {
        removeSheetClickOutsideMonitors()
        guard let panel = sheetPanel else { return }
        sheetPanel = nil
        let finish: () -> Void = {
            panel.orderOut(nil)
            panel.contentViewController = nil
            AppLog.debug("ControlCenter", "底栏弹层已关闭", ["reason": reason])
        }
        guard animated, let screen = panel.screen ?? NSScreen.main else {
            finish()
            return
        }
        let out = ControlCenterChrome.bottomSheetOffscreenFrame(
            screenFrame: screen.frame,
            restingFrame: panel.frame
        )
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = ControlCenterChrome.bottomSheetSlideDuration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().setFrame(out, display: true)
        }, completionHandler: finish)
    }

    // MARK: - Panel factory

    private func makeHosting<Content: View>(_ root: Content) -> NSHostingController<Content> {
        let hosting = NSHostingController(rootView: root)
        hosting.view.wantsLayer = true
        hosting.view.layer?.backgroundColor = NSColor.clear.cgColor
        // 雾蒙底无硬外形：禁止圆角裁切把淡雾裁成卡片。
        hosting.view.layer?.cornerRadius = 0
        hosting.view.layer?.masksToBounds = false
        return hosting
    }

    private func makeGlassPanel(size: NSSize, hosting: NSViewController) -> ControlCenterGlassPanel {
        // 须可 becomeKey：浮层上 NSGlassEffectView 才有液态折射。
        let panel = ControlCenterGlassPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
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
        guard let detailPanel else { return }
        detailPanel.orderOut(nil)
        detailPanel.contentView = nil
        detailHosting = nil
        self.detailPanel = nil
        AppLog.info("ControlCenter", "倒计时二级面板已关闭", ["reason": reason])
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
            if sheet.frame.contains(NSEvent.mouseLocation) { return event }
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
            if sheet.frame.contains(NSEvent.mouseLocation) { return }
            self.dismissBottomSheet(reason: "clickOutsideGlobal")
        }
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
