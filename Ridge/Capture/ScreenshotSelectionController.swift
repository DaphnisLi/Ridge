import AppKit
import Foundation

/// 全屏选区：悬停吸附窗口；窗外=当前屏全屏；单击确认选区；拖拽自由框选。
/// 截屏可开 Tab 切换长短；录屏关闭 Tab。
@MainActor
final class ScreenshotSelectionController {
    enum Outcome {
        case cancelled
        /// AppKit 全局矩形（左下原点）。
        case region(CGRect)
        case window(ScreenshotWindowTarget)
    }

    struct Options: Equatable {
        /// 是否响应 Tab（仅截屏长短切换）。
        var handlesModeToggle: Bool = true
        static let screenshot = Options(handlesModeToggle: true)
        static let screenRecord = Options(handlesModeToggle: false)
    }

    static let shared = ScreenshotSelectionController()

    private var windows: [ScreenshotSelectionWindow] = []
    private var keyLocalMonitor: Any?
    private var keyGlobalMonitor: Any?
    private var completion: ((Outcome) -> Void)?
    private var isActive = false
    private var options: Options = .screenshot
    /// 撤选区层**之前**同步回调：先隐藏设置窗，避免撤层瞬间它以最前姿态闪一帧。
    var onWillTeardown: (() -> Void)?
    /// 选区层全部 resignKey + orderOut **之后**同步回调：此时 `NSApp.deactivate()` 才生效，
    /// 才能把设置窗 orderBack 压回后台并把前台还给原 App。
    var onDidTeardown: (() -> Void)?

    private init() {}

    func begin(
        options: Options = .screenshot,
        completion: @escaping (Outcome) -> Void
    ) {
        // 先清钩子：begin 开头会 cancel 上一轮残留窗口，那次 teardownUI 不该触发
        // 本轮「撤层前恢复设置窗」，否则截屏一开始就误把设置窗压回后台。
        onWillTeardown = nil
        onDidTeardown = nil
        cancel(emitting: false)
        self.options = options
        self.completion = completion
        isActive = true

        for screen in NSScreen.screens {
            let window = ScreenshotSelectionWindow(
                screen: screen,
                handlesModeToggle: options.handlesModeToggle
            ) { [weak self] outcome in
                self?.finish(outcome)
            }
            windows.append(window)
            // 只 orderFrontRegardless，暂不 makeKey —— 多屏场景下最后一个窗口会抢 key，
            // 导致副屏窗口永远拿不到 key，AppKit 的规则是非 key 窗口第一次点击只激活不响应，
            // 第二次点击才触发 mouseDown/mouseUp → 副屏要点两下才能提交选区。
            window.orderFrontRegardless()
        }

        // 把 key 交给鼠标当前所在屏的窗口：那块屏就是当前屏，画灰遮罩 + 选区；
        // 其他屏的窗口保持非 key（同时 isPointerInside=false → drawRect 直接 return）。
        let mousePoint = NSEvent.mouseLocation
        let mouseScreen = NSScreen.screens.first { $0.frame.contains(mousePoint) }
            ?? NSScreen.main
        if let target = windows.first(where: { $0.screen === mouseScreen }) {
            target.makeKeyAndOrderFront(nil)
        } else if let first = windows.first {
            first.makeKeyAndOrderFront(nil)
        }
        // 必须 activate：accessory policy 的 window 在非 active App 下即使 makeKey 也拿不到事件。
        // 选区层是 screenSaver 级 + orderFrontRegardless，永远盖在设置窗（regular 级）之上，
        // activate 不会让设置窗露出，最多只是 promote 一下它的 order，视觉上无变化。
        NSApp.activate(ignoringOtherApps: true)
        let hasVisibleSettings = MenuBarController.shared?.settingsWindow?.isVisible == true
        AppLog.info("ScreenCapture", "选区层已显示", [
            "screens": windows.count,
            "mousePoint": "\(mousePoint)",
            "keyScreen": mouseScreen.map { "main=\($0 === NSScreen.main)" } ?? "nil",
            "modeToggle": options.handlesModeToggle,
            "hasVisibleSettings": hasVisibleSettings,
            "appActive": NSApp.isActive
        ])

        // 选区 makeKey 后再次钉住控制中心（.transient 已被 beginRetain 拿掉）。
        ControlCenterPanelController.shared.beginRetainVisibleForCapture(reason: "selectionShown")

        keyLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyDown(event, source: "local") ?? event
        }
        keyGlobalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            Task { @MainActor in
                _ = self?.handleKeyDown(event, source: "global")
            }
        }
    }

    func cancel() {
        cancel(emitting: true)
    }

    /// 会话侧主动收尾：只拆层，不再回调，避免与 `finishScreenshot` 双收。
    func abortSilently() {
        completion = nil
        cancel(emitting: false)
        isActive = false
    }

    @discardableResult
    private func handleKeyDown(_ event: NSEvent, source: String) -> NSEvent? {
        guard isActive else { return event }
        if event.keyCode == 53 {
            AppLog.info("ScreenCapture", "截屏 Esc", ["source": source])
            finish(.cancelled)
            return source == "local" ? nil : event
        }
        if options.handlesModeToggle, event.keyCode == ScreenshotMode.toggleKeyCode {
            AppLog.info("ScreenCapture", "截屏 Tab 切换模式", ["source": source])
            ScreenCaptureSession.shared.toggleScreenshotMode(reason: "tab:\(source)")
            return source == "local" ? nil : event
        }
        return event
    }

    private func cancel(emitting: Bool) {
        guard isActive || !windows.isEmpty else {
            if !emitting {
                isActive = false
                completion = nil
            }
            return
        }
        teardownUI()
        if emitting {
            let cb = completion
            completion = nil
            isActive = false
            cb?(.cancelled)
        } else {
            isActive = false
            completion = nil
        }
    }

    private func finish(_ outcome: Outcome) {
        guard isActive else { return }
        teardownUI()
        let cb = completion
        completion = nil
        isActive = false
        cb?(outcome)
    }

    private func teardownUI() {
        // 必须先于撤层：设置窗此刻还在最前，先压回后台再撤选区层，
        // 否则撤层和 resume 之间会渲染一帧设置窗抢前台。
        onWillTeardown?()
        if let keyLocalMonitor {
            NSEvent.removeMonitor(keyLocalMonitor)
            self.keyLocalMonitor = nil
        }
        if let keyGlobalMonitor {
            NSEvent.removeMonitor(keyGlobalMonitor)
            self.keyGlobalMonitor = nil
        }
        for window in windows {
            // 先 resignKey 再 orderOut：选区层是 key window 时 App 不会放掉 active，
            // `NSApp.deactivate()` 会被系统忽略 → Ridge 仍 active，设置窗（normal 级）
            // 就盖在其他 App 之上（orderBack 只在本 App 窗口栈内排序，跨 App 无效）。
            if window.isKeyWindow {
                window.resignKey()
            }
            window.orderOut(nil)
            window.close()
        }
        windows.removeAll()
        // 选区层已全部 resignKey，此时 deactivate 才能真正让 App 交出 active。
        if NSApp.isActive {
            NSApp.deactivate()
        }
        // 撤层完成后再恢复设置窗（orderBack 压后台 + 归还前台）。
        onDidTeardown?()
    }
}

// MARK: - Overlay window

@MainActor
private final class ScreenshotSelectionWindow: NSPanel {
    private let onComplete: (ScreenshotSelectionController.Outcome) -> Void

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init(
        screen: NSScreen,
        handlesModeToggle: Bool,
        onComplete: @escaping (ScreenshotSelectionController.Outcome) -> Void
    ) {
        self.onComplete = onComplete
        let frame = screen.frame
        super.init(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        setFrame(frame, display: false)
        isFloatingPanel = true
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
        isReleasedWhenClosed = false

        let view = ScreenshotSelectionView(frame: CGRect(origin: .zero, size: frame.size))
        view.handlesModeToggle = handlesModeToggle
        view.onCommit = { [weak self] outcome in
            self?.onComplete(outcome)
        }
        contentView = view
    }

    func start() {
        orderFrontRegardless()
        makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

@MainActor
private final class ScreenshotSelectionView: NSView {
    var onCommit: ((ScreenshotSelectionController.Outcome) -> Void)?
    var handlesModeToggle: Bool = true

    private var hoveredWindow: ScreenshotWindowTarget?
    private var dragStartLocal: CGPoint?
    private var dragCurrentLocal: CGPoint?
    private var isFreeDragging = false
    /// 指针是否在本屏遮罩上（多屏时只有当前屏画全屏选区）。
    private var isPointerInside = false
    private let dragThreshold: CGFloat = 4

    override var isFlipped: Bool { false }
    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
        window?.acceptsMouseMovedEvents = true
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(
            NSTrackingArea(
                rect: bounds,
                options: [
                    .activeAlways,
                    .mouseMoved,
                    .mouseEnteredAndExited,
                    .inVisibleRect,
                    .cursorUpdate
                ],
                owner: self,
                userInfo: nil
            )
        )
    }

    override func mouseEntered(with event: NSEvent) {
        isPointerInside = true
        refreshHover(at: event)
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        isPointerInside = false
        hoveredWindow = nil
        needsDisplay = true
    }

    override func cursorUpdate(with event: NSEvent) {
        NSCursor.crosshair.set()
    }

    override func draw(_ dirtyRect: NSRect) {
        let highlight: CGRect?
        if isFreeDragging, let dragStartLocal, let dragCurrentLocal {
            highlight = CGRect(
                x: min(dragStartLocal.x, dragCurrentLocal.x),
                y: min(dragStartLocal.y, dragCurrentLocal.y),
                width: abs(dragCurrentLocal.x - dragStartLocal.x),
                height: abs(dragCurrentLocal.y - dragStartLocal.y)
            )
        } else if let hoveredWindow {
            highlight = localRect(forAppKit: ScreenshotWindowHitTest.appKitRect(fromCG: hoveredWindow.boundsCG))
        } else if isPointerInside {
            // 窗外（无窗口命中）：当前屏全屏选区。
            highlight = bounds
        } else {
            // 鼠标根本不在这块屏上（多屏场景）：整个窗口透明，别把副屏染灰。
            return
        }

        guard let hole = highlight, hole.width >= 1, hole.height >= 1 else {
            NSColor.black.withAlphaComponent(0.42).setFill()
            bounds.fill()
            return
        }

        let path = NSBezierPath(rect: bounds)
        path.appendRect(hole)
        path.windingRule = .evenOdd
        NSColor.black.withAlphaComponent(0.42).setFill()
        path.fill()

        NSColor.white.withAlphaComponent(0.95).setStroke()
        let border = NSBezierPath(rect: hole.insetBy(dx: 0.5, dy: 0.5))
        border.lineWidth = 1.5
        border.stroke()

        let label = "\(Int(hole.width)) × \(Int(hole.height))"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .medium),
            .foregroundColor: NSColor.white
        ]
        let size = label.size(withAttributes: attrs)
        let labelOrigin = CGPoint(
            x: hole.midX - size.width / 2,
            y: min(hole.maxY + 8, bounds.maxY - size.height - 4)
        )
        NSColor.black.withAlphaComponent(0.55).setFill()
        CGRect(
            x: labelOrigin.x - 6,
            y: labelOrigin.y - 3,
            width: size.width + 12,
            height: size.height + 6
        ).fill()
        label.draw(at: labelOrigin, withAttributes: attrs)
    }

    override func mouseMoved(with event: NSEvent) {
        guard !isFreeDragging else { return }
        isPointerInside = true
        refreshHover(at: event)
    }

    override func mouseDown(with event: NSEvent) {
        let local = convert(event.locationInWindow, from: nil)
        dragStartLocal = local
        dragCurrentLocal = local
        isFreeDragging = false
        isPointerInside = true
        refreshHover(at: event)
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        let local = convert(event.locationInWindow, from: nil)
        dragCurrentLocal = local
        if let dragStartLocal {
            let dx = abs(local.x - dragStartLocal.x)
            let dy = abs(local.y - dragStartLocal.y)
            if dx >= dragThreshold || dy >= dragThreshold {
                isFreeDragging = true
                hoveredWindow = nil
            }
        }
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        let local = convert(event.locationInWindow, from: nil)
        dragCurrentLocal = local
        defer {
            dragStartLocal = nil
            dragCurrentLocal = nil
            isFreeDragging = false
            needsDisplay = true
        }

        if isFreeDragging, let dragStartLocal {
            let rect = CGRect(
                x: min(dragStartLocal.x, local.x),
                y: min(dragStartLocal.y, local.y),
                width: abs(local.x - dragStartLocal.x),
                height: abs(local.y - dragStartLocal.y)
            )
            guard rect.width >= 4, rect.height >= 4 else {
                onCommit?(.cancelled)
                return
            }
            onCommit?(.region(screenRect(fromLocal: rect)))
            return
        }

        if let hoveredWindow {
            onCommit?(.window(hoveredWindow))
            return
        }

        // 窗外：截当前屏全屏。
        AppLog.info("ScreenCapture", "窗外单击 → 当前屏全屏")
        onCommit?(.region(screenRect(fromLocal: bounds)))
    }

    override func rightMouseDown(with event: NSEvent) {
        onCommit?(.cancelled)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onCommit?(.cancelled)
        } else if handlesModeToggle, event.keyCode == ScreenshotMode.toggleKeyCode {
            ScreenCaptureSession.shared.toggleScreenshotMode(reason: "tab:overlay")
        } else {
            super.keyDown(with: event)
        }
    }

    private func refreshHover(at event: NSEvent) {
        guard let window else { return }
        let screenPoint = window.convertPoint(toScreen: event.locationInWindow)
        let next = ScreenshotWindowHitTest.window(atAppKitPoint: screenPoint)
        if next != hoveredWindow {
            hoveredWindow = next
            needsDisplay = true
            if let next {
                AppLog.debug("ScreenCapture", "悬停吸附窗口", [
                    "owner": next.ownerName,
                    "id": Int(next.windowID)
                ])
            } else {
                AppLog.debug("ScreenCapture", "悬停窗外 → 当前屏全屏选区")
            }
        } else {
            needsDisplay = true
        }
    }

    private func localRect(forAppKit rect: CGRect) -> CGRect? {
        guard let window else { return nil }
        let winRect = window.convertFromScreen(rect)
        return convert(winRect, from: nil)
    }

    private func screenRect(fromLocal local: CGRect) -> CGRect {
        let windowRect = convert(local, to: nil)
        return window?.convertToScreen(windowRect) ?? local
    }
}
