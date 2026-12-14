import AppKit
import SwiftUI

/// 单块显示器上的岛浮层（窗 + 命中层 + Hosting）。
@MainActor
final class IslandOverlaySession {
    let displayID: CGDirectDisplayID
    let window: IslandWindow
    let hitTestView: IslandHitTestView
    var hostingView: IslandHostingView<IslandContentView>?
    var geometry: NotchGeometry?
    var screen: NSScreen?
    var pagePanRecognizer: HorizontalPagePanRecognizer?
    /// 本屏胶囊空闲隐藏（与其它屏独立）。
    var hidesIdleVisual = false
    /// 本屏被前台铺满 / 系统遮罩时隐藏（与其它屏独立；勿全局一刀切）。
    var hidesForFullscreen = false
    /// 本屏是否展开（控制台悬停等按屏独立；tip 共享展开会同时点亮各屏）。
    var isExpanded = false
    /// 本屏展开是否由指针交互驱动（鼠标在岛面板 / 保展开区内）。
    /// 程序展开（瞬时 tip、常驻提示、专注终局、设置预览、测试台）恒为 false → 收缩态实心黑（PRODUCT §2.1）。
    var expandedByPointer = false
    /// 本屏展开面板尺寸（独立于其它屏；共享 tip 时可与 VM 对齐）。
    var panelSize: CGSize = CGSize(width: 160, height: 32)

    init(displayID: CGDirectDisplayID) {
        self.displayID = displayID
        window = IslandWindow.make()
        hitTestView = IslandHitTestView()
        hitTestView.wantsLayer = true
        hitTestView.layer?.backgroundColor = NSColor.clear.cgColor
        window.contentView = hitTestView
        if let frameView = hitTestView.superview {
            frameView.wantsLayer = true
            frameView.layer?.backgroundColor = NSColor.clear.cgColor
        }
    }

    func installHosting(
        rootView: IslandContentView,
        onHorizontalPageSwipe: @escaping (Int) -> Void,
        panTarget: AnyObject,
        panAction: Selector
    ) {
        let hosting = IslandHostingView(rootView: rootView)
        hosting.translatesAutoresizingMaskIntoConstraints = true
        hosting.appearance = NSAppearance(named: .darkAqua)
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = NSColor.clear.cgColor
        // 必须非不透明，否则 clear 岛底也挡不住/合成发黑。
        hosting.layer?.isOpaque = false
        hosting.onHorizontalPageSwipe = onHorizontalPageSwipe
        hostingView = hosting
        hitTestView.subviews.forEach { $0.removeFromSuperview() }
        hitTestView.addSubview(hosting)

        let pan = HorizontalPagePanRecognizer(target: panTarget, action: panAction)
        pan.delaysPrimaryMouseButtonEvents = false
        hitTestView.gestureRecognizers
            .compactMap { $0 as? HorizontalPagePanRecognizer }
            .forEach { hitTestView.removeGestureRecognizer($0) }
        hitTestView.addGestureRecognizer(pan)
        pagePanRecognizer = pan
    }

    func applyWindowFrame(_ frame: CGRect) {
        window.setFrame(frame, display: true)
        if let hostingView {
            hostingView.frame = CGRect(origin: .zero, size: frame.size)
        }
        hitTestView.frame = CGRect(origin: .zero, size: frame.size)
    }

    func refreshRoot(
        viewModel: IslandViewModel,
        settings: IslandSettings,
        runtime: WidgetRuntime
    ) {
        guard let geometry, let hostingView else { return }
        hostingView.rootView = IslandContentView(
            viewModel: viewModel,
            settings: settings,
            runtime: runtime,
            overlayUsesCapsule: geometry.isCapsulePresentation,
            overlayNotchHeight: geometry.notchHeight,
            overlayNotchWidth: geometry.notchWidth,
            overlayHidesIdleVisual: hidesIdleVisual,
            overlayHidesForFullscreen: hidesForFullscreen,
            overlayIsExpanded: isExpanded,
            overlayExpandedByPointer: expandedByPointer,
            overlayPanelSize: panelSize
        )
    }

    func tearDown() {
        window.orderOut(nil)
        window.contentView = nil
        hostingView = nil
    }
}
