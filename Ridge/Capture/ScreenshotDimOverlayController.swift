import AppKit

/// 长截屏滚动期间保留选区遮罩：选区外压暗、选区内透出原样（与选区态同一观感）。
/// 只做视觉，不吃鼠标事件；`sharingType = .none` 让自身不进截屏画面。
@MainActor
final class ScreenshotDimOverlayController {
    static let shared = ScreenshotDimOverlayController()

    /// 与选区层同一压暗值（PRODUCT §5.5.1）。
    static let dimAlpha: CGFloat = 0.42

    private var windows: [NSWindow] = []

    private init() {}

    func show(holeAppKitRect: CGRect) {
        hide()
        for screen in NSScreen.screens {
            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.setFrame(screen.frame, display: false)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.ignoresMouseEvents = true
            // 低于灵动岛（statusWindow + 2），保证滚动中仍看得到「长截屏中 | ⏎ 停止」。
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)))
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.isReleasedWhenClosed = false
            // 关键：遮罩不进截屏，否则每帧都把暗角拼进结果。
            window.sharingType = .none

            let view = ScreenshotDimMaskView(frame: CGRect(origin: .zero, size: screen.frame.size))
            view.screenOrigin = screen.frame.origin
            view.holeGlobalAppKitRect = holeAppKitRect
            window.contentView = view
            window.orderFrontRegardless()
            windows.append(window)
        }
        AppLog.info("ScreenCapture", "长截屏遮罩已显示", [
            "screens": windows.count,
            "w": Int(holeAppKitRect.width),
            "h": Int(holeAppKitRect.height)
        ])
    }

    func hide() {
        guard !windows.isEmpty else { return }
        for window in windows {
            window.orderOut(nil)
            window.close()
        }
        windows.removeAll()
        AppLog.info("ScreenCapture", "长截屏遮罩已收起")
    }
}

/// 全屏压暗 + 选区透出：与 `ScreenshotSelectionView.draw` 同一套 evenOdd 填充。
@MainActor
private final class ScreenshotDimMaskView: NSView {
    var screenOrigin: CGPoint = .zero
    /// 全局 AppKit 坐标下的选区；为空则整屏压暗。
    var holeGlobalAppKitRect: CGRect = .null

    override var isOpaque: Bool { false }
    override var acceptsFirstResponder: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        let dim = NSColor.black.withAlphaComponent(ScreenshotDimOverlayController.dimAlpha)

        guard !holeGlobalAppKitRect.isNull else {
            dim.setFill()
            bounds.fill()
            return
        }
        // 全局坐标 → 本屏视图坐标（AppKit 原点左下，两套坐标同向）。
        let local = CGRect(
            x: holeGlobalAppKitRect.minX - screenOrigin.x,
            y: holeGlobalAppKitRect.minY - screenOrigin.y,
            width: holeGlobalAppKitRect.width,
            height: holeGlobalAppKitRect.height
        )
        // 洞口外扩 2pt：压暗与描边都落在截取矩形之外，长截屏画面不会沾上遮罩边缘。
        let hole = local.insetBy(dx: -2, dy: -2).intersection(bounds)
        guard hole.width >= 1, hole.height >= 1 else {
            dim.setFill()
            bounds.fill()
            return
        }

        let path = NSBezierPath(rect: bounds)
        path.appendRect(hole)
        path.windingRule = .evenOdd
        dim.setFill()
        path.fill()

        NSColor.white.withAlphaComponent(0.95).setStroke()
        let border = NSBezierPath(rect: hole.insetBy(dx: 0.75, dy: 0.75))
        border.lineWidth = 1.5
        border.stroke()
    }
}
