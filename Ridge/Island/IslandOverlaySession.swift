import AppKit
import SwiftUI

/// 单屏翼排布对齐量：内容实测写入壳水平偏移（让行内中空对准硬件刘海），控制器可点区同步读取。
@MainActor
final class IslandWingAlignment {
    /// `(右宽 − 左宽) / 2`；胶囊态无中空可对，恒 0。
    private(set) var horizontalOffset: CGFloat = 0
    /// 偏移变化后由控制器重算可点区。
    var onChange: (() -> Void)?

    func update(_ value: CGFloat, left: CGFloat, right: CGFloat) {
        guard abs(value - horizontalOffset) > 0.01 else { return }
        horizontalOffset = value
        AppLog.warn("IslandGeometry", "翼排布壳偏移", [
            "left": left,
            "right": right,
            "offset": value
        ])
        onChange?()
    }
}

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
    /// 指针是否落在本屏岛壳上（收缩待命 / 程序展开 tip 皆算）→ 待命小岛 / tip 的展开态。
    /// 由 `IslandController.syncPointerInside` 按指针命中结算；按下期间钉住。
    var pointerInside = false
    /// 双翼半岛：指针所在侧（该侧加宽出操作按钮）；未落在任一侧为 nil。
    var pointerWingSide: IslandFlushWingStyle.Side?
    /// 本屏翼排布左右不对称量：壳与可点区同步水平偏移。
    let wingAlignment = IslandWingAlignment()

    // MARK: - 壳渲染自检（内容层旁路上报，控制器 20Hz 校验）

    /// 内容层最近一次上报的壳目标尺寸（其 `bodySize`）。
    var reportedShellTarget: CGSize = .zero
    /// 内容层最近一次上报的可见壳尺寸（`shellWidth/Height`）。
    var reportedShellSize: CGSize = .zero
    /// 内容层最近一次求值时读到的 `viewModel.panelSize`（用于发现「body 不再重算」）。
    var reportedVMSeenSize: CGSize = .zero
    /// 壳动效是否在飞（弹簧 / 高轴曲线未落定）。
    var reportedShellAnimating = false
    /// 连续自检不通过次数（≥8 ≈ 0.4s 触发一次强制重投）。
    var shellDesyncCount = 0
    /// 最近一次重建 Hosting 的时间（重建后 2s 内不再重复）。
    var lastShellRebuildAt = Date.distantPast
    /// 根视图代数：每次重投自增，旧根视图的壳状态上报一律丢弃（见 `makeRoot`）。
    private(set) var shellGeneration = 0

    func noteShellState(
        target: CGSize,
        current: CGSize,
        vmSeen: CGSize,
        animating: Bool,
        generation: Int
    ) {
        // 旧根视图（已被重投替换）的壳驱动可能仍在跑并继续上报它自己那份 bodySize；
        // 不分代数会把过期尺寸写回覆盖当前值（展开态判据 / 壳自检都会读到旧壳宽）。
        guard generation == shellGeneration else { return }
        reportedShellTarget = target
        reportedShellSize = current
        reportedVMSeenSize = vmSeen
        reportedShellAnimating = animating
    }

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

    private func makeRoot(
        viewModel: IslandViewModel,
        settings: IslandSettings,
        runtime: WidgetRuntime
    ) -> IslandContentView {
        // 每次重投换一代：旧根视图的壳驱动可能仍在跑并继续上报它自己那份 bodySize，
        // 不分代数会把过期尺寸写回覆盖当前值（展开态判据 / 壳自检都会读到旧壳宽）。
        shellGeneration += 1
        let generation = shellGeneration
        return IslandContentView(
            viewModel: viewModel,
            settings: settings,
            runtime: runtime,
            overlayUsesCapsule: geometry?.isCapsulePresentation ?? false,
            overlayNotchHeight: geometry?.notchHeight ?? 32,
            overlayNotchWidth: geometry?.notchWidth ?? 160,
            overlayHidesIdleVisual: hidesIdleVisual,
            overlayHidesForFullscreen: hidesForFullscreen,
            overlayIsExpanded: isExpanded,
            overlayExpandedByPointer: expandedByPointer,
            overlayPanelSize: panelSize,
            overlayPointerInside: pointerInside,
            overlayPointerWingSide: pointerWingSide,
            overlayWingAlignment: wingAlignment,
            onShellState: { [weak self] target, current, vmSeen, animating in
                self?.noteShellState(
                    target: target,
                    current: current,
                    vmSeen: vmSeen,
                    animating: animating,
                    generation: generation
                )
            }
        )
    }

    func refreshRoot(
        viewModel: IslandViewModel,
        settings: IslandSettings,
        runtime: WidgetRuntime
    ) {
        guard geometry != nil, let hostingView else { return }
        hostingView.rootView = makeRoot(viewModel: viewModel, settings: settings, runtime: runtime)
    }

    /// 壳渲染与目标尺寸持续不符时整块重建 Hosting：换新视图图 → 清壳层状态 → `onAppear` 直接落位到目标尺寸。
    /// 根视图「原地重投」在 SwiftUI 更新飞行中可能被丢弃，旧图不再跟踪 `viewModel`，
    /// 表现为壳停在旧尺寸、内容被裁；这是兜底自愈路径。
    func rebuildHosting(
        viewModel: IslandViewModel,
        settings: IslandSettings,
        runtime: WidgetRuntime,
        onHorizontalPageSwipe: @escaping (Int) -> Void,
        panTarget: AnyObject,
        panAction: Selector
    ) {
        guard geometry != nil else { return }
        shellDesyncCount = 0
        lastShellRebuildAt = Date()
        installHosting(
            rootView: makeRoot(viewModel: viewModel, settings: settings, runtime: runtime),
            onHorizontalPageSwipe: onHorizontalPageSwipe,
            panTarget: panTarget,
            panAction: panAction
        )
        applyWindowFrame(window.frame)
    }

    func tearDown() {
        window.orderOut(nil)
        window.contentView = nil
        hostingView = nil
    }
}
