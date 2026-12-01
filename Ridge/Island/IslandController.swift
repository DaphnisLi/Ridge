import AppKit
import Combine
import SwiftUI

/// 灵动岛窗口控制器：几何对齐、悬停展开、全屏隐藏、多屏降级。
@MainActor
final class IslandController: NSObject {
    /// 设置页实时预览用；由 `start()` 挂上。
    private(set) static weak var shared: IslandController?

    let viewModel = IslandViewModel()
    private let settings = IslandSettings.shared
    private let window = IslandWindow.make()
    private let hitTestView = IslandHitTestView()
    private var hostingView: IslandHostingView<IslandContentView>?
    private var geometry: NotchGeometry?
    private var targetScreen: NSScreen?

    private let fullscreenMonitor = FullscreenMonitor()
    private let displayMonitor = DisplayMonitor()
    private var appearanceObserver: AnyCancellable?
    private var settingsObservers: Set<AnyCancellable> = []

    /// 用屏幕坐标轮询指针，避免 trackingArea 随窗口变形导致抖动。
    private var hoverTimer: Timer?
    /// 指针是否在岛热区内（瞬时通知据此暂停 2s 自动收起）。
    private(set) var isPointerOverIsland = false
    /// 对外别名，供 `IslandNoticeWidget` 等读取悬停态。
    var isHoveringIsland: Bool { isPointerOverIsland }

    /// 仅「小组件 / 控制台」设计 sticky 页挡程序 tip 展开（防 sticky↔设置窗连震）。
    /// 其它设置页开着时 tip 仍走正式程序 expand，与是否测试台无关。
    var blocksProgrammaticNoticeExpand: Bool {
        IslandExpandedPanelPolicy.settingsBlocksProgrammaticNoticeExpand(
            sessionActive: isSettingsSessionActive,
            livePreview: isSettingsLivePreview,
            designSticky: isSettingsDesignSticky
        )
    }

    /// 会议等常驻 tip，或专注终局全岛：指针离开也不收。
    private var keepsExpandedWithoutHoverNow: Bool {
        IslandNoticeCenter.shared.slots.anyKeepsExpandedWithoutHover
            || FocusTimerSession.shared.keepsIslandExpandedWithoutHover
    }
    private var collapseWorkItem: DispatchWorkItem?
    /// 岛内按下拖拽中：保持接收事件，避免穿透把翻页掐断。
    private var isMouseDownInIsland = false
    /// 左键按住且从岛上开始：拖动期间钉住展开（含 ScrollView / 滑条，不依赖翻页手势）。
    private var pointerDragHoldingExpand = false
    /// 控制台列表最近一次纵滑时间；宽限内钉住展开（滚轮无左键）。
    private var lastContentScrollAt: Date = .distantPast
    /// 系统拖文件进入岛 / 悬停在货架投放区：钉住展开，避免展开收起来回闪。
    private var isShelfFileDragPinned = false
    /// SwiftUI 货架 `.onDrop(isTargeted:)` 命中中。
    private var isShelfDropTargeted = false
    /// 上一轮轮询是否正在拖文件（边沿检测松手）。
    private var wasFileDragInProgress = false
    /// 本轮展开是否由货架拖文件（接近 / 投放）引起；未入舱松手后要强收。
    private var islandExpandedForShelfFileDrag = false
    /// 未入舱松手后短暂禁止普通悬停展开，避免回头再开。
    private var suppressHoverExpandUntil = Date.distantPast
    /// 拖文件接近货架时临时抬高层级，便于抢到投放命中。
    private var isShelfDragElevated = false
    /// OCR 全屏遮罩为 screenSaver 级；引导 tip 须抬到其上方才看得见，且保持穿透。
    private var isOCRCaptureElevated = false
    /// 取色 / OCR 进行中：强制整窗穿透，且禁止悬停再展开，避免挡系统放大镜或吞掉 mouseUp。
    private var isExternalPointerToolActive = false
    /// 整岛暂存拖入会话是否仍有效（接近区或投放命中）。
    var isShelfDragSessionActive: Bool {
        isShelfFileDragPinned || isShelfDropTargeted
    }
    private lazy var islandRestingLevel = window.level
    private var pagePanRecognizer: NSPanGestureRecognizer?
    /// 触控板横滑：nonactivating Panel 上的 scrollWheel 常被系统送给下层 App，用监视器兜底。
    private var scrollLocalMonitor: Any?
    private var scrollGlobalMonitor: Any?
    private var scrollAccumX: CGFloat = 0
    private var lastPageSwipeAt: Date = .distantPast
    /// 从控制台翻到矮页后，短暂沿用控制台热区，避免指针还在原下半截被当成离开。
    private var hoverLayoutBoostUntil: Date = .distantPast
    private var hoverLayoutBoost: NotchGeometry.ExpandedLayout?
    /// 设置窗仍打开（不论是否在前台）。
    private var isSettingsSessionActive = false
    /// 设置窗在前台有焦点时钉住展开；失焦后关掉，岛恢复悬停正常逻辑。
    private var isSettingsLivePreview = false
    /// 小组件库 / 控制台设计 sticky：页内预览与真岛 tip 互殴时才挡程序展开。
    private var isSettingsDesignSticky = false
    /// 灵动岛设置页要实时预览；其它页默认保持收起（不钉预览）。
    private var settingsPreferLivePreview = true
    /// 展开触感节流：sticky↔收起互殴时禁止连震。
    private var lastExpandHapticAt: Date = .distantPast

    func start() {
        Self.shared = self
        WidgetRuntime.shared.start()
        installContent()

        displayMonitor.onScreensChanged = { [weak self] in
            self?.relayout(reason: "screenParams")
        }
        displayMonitor.start()

        fullscreenMonitor.onChange = { [weak self] fullscreen, systemOverlay in
            self?.applyFullscreen(appFullscreen: fullscreen, systemOverlay: systemOverlay)
        }
        fullscreenMonitor.start()

        appearanceObserver = viewModel.$appearance
            .removeDuplicates()
            .sink { [weak self] appearance in
                self?.handleAppearanceChange(appearance)
            }

        viewModel.$panelSize
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] size in
                AppLog.debug("Overlay", "面板尺寸变更，刷新可点区", [
                    "w": size.width,
                    "h": size.height
                ])
                self?.updateInteractiveFrame()
            }
            .store(in: &settingsObservers)

        settings.$hideInFullscreen
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] enabled in
                AppLog.info("Settings", "全屏禁用岛设置变更，立即重算", ["enabled": enabled])
                self?.fullscreenMonitor.refresh(reason: "setting")
                guard let self else { return }
                self.applyFullscreen(
                    appFullscreen: self.fullscreenMonitor.isFullscreenActive,
                    systemOverlay: self.fullscreenMonitor.isSystemOverlayActive
                )
            }
            .store(in: &settingsObservers)

        settings.$expandedWidth
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] width in
                guard let self else { return }
                // 窗体占位固定最大宽，这里主要刷新可点区与日志。
                AppLog.info("Settings", "展开宽度变更", [
                    "width": width,
                    "expanded": self.viewModel.isExpanded
                ])
                self.applyWindowFrame(animated: false)
            }
            .store(in: &settingsObservers)

        settings.$capsuleOnExternalDisplay
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] enabled in
                AppLog.info("Settings", "外接胶囊态开关变更，重新对齐几何", ["enabled": enabled])
                self?.relayout(reason: "capsuleSetting")
            }
            .store(in: &settingsObservers)

        WidgetRuntime.shared.$isComboPage
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] combo in
                AppLog.info("Island", "高页布局切换", ["tall": combo])
                self?.updateInteractiveFrame()
            }
            .store(in: &settingsObservers)

        WidgetRuntime.shared.$isControlDeckPage
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] deck in
                AppLog.info("Island", "控制台页尺寸切换", [
                    "controlDeck": deck,
                    "preferredW": NotchGeometry.controlDeckPreferredWidth,
                    "minH": NotchGeometry.controlDeckMinHeight
                ])
                self?.updatePagePanEnabled()
                self?.applyWindowFrame(animated: false)
            }
            .store(in: &settingsObservers)

        // 翻页：控制台内换模块，或滑到番茄页时立刻套对应画布（避免沿用上一页 300×660 / 刘海 30）。
        WidgetRuntime.shared.$activeID
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] id in
                guard let self else { return }
                self.viewModel.allowPanelShrink(for: 0.7, reason: "activeID")
                if FocusTimerSession.shared.showsCompactStandby {
                    self.ensureFocusCompactStandby(reason: "activeID")
                } else if id == FocusTimerWidget.manifest.id {
                    self.applyFocusTimerPanelSizeIfNeeded(reason: "page")
                }
                self.updateInteractiveFrame()
                self.applyWindowFrame(animated: false)
            }
            .store(in: &settingsObservers)

        WidgetRuntime.shared.$isTransientNoticePage
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] notice in
                AppLog.info("Island", "瞬时通知页尺寸切换", ["notice": notice])
                self?.updatePagePanEnabled()
                self?.updateInteractiveFrame()
                self?.applyWindowFrame(animated: false)
            }
            .store(in: &settingsObservers)

        FocusTimerSession.shared.$phase
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] phase in
                AppLog.info("Island", "番茄计时态切换，刷新收起尺寸", ["phase": phase.rawValue])
                self?.viewModel.allowPanelShrink(for: 0.7, reason: "focusPhase")
                // 计时 / 加时 / 正计时只保留贴刘海待命：禁止展开大顶距。
                if phase == .running || phase == .overtime || phase == .countUp {
                    self?.ensureFocusCompactStandby(reason: "phase")
                }
                // 终局等比进行中更高：立刻套画布，避免 Preference 仍按 80pt 矮框裁掉备注热区。
                self?.applyFocusTimerPanelSizeIfNeeded(phase: phase, reason: "phase")
                self?.updateInteractiveFrame()
                self?.applyWindowFrame(animated: true)
            }
            .store(in: &settingsObservers)

        // 电量页台数变化：≤3 一行高 / >3 两行高。
        BatterySession.shared.$devices
            .map(\.count)
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] count in
                guard Self.isBatteryControlDeckPage(WidgetRuntime.shared) else { return }
                AppLog.info("Island", "电量外设台数变化，刷新岛高", [
                    "devices": count,
                    "layout": "\(NotchGeometry.controlDeckBatteryLayout(deviceCount: count))"
                ])
                self?.updateInteractiveFrame()
                self?.applyWindowFrame(animated: false)
            }
            .store(in: &settingsObservers)

        WidgetRuntime.shared.$pageIDs
            .map(\.count)
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] _ in
                self?.updatePagePanEnabled()
            }
            .store(in: &settingsObservers)

        startHoverPolling()
        relayout(reason: "start")
        AppLog.info("Island", "控制器已启动")
    }

    func stop() {
        stopHoverPolling()
        stopScrollPagingMonitors()
        collapseWorkItem?.cancel()
        isSettingsLivePreview = false
        isSettingsSessionActive = false
        isSettingsDesignSticky = false
        settingsPreferLivePreview = true
        fullscreenMonitor.stop()
        displayMonitor.stop()
        appearanceObserver?.cancel()
        settingsObservers.removeAll()
        WidgetRuntime.shared.stop()
        window.orderOut(nil)
        if Self.shared === self {
            Self.shared = nil
        }
    }

    /// 设置窗打开且钉住展开真岛（仅显式需要实时预览时调用；默认开设置用 `beginSettingsSessionCollapsed`）。
    func beginSettingsSession() {
        isSettingsSessionActive = true
        isSettingsDesignSticky = false
        settingsPreferLivePreview = true
        setSettingsLivePreview(true)
        AppLog.info("Island", "设置会话：钉住展开预览")
    }

    /// 设置窗打开但保持收起（页内自有预览，不再钉住展开真岛）。
    /// - Parameter designSticky: 仅小组件库 / 控制台设计页为 `true`，挡无自动收 tip 的程序展开；其余页 `false`。
    func beginSettingsSessionCollapsed(designSticky: Bool = false) {
        isSettingsSessionActive = true
        isSettingsDesignSticky = designSticky
        settingsPreferLivePreview = false
        isSettingsLivePreview = false
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        // OCR / 货架拖入会把岛抬到 screenSaver/popUpMenu，盖住设置红灯且未穿透时整窗假死。
        resetTransientWindowElevation(reason: "settingsOpen")
        setClickThrough(true, reason: "settingsOpen")
        if viewModel.isExpanded {
            viewModel.collapse()
            applyWindowFrame(animated: true)
            updateInteractiveFrame()
        }
        AppLog.warn("Island", "设置会话：保持收起", [
            "expanded": false,
            "designSticky": designSticky,
            "blocksNoticeExpand": blocksProgrammaticNoticeExpand,
            "clickThrough": window.ignoresMouseEvents
        ])
    }

    /// 恢复 resting 层级（设置打开 / 关窗时调用）。
    private func resetTransientWindowElevation(reason: String) {
        guard isShelfDragElevated || isOCRCaptureElevated else { return }
        isShelfDragElevated = false
        isOCRCaptureElevated = false
        isShelfFileDragPinned = false
        window.level = islandRestingLevel
        AppLog.warn("Island", "恢复岛窗 resting 层级", [
            "reason": reason,
            "level": window.level.rawValue
        ])
    }

    /// 设置窗仍打开，但焦点离开（切到其它 App / 其它窗）：恢复岛的正常悬停逻辑。
    /// 焦点回到设置窗：若当前页需要预览则再次钉住展开。
    func setSettingsWindowFocused(_ focused: Bool) {
        guard isSettingsSessionActive else {
            AppLog.debug("Island", "忽略设置焦点变更（无会话）", [
                "focused": focused,
                "key": Self.describeKeyWindow()
            ])
            return
        }
        if focused {
            AppLog.info("Island", "设置窗重新聚焦", [
                "appActive": NSApp.isActive,
                "key": Self.describeKeyWindow(),
                "preferPreview": settingsPreferLivePreview,
                "preview": isSettingsLivePreview
            ])
            if settingsPreferLivePreview {
                setSettingsLivePreview(true)
            }
        } else {
            AppLog.info("Island", "设置窗失焦，岛恢复正常悬停", [
                "appActive": NSApp.isActive,
                "key": Self.describeKeyWindow(),
                "pointerOver": isPointerOverIsland,
                "preview": isSettingsLivePreview
            ])
            // 关掉钉住，不强制收起：指针在岛上则保持，否则走正常收起。
            setSettingsLivePreview(false, forceCollapseOnEnd: false)
        }
    }

    /// 设置页打开某个小组件开关：切到该页；仅在「灵动岛」设置预览模式下展开真岛。
    func presentWidgetEnabled(_ id: WidgetID, fromScreenRect: CGRect?) {
        WidgetRuntime.shared.focusForSettings(id)
        guard settingsPreferLivePreview else {
            AppLog.info("Island", "开关开启：设计页保持收起", ["id": id])
            return
        }
        setSettingsLivePreview(true)
        expand(reason: "widgetEnable")
        applyWindowFrame(animated: true)
        updateInteractiveFrame()

        guard let fromScreenRect,
              fromScreenRect.width > 8,
              fromScreenRect.height > 8,
              let geometry
        else {
            AppLog.info("Island", "开关开启：无飞入起点，直接展示", ["id": id])
            return
        }

        let dest = geometry.expandedFrameOnScreen(width: CGFloat(settings.expandedWidth))
        WidgetFlyAnimator.shared.play(widgetID: id, from: fromScreenRect, to: dest) {
            AppLog.info("Island", "开关开启飞入完成", ["id": id])
        }
    }

    /// 设置页拖拽排序落点后：切到该页；设计页不展开真岛。
    func presentWidgetReordered(_ id: WidgetID) {
        WidgetRuntime.shared.focusForSettings(id)
        guard settingsPreferLivePreview else {
            AppLog.info("Island", "排序后：设计页保持收起", ["id": id])
            return
        }
        setSettingsLivePreview(true)
        if !viewModel.isExpanded {
            expand(reason: "widgetReorder")
            applyWindowFrame(animated: true)
            updateInteractiveFrame()
        }
        AppLog.info("Island", "排序后展示小组件", ["id": id])
    }

    /// 钉住 / 取消钉住展开。
    /// - Parameter forceCollapseOnEnd: 关设置窗时传 `true`，强制收起。
    func setSettingsLivePreview(_ enabled: Bool, forceCollapseOnEnd: Bool = false) {
        if enabled {
            isSettingsSessionActive = true
            if isSettingsLivePreview {
                if !viewModel.isExpanded {
                    expand(reason: "settingsPreview")
                }
                return
            }
            isSettingsLivePreview = true
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            AppLog.info("Island", "设置页实时预览：钉住展开", ["expanded": true])
            expand(reason: "settingsPreview")
            updateInteractiveFrame()
            return
        }

        let wasPreview = isSettingsLivePreview
        isSettingsLivePreview = false
        if forceCollapseOnEnd {
            isSettingsSessionActive = false
            isSettingsDesignSticky = false
            resetTransientWindowElevation(reason: "settingsClose")
        }
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        AppLog.warn("Island", "设置页实时预览结束", [
            "wasPreview": wasPreview,
            "pointerOver": isPointerOverIsland,
            "forceCollapse": forceCollapseOnEnd,
            "sessionActive": isSettingsSessionActive
        ])
        if forceCollapseOnEnd || (!isPointerOverIsland && !isMouseDownInIsland) {
            collapse(reason: "settingsPreviewEnd")
        }
    }

    /// 指针交互是否允许展开：有面板/已点进实况，或瞬时通知保展开；纯空态禁止（避免点出「尚未添加」）。
    private func shouldExpandForPointerInteraction(reason: String) -> Bool {
        // 计时 / 加时 / 正计时：仅贴刘海待命，禁止展开成「刘海下方大顶距」面板（左音乐翼开媒体另走 openExpandedPanel）。
        if FocusTimerSession.shared.showsCompactStandby {
            AppLog.debug("Island", "番茄待命禁止指针展开", ["reason": reason])
            return false
        }
        // 下载待命小岛自带「打开」：悬停不得掀开底层面板（否则伸手点打开会先展开番茄/控制台）。
        if DownloadCompactPresence.isActive {
            AppLog.debug("Island", "下载待命禁止指针展开", ["reason": reason])
            return false
        }
        if WidgetRuntime.shared.allowsHoverExpand {
            return true
        }
        if WidgetRuntime.shared.isShowingEmpty {
            AppLog.debug("Island", "空态禁止指针展开", ["reason": reason])
            return false
        }
        return false
    }

    /// 下载打开/访达选中后：短冷却禁止悬停再展开，避免伸手点外部窗时掀开底层面板。
    func suppressHoverExpandAfterExternalOpen(reason: String) {
        let seconds = IslandExpandedPanelPolicy.postDownloadOpenHoverSuppress
        suppressHoverExpandUntil = Date().addingTimeInterval(seconds)
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        isPointerOverIsland = false
        if viewModel.isExpanded {
            collapse(reason: reason)
        }
        AppLog.warn("Island", "外部打开后抑制悬停展开", [
            "reason": reason,
            "suppressMs": Int(seconds * 1000)
        ])
    }

    /// 下载常驻上岛：必须收起番茄/其它展开页，否则 IslandBody 只画 WidgetHost，绿色「打开」不在树上、整段点穿。
    func ensureDownloadCompactClickable(reason: String) {
        guard DownloadCompactPresence.isActive else { return }
        // 会议 sticky / 取色·OCR 独占 tip 优先，不抢（会议左·下载右由通知页 dual 画）。
        let slots = IslandNoticeCenter.shared.slots
        let exclusiveTip = slots.primary?.displayLane == .exclusive
        if slots.anyKeepsExpandedWithoutHover || exclusiveTip {
            return
        }
        let needsCollapse = viewModel.isExpanded
        // 并排半岛（左音乐右下载 / 左下载右计时）由 dualFlush / compactSize 对齐，勿压成全岛宽。
        let pairedAsPeninsula: Bool = {
            if case .dual(let left, let right) = slots.resolvedLayout {
                return left == .download || right == .download
            }
            return false
        }()
        let size: CGSize = {
            if pairedAsPeninsula {
                let dual = IslandChrome.preparedDualFlushPanelSize(
                    notchWidth: viewModel.notchWidth,
                    notchHeight: viewModel.notchHeight,
                    rightIsOrb: false
                )
                return CGSize(
                    width: NotchGeometry.pixelAlign(dual.width),
                    height: NotchGeometry.compactPanelHeight(notchHeight: viewModel.notchHeight)
                )
            }
            return CGSize(
                width: NotchGeometry.pixelAlign(
                    max(viewModel.notchWidth * NotchGeometry.compactScale, NotchGeometry.mediaCompactWidth)
                ),
                height: NotchGeometry.compactPanelHeight(notchHeight: viewModel.notchHeight)
            )
        }()
        let needsResize = abs(size.width - viewModel.panelSize.width) > 0.5
            || abs(size.height - viewModel.panelSize.height) > 0.5
        guard needsCollapse || needsResize else { return }

        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        if needsCollapse {
            AppLog.warn("Island", "下载常驻抢占：收起展开页以露出打开钮", [
                "reason": reason,
                "page": WidgetRuntime.shared.activeID ?? "nil",
                "phase": DownloadCompleteSession.shared.pending?.phase.rawValue ?? "",
                "peninsula": pairedAsPeninsula
            ])
            collapse(reason: "downloadCompact:\(reason)")
        }
        if needsResize {
            viewModel.forcePanelSize(size, reason: "downloadCompact:\(reason)")
            AppLog.warn("Island", "下载常驻可点区已对齐", [
                "reason": reason,
                "panelW": Int(size.width),
                "panelH": Int(size.height),
                "phase": DownloadCompleteSession.shared.pending?.phase.rawValue ?? "",
                "peninsula": pairedAsPeninsula
            ])
        }
        updateInteractiveFrame(expanded: false)
    }

    func expand(reason: String) {
        let shelfDropExpand = Self.isShelfDropExpandReason(reason)
        let noticeExpand = Self.isNoticeExpandReason(reason)
        let settingsExpand = reason.hasPrefix("settings")
        // 下载常驻（打开钮）期间禁止番茄/悬停等把岛展开盖住；会议/通知 tip / 货架 / 设置预览除外。
        if DownloadCompactPresence.isActive,
           !noticeExpand,
           !shelfDropExpand,
           !settingsExpand
        {
            AppLog.warn("Island", "下载常驻中跳过展开", [
                "reason": reason,
                "phase": DownloadCompleteSession.shared.pending?.phase.rawValue ?? ""
            ])
            ensureDownloadCompactClickable(reason: "blockExpand:\(reason)")
            return
        }
        // 设计页：会议等无自动收的 tip 不得抢展开（与 pointerOverSettings 互殴连震）。
        // 约 3s 瞬时 tip（RAM / 进程结束 / 已复制等）仍程序展开，不依赖悬停。
        if noticeExpand, blocksProgrammaticNoticeExpand,
           !IslandNoticeCenter.shared.slots.anyExpandsDuringSettingsSession
        {
            AppLog.warn("Island", "设置设计页中，跳过程序通知展开", [
                "reason": reason,
                "notice": IslandNoticeCenter.shared.current?.id ?? ""
            ])
            return
        }
        // 已展开时仍要刷番茄画布：进行中→终局不会再走展开，否则 Preference 矮框会一直压住备注热区。
        if viewModel.isExpanded {
            // 短提示替换（取色/OCR →「已复制」圆岛等）：必须允许缩宽，否则卡在上一翼尺寸看不见。
            if noticeExpand {
                viewModel.allowPanelShrink(for: 0.8, reason: "expandAlready:\(reason)")
                applyNoticeTipPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
                AppLog.warn("Island", "通知替换：已允许面板缩小", ["reason": reason])
            } else if shelfDropExpand {
                applyFocusTimerPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
                applyShelfDropPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
            } else {
                applyFocusTimerPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
                applyControlDeckExpandedPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
                applyMediaExpandedPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
            }
            updateInteractiveFrame(expanded: true)
            // 展开不抢前台（见 IslandFocusPolicy）；文本框点击时再 prepare。
            if IslandFocusPolicy.shouldActivateAppOnExpand {
                ensureIslandInteractionReady(reason: "expandAlready:\(reason)")
            } else {
                AppLog.debug("Overlay", "已展开：跳过抢前台", [
                    "reason": reason,
                    "shelfDrop": shelfDropExpand,
                    "externalTool": isExternalPointerToolActive
                ])
            }
            return
        }
        AppLog.info("Island", "展开灵动岛", [
            "reason": reason,
            "expanded": true,
            "settingsSession": isSettingsSessionActive,
            "settingsPreview": isSettingsLivePreview,
            "prevKey": Self.describeKeyWindow(),
            "active": WidgetRuntime.shared.activeID ?? "nil"
        ])
        viewModel.expand()
        // 通知 tip 必须先套圆岛/翼尺寸；勿走控制台/媒体画布把 Ø32 盖掉。
        if noticeExpand {
            applyNoticeTipPanelSizeIfNeeded(reason: "expand:\(reason)")
        } else if shelfDropExpand {
            applyFocusTimerPanelSizeIfNeeded(reason: "expand:\(reason)")
            applyShelfDropPanelSizeIfNeeded(reason: "expand:\(reason)")
        } else {
            // 仅当前页是番茄时写入番茄画布；媒体展开勿套番茄尺寸（内部会判断）。
            applyFocusTimerPanelSizeIfNeeded(reason: "expand:\(reason)")
            // 控制台 / 媒体：立刻抬高可点区与保展开，否则 Preference 未到时下半截一移就收 / 按钮点空。
            applyControlDeckExpandedPanelSizeIfNeeded(reason: "expand:\(reason)")
            applyMediaExpandedPanelSizeIfNeeded(reason: "expand:\(reason)")
        }
        // 不依赖 Combine 时序：展开后立刻把可点区扩到面板，否则仍是刘海 171×30，控制台点全落空。
        updateInteractiveFrame(expanded: true)
        if IslandFocusPolicy.shouldActivateAppOnExpand {
            ensureIslandInteractionReady(reason: "expand:\(reason)")
        } else {
            AppLog.debug("Overlay", "展开：跳过抢前台", [
                "reason": reason,
                "shelfDrop": shelfDropExpand,
                "externalTool": isExternalPointerToolActive
            ])
        }
        startScrollPagingMonitors()
    }

    /// 货架拖文件展开 / 投放：勿 `NSApp.activate`，否则系统会取消跨 App 拖放。
    private static func isShelfDropExpandReason(_ reason: String) -> Bool {
        reason.hasPrefix("shelfDrop")
    }

    private static func isNoticeExpandReason(_ reason: String) -> Bool {
        reason.contains("islandNotice") || reason.hasPrefix("noticeSticky")
    }

    /// 瞬时通知展开：按当前槽位写圆岛 / 翼 / 双 flush / 短条，避免被控制台画布盖成刘海宽。
    private func applyNoticeTipPanelSizeIfNeeded(reason: String) {
        let slots = IslandNoticeCenter.shared.slots
        if slots.anyUsesNotchRightOrbChrome {
            prepareNotchRightOrbLayout(reason: reason)
            return
        }
        if slots.anyUsesNotchWingChrome {
            prepareMeetingWingNoticeLayout(reason: reason)
            return
        }
        if slots.usesDualFlushChrome {
            prepareDualFlushNoticeLayout(reason: reason)
            return
        }
        if case .fullNotice(let payload) = slots.resolvedLayout,
           payload.usesShortBelowNotchChrome
        {
            prepareShortNoticeLayout(reason: reason)
        }
    }

    /// 音乐/专注 + 短 C：贴刘海左右翼，高=刘海，禁止抬到会议双翼或掉到下方。
    func prepareDualFlushNoticeLayout(reason: String) {
        let slots = IslandNoticeCenter.shared.slots
        let rightOrb = slots.usesDualFlushWithRightOrb
        let wingW = slots.dualFlushWingWidth
        let size = IslandChrome.preparedDualFlushPanelSize(
            notchWidth: viewModel.notchWidth,
            notchHeight: viewModel.notchHeight,
            rightIsOrb: rightOrb,
            wingWidth: wingW
        )
        viewModel.forcePanelSize(size, reason: reason)
        updateInteractiveFrame(expanded: true)
        AppLog.warn("Island", "双槽贴刘海布局已预备", [
            "reason": reason,
            "w": Int(size.width),
            "h": Int(size.height),
            "notchW": Int(viewModel.notchWidth),
            "wingW": Int(wingW),
            "rightOrb": rightOrb
        ])
    }

    /// 拖入暂存态立刻写成控制台画布，避免切掉 IslandBody 后 Preference 停在刘海尺寸。
    private func applyShelfDropPanelSizeIfNeeded(reason: String) {
        let size = CGSize(
            width: NotchGeometry.controlDeckPreferredWidth,
            height: NotchGeometry.controlDeckMinHeight
        )
        viewModel.applyMeasuredPanelSize(size)
        updateInteractiveFrame(expanded: true)
        AppLog.info("Island", "货架拖入：已套用控制台面板尺寸", [
            "reason": reason,
            "w": Int(size.width),
            "h": Int(size.height),
            "panelW": Int(viewModel.panelSize.width),
            "panelH": Int(viewModel.panelSize.height)
        ])
    }

    /// 控制台展开：先写入下限面板，避免 Preference 未到时保展开仍停在刘海、下移一半就收。
    private func applyControlDeckExpandedPanelSizeIfNeeded(reason: String) {
        guard WidgetRuntime.shared.isControlDeckPage else { return }
        guard viewModel.isExpanded || reason.hasPrefix("expand:") else { return }
        let size = CGSize(
            width: NotchGeometry.controlDeckPreferredWidth,
            height: NotchGeometry.controlDeckMinHeight
        )
        let next = CGSize(
            width: max(viewModel.panelSize.width, size.width),
            height: max(viewModel.panelSize.height, size.height)
        )
        viewModel.applyMeasuredPanelSize(next)
        updateInteractiveFrame(expanded: true)
        AppLog.info("Island", "控制台展开面板尺寸已套用", [
            "reason": reason,
            "w": Int(next.width),
            "h": Int(next.height),
            "floorW": Int(size.width),
            "floorH": Int(size.height),
            "page": WidgetRuntime.shared.activeID ?? "nil"
        ])
    }

    /// 媒体展开页：先写入下限面板，避免可点区仍是小岛高度、底栏三点不中。
    private func applyMediaExpandedPanelSizeIfNeeded(reason: String) {
        guard WidgetRuntime.shared.activeID == MediaNowPlayingWidget.manifest.id else { return }
        guard viewModel.isExpanded || reason.hasPrefix("expand:") else { return }
        let size = MediaExpandedContentSize.panelSize()
        // 只抬高 / 加宽，不把 Preference 已测到的更大尺寸压回去。
        let next = CGSize(
            width: max(viewModel.panelSize.width, size.width),
            height: max(viewModel.panelSize.height, size.height)
        )
        viewModel.applyMeasuredPanelSize(next)
        updateInteractiveFrame(expanded: true)
        AppLog.info("Island", "媒体展开面板尺寸已套用", [
            "reason": reason,
            "w": Int(next.width),
            "h": Int(next.height),
            "floorW": Int(size.width),
            "floorH": Int(size.height)
        ])
    }

    /// tip 撤完仍悬停：把被短条压矮的可见面板抬回当前页下限 / 稳定大尺寸。
    /// 选时等本就矮的内容页只走 phase 画布，禁止用上一页 media stable 把选时视觉抬高。
    func restoreExpandedContentAfterNoticeEnd(reason: String) {
        guard viewModel.isExpanded else { return }
        applyFocusTimerPanelSizeIfNeeded(reason: "noticeEnd:\(reason)")
        applyControlDeckExpandedPanelSizeIfNeeded(reason: "noticeEnd:\(reason)")
        applyMediaExpandedPanelSizeIfNeeded(reason: "noticeEnd:\(reason)")

        let notch = CGSize(width: viewModel.notchWidth, height: viewModel.notchHeight)
        let stable = viewModel.lastStableExpandedPanelSize
        let page = WidgetRuntime.shared.activeID
        let restoreStableVisual =
            page == MediaNowPlayingWidget.manifest.id
            || WidgetRuntime.shared.isControlDeckPage
        if restoreStableVisual,
           stable.width > notch.width + 8,
           stable.height > notch.height + 8,
           viewModel.panelSize.height + 40 < stable.height
            || IslandExpandedPanelPolicy.isTransientShortPanel(viewModel.panelSize, notch: notch)
        {
            let next = CGSize(
                width: max(viewModel.panelSize.width, stable.width),
                height: max(viewModel.panelSize.height, stable.height)
            )
            viewModel.forcePanelSize(next, reason: "noticeEndRestore:\(reason)")
        }
        updateInteractiveFrame(expanded: true)
        AppLog.warn("Island", "通知结束已恢复展开内容尺寸", [
            "reason": reason,
            "panelW": Int(viewModel.panelSize.width),
            "panelH": Int(viewModel.panelSize.height),
            "stableW": Int(stable.width),
            "stableH": Int(stable.height),
            "page": page ?? "nil",
            "restoreStable": restoreStableVisual
        ])
    }

    /// 当前是番茄页时按 phase 写入内容画布尺寸。
    /// 终局必须抬高可点框：停在进行中 ~80pt 时备注落在 interactiveFrame 外，表现为「点不了输入」。
    /// 进行中 / 加时 / 正计时**禁止**写入展开画布（大顶距），只保留贴刘海待命。
    private func applyFocusTimerPanelSizeIfNeeded(
        phase: FocusTimerPhase? = nil,
        reason: String
    ) {
        guard WidgetRuntime.shared.activeID == FocusTimerWidget.manifest.id else { return }
        let resolved = phase ?? FocusTimerSession.shared.phase
        if resolved == .running || resolved == .overtime || resolved == .countUp {
            ensureFocusCompactStandby(reason: "panelSize:\(reason)")
            return
        }
        // 终局即使尚未 expand 也先写入，避免首帧沿用刘海 30pt / 进行中 80pt。
        guard viewModel.isExpanded
            || reason.hasPrefix("expand:")
            || resolved == .completed
            || reason == "phase"
            || reason == "page"
        else { return }
        let size = FocusTimerContentSize.panelSize(
            phase: resolved,
            notchHeight: viewModel.notchHeight,
            notchWidth: viewModel.notchWidth
        )
        // 终局翼 tip：须 force，否则误缩守卫可能挡住从展开页大高度收到 tip 矮高。
        if resolved == .completed {
            viewModel.forcePanelSize(size, reason: "focusCompleted:\(reason)")
        } else {
            viewModel.applyMeasuredPanelSize(size)
        }
        updateInteractiveFrame(expanded: viewModel.isExpanded || resolved == .completed)
        AppLog.warn("Island", "番茄面板尺寸已套用", [
            "reason": reason,
            "phase": resolved.rawValue,
            "w": Int(size.width),
            "h": Int(size.height),
            "panelW": Int(viewModel.panelSize.width),
            "panelH": Int(viewModel.panelSize.height)
        ])
    }

    /// 计时待命必须贴刘海：若误展开（翻页/悬停），收起并回到 compact 尺寸。
    /// 音乐大面板展开时不抢（左翼开媒体合法）。
    func ensureFocusCompactStandby(reason: String) {
        guard FocusTimerSession.shared.showsCompactStandby else { return }
        if viewModel.isExpanded,
           MediaCompactPresence.isActive,
           WidgetRuntime.shared.activeID == LiveIslandGate.mediaID
        {
            return
        }
        if viewModel.isExpanded {
            AppLog.warn("Island", "番茄待命仍展开，强制收起贴刘海", [
                "reason": reason,
                "phase": FocusTimerSession.shared.phase.rawValue,
                "page": WidgetRuntime.shared.activeID ?? "nil"
            ])
            collapse(reason: "focusCompact:\(reason)")
        }
    }

    /// 计时结束专用：强制翼 tip 矮面板，可点区立刻覆盖备注；顶距 0 贴刘海。
    func applyFocusTimerCompletedLayout(reason: String) {
        let size = FocusTimerContentSize.panelSize(
            phase: .completed,
            notchHeight: viewModel.notchHeight,
            notchWidth: viewModel.notchWidth
        )
        viewModel.forcePanelSize(size, reason: reason)
        updateInteractiveFrame(expanded: true)
        AppLog.warn("Island", "番茄终局翼 tip 布局已预备", [
            "reason": reason,
            "w": Int(size.width),
            "h": Int(size.height),
            "wingW": Int(FocusTimerContentSize.completedWingWidth)
        ])
    }

    /// 进入取色 / OCR：收岛、清按住态、强制穿透，并挡住悬停展开。
    func beginExternalPointerTool(reason: String) {
        isExternalPointerToolActive = true
        isMouseDownInIsland = false
        pointerDragHoldingExpand = false
        isPointerOverIsland = false
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        if viewModel.isExpanded {
            collapse(reason: reason)
        }
        setClickThrough(true, reason: "beginExternalTool:\(reason)")
        if window.isKeyWindow {
            window.resignKey()
        }
        demoteIslandInteractionIfNeeded(reason: "beginExternalTool:\(reason)")
        // OCR 遮罩盖住 status 级岛窗；抬到 screenSaver 之上才能看见引导 tip。
        setOCRCaptureWindowElevation(reason.contains("OCR") || reason.contains("ocr"))
        AppLog.warn("Overlay", "外部指针工具开始", [
            "reason": reason,
            "clickThrough": window.ignoresMouseEvents,
            "ocrElevated": isOCRCaptureElevated
        ])
    }

    /// 短提示上岛前预备尺寸：在 `IslandNoticeCenter.present` 改内容之前调用，避免 Preference 先拒缩。
    func prepareShortNoticeLayout(reason: String) {
        let size = IslandChrome.preparedShortTipPanelSize(
            notchWidth: viewModel.notchWidth,
            notchHeight: viewModel.notchHeight
        )
        viewModel.forcePanelSize(size, reason: reason)
        if viewModel.isExpanded {
            updateInteractiveFrame(expanded: true)
        }
        AppLog.warn("Island", "短通知布局已预备", [
            "reason": reason,
            "w": Int(size.width),
            "h": Int(size.height)
        ])
    }

    /// 「已复制」圆岛上岛前预备 Ø32：贴刘海右侧，先于换皮写入避免卡在翼/短条尺寸。
    func prepareNotchRightOrbLayout(reason: String) {
        let size = IslandChrome.preparedNotchRightOrbPanelSize()
        viewModel.forcePanelSize(size, reason: reason)
        if viewModel.isExpanded {
            updateInteractiveFrame(expanded: true)
        } else {
            updateInteractiveFrame(expanded: true)
        }
        AppLog.warn("Island", "圆岛通知布局已预备", [
            "reason": reason,
            "w": Int(size.width),
            "h": Int(size.height),
            "offsetX": Int(IslandChrome.notchRightOrbCenterOffsetX(notchWidth: viewModel.notchWidth))
        ])
    }

    /// 会议翼 tip 上岛前强制宽面板：否则可点区停在刘海/短条，右翼「进入」点穿到下层。
    func prepareMeetingWingNoticeLayout(reason: String) {
        prepareWingTipNoticeLayout(
            wingWidth: IslandChrome.preparedWingWidth,
            reason: reason,
            logLabel: "会议翼"
        )
    }

    /// 外设满岛 tip：翼宽收窄，长设备名在卡内滚动。
    func preparePeripheralWingNoticeLayout(reason: String) {
        prepareWingTipNoticeLayout(
            wingWidth: IslandChrome.preparedPeripheralWingWidth,
            reason: reason,
            logLabel: "外设翼"
        )
    }

    /// 网络 tip：翼宽略收，SSID / VPN 名在左翼滚动。
    func prepareNetworkLinkWingNoticeLayout(reason: String) {
        prepareWingTipNoticeLayout(
            wingWidth: IslandChrome.preparedNetworkLinkWingWidth,
            reason: reason,
            logLabel: "网络翼"
        )
    }

    private func prepareWingTipNoticeLayout(
        wingWidth: CGFloat,
        reason: String,
        logLabel: String
    ) {
        let notchW = max(viewModel.notchWidth, 110)
        let size = IslandChrome.preparedWingTipPanelSize(
            notchWidth: viewModel.notchWidth,
            notchHeight: viewModel.notchHeight,
            wingWidth: wingWidth
        )
        viewModel.forcePanelSize(size, reason: reason)
        if viewModel.isExpanded {
            updateInteractiveFrame(expanded: true)
        } else {
            // 尚未展开时也先写可点框，避免首击落在刘海外被 HitTest 放行。
            updateInteractiveFrame(expanded: true)
        }
        AppLog.warn("Island", "\(logLabel)通知布局已预备", [
            "reason": reason,
            "w": Int(size.width),
            "h": Int(size.height),
            "wingW": Int(wingWidth),
            "notchW": Int(notchW)
        ])
    }

    /// 取色 / OCR 结束：清按住钉住。若仍展开（如瞬时通知）只恢复按悬停逻辑穿透，不再强行收岛。
    func endExternalPointerTool(reason: String) {
        isExternalPointerToolActive = false
        isMouseDownInIsland = false
        setOCRCaptureWindowElevation(false)
        NSApp.discardEvents(
            matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp],
            before: nil
        )
        let mouse = NSEvent.mouseLocation
        let over: Bool
        if let geometry {
            over = pointerIslandHit(
                mouse: mouse,
                geometry: geometry,
                expanded: viewModel.isExpanded
            ).interactive
        } else {
            over = false
        }
        if !over {
            isPointerOverIsland = false
            setClickThrough(true, reason: "endExternalTool:\(reason)")
            if window.isKeyWindow, !viewModel.isExpanded {
                window.resignKey()
                demoteIslandInteractionIfNeeded(reason: "endExternalTool:\(reason)")
            }
        }
        AppLog.warn("Overlay", "外部指针工具结束", [
            "reason": reason,
            "overInteractive": over,
            "expanded": viewModel.isExpanded,
            "clickThrough": window.ignoresMouseEvents
        ])
    }

    func collapse(reason: String) {
        guard viewModel.isExpanded else { return }
        pointerDragHoldingExpand = false
        isMouseDownInIsland = false
        if isSettingsLivePreview, reason != "settingsPreviewEnd" {
            AppLog.debug("Island", "设置预览中，忽略收起", ["reason": reason])
            return
        }
        // 仅投放区仍命中时挡收起；指针已离开则允许 hoverEnd 收起。
        if isShelfDropTargeted, reason == "hoverEnd" {
            AppLog.debug("Island", "货架投放区命中中，忽略收起", ["targeted": true])
            return
        }
        // 常驻 tip / 专注终局：移开指针不得收岛（会议须入会；终局须保存或主动离开）。
        if reason == "hoverEnd" || reason == "pointerOverSettings",
           keepsExpandedWithoutHoverNow
        {
            let notice = IslandNoticeCenter.shared.current
            AppLog.debug("Island", "常驻展开中，忽略收起", [
                "reason": reason,
                "notice": notice?.id ?? "",
                "source": notice?.sourceTag ?? "",
                "dual": IslandNoticeCenter.shared.slots.isDual,
                "focusCompleted": FocusTimerSession.shared.keepsIslandExpandedWithoutHover
            ])
            return
        }
        // 指针离开：正在编辑则先卸焦再收；避免「点输入框瞬间误判离开」时直接 dismiss 终局。
        if reason == "hoverEnd", IslandInteractionFocus.isEditing(in: window) {
            _ = window.makeFirstResponder(nil)
            AppLog.warn("Island", "指针离开，已结束文本编辑并继续收起")
        }
        AppLog.info("Island", "收起灵动岛", [
            "reason": reason,
            "expanded": false,
            "wasKey": window.isKeyWindow,
            "key": Self.describeKeyWindow()
        ])
        // 非 hover 收起（设置关闭等）：终局不丢已入库记录，回到选时。
        if FocusTimerSession.shared.phase == .completed {
            FocusTimerSession.shared.dismissCompletion()
        }
        viewModel.collapse()
        updateInteractiveFrame(expanded: false)
        stopScrollPagingMonitors()
        scrollAccumX = 0
        // 媒体大面板非常驻：收岛即撤出分页，回到仅小岛（若仍在播放）。
        if reason != "settingsPreviewEnd",
           LiveIslandGate.shared.isOpened(LiveIslandGate.mediaID)
        {
            LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "collapse:\(reason)")
            AppLog.info("Media", "收岛已撤出媒体大面板", ["reason": reason])
        }
        // 媒体自动抢页不写「上次浏览」；收岛后拨回用户手势停留页，下次悬停仍进该页。
        if reason != "settingsPreviewEnd" {
            WidgetRuntime.shared.restoreRememberedBrowseAfterCollapse(reason: reason)
        }
        if window.isKeyWindow {
            window.resignKey()
            AppLog.debug("Island", "收起后 resignKey", ["key": Self.describeKeyWindow()])
        }
        demoteIslandInteractionIfNeeded(reason: "collapse:\(reason)")
    }

    private static func describeKeyWindow() -> String {
        guard let key = NSApp.keyWindow else { return "nil" }
        let title = key.title.isEmpty ? String(describing: type(of: key)) : key.title
        return "\(title)#\(ObjectIdentifier(key))"
    }

    // MARK: - Hover (screen-space)

    private func startHoverPolling() {
        stopHoverPolling()
        // 已在主 RunLoop：直接回调，禁止每帧 `Task { @MainActor }`（长跑会堆满调度线程）。
        let timer = Timer(timeInterval: 1.0 / 20.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.pollPointer()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        hoverTimer = timer
    }

    private func stopHoverPolling() {
        hoverTimer?.invalidate()
        hoverTimer = nil
    }

    private func pollPointer() {
        guard viewModel.isVisibleOnDisplay, !viewModel.isHiddenForFullscreen else {
            // 隐藏时仍可能占着展开窗框，必须穿透，否则挡下方点击。
            setClickThrough(true, reason: "hidden")
            return
        }
        guard let geometry else {
            setClickThrough(true, reason: "noGeometry")
            return
        }

        let mouse = NSEvent.mouseLocation

        // 取色 / OCR：整窗强制穿透，且不因悬停展开。
        if isExternalPointerToolActive {
            isPointerOverIsland = false
            setClickThrough(true, reason: "externalPointerTool")
            return
        }

        // 久坐 / 会议等常驻 tip：禁止停在收起 + 刘海可点区（右翼 +10m / 入会点穿）。
        let noticeSlots = IslandNoticeCenter.shared.slots
        let pointerOverSettings = MenuBarController.shared?.isPointerOverPresentedSettings(mouse) == true
        if IslandExpandedPanelPolicy.shouldForceStickyNoticeExpand(
            isExpanded: viewModel.isExpanded,
            keepsExpandedWithoutHover: noticeSlots.anyKeepsExpandedWithoutHover,
            settingsSessionBlocksIslandTips: blocksProgrammaticNoticeExpand,
            pointerOverSettings: pointerOverSettings,
            expandsDuringSettingsSession: noticeSlots.anyExpandsDuringSettingsSession
        ) {
            let notice = noticeSlots.current
            AppLog.warn("Island", "常驻提示未展开，强制展开", [
                "notice": notice?.id ?? "",
                "source": notice?.sourceTag ?? "",
                "dual": noticeSlots.isDual,
                "panelW": Int(viewModel.panelSize.width),
                "settingsTransient": noticeSlots.anyExpandsDuringSettingsSession
            ])
            expand(reason: "noticeSticky:\(notice?.sourceTag ?? "dual")")
        }
        // 下载常驻（含完成「打开」）优先于番茄终局：否则展开页盖住打开钮且整段点穿。
        if DownloadCompactPresence.isActive {
            ensureDownloadCompactClickable(reason: "pointerPoll")
        }
        // 专注终局：半岛待命结束后须保持全岛完成态；若被误收再强制展开。
        // 下载常驻期间禁止抢回展开（权重：下载 > 专注）。
        if FocusTimerSession.shared.keepsIslandExpandedWithoutHover,
           !viewModel.isExpanded,
           !IslandExpandedPanelPolicy.shouldBlockFocusCompletedSticky(
               downloadCompactActive: DownloadCompactPresence.isActive
           )
        {
            AppLog.warn("Island", "专注终局未展开，强制全岛完成态", [
                "phase": FocusTimerSession.shared.phase.rawValue,
                "page": WidgetRuntime.shared.activeID ?? "nil"
            ])
            WidgetRuntime.shared.revealPage(
                FocusTimerWidget.manifest.id,
                reason: "focusCompletedSticky"
            )
            expand(reason: "focusCompletedSticky")
            applyFocusTimerCompletedLayout(reason: "focusCompletedSticky")
        }
        if noticeSlots.anyKeepsExpandedWithoutHover, noticeSlots.anyUsesNotchWingChrome {
            let wingW = noticeSlots.wingTipPreparedWingWidth
            let floored = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
                current: viewModel.panelSize,
                notchWidth: geometry.notchWidth,
                notchHeight: geometry.notchHeight,
                usesNotchWingChrome: true,
                wingWidth: wingW
            )
            if floored.width - viewModel.panelSize.width > 0.5
                || floored.height - viewModel.panelSize.height > 0.5
            {
                let notice = noticeSlots.current
                AppLog.warn("Island", "常驻翼 tip 可点区过窄，抬回预备双翼宽", [
                    "notice": notice?.id ?? "",
                    "wingW": Int(wingW),
                    "peripheral": noticeSlots.anyUsesCompactPeripheralWing,
                    "fromW": Int(viewModel.panelSize.width),
                    "fromH": Int(viewModel.panelSize.height),
                    "toW": Int(floored.width),
                    "toH": Int(floored.height)
                ])
                viewModel.forcePanelSize(floored, reason: "noticeWingFloor:\(notice?.id ?? "dual")")
                updateInteractiveFrame(expanded: true)
            }
        }

        // 设置窗与展开岛常在屏幕上方重叠；命中设置窗时必须穿透，否则关闭按钮/输入会被岛吞掉。
        // 用 isSettingsPresented（非仅 session）：开窗同步标记、关窗先清标记，避免竞态假死。
        if pointerOverSettings {
            setClickThrough(true, reason: "pointerOverSettings")
            let leftIsland = isPointerOverIsland || viewModel.isExpanded
            isPointerOverIsland = false
            if isSettingsLivePreview {
                // 灵动岛设置页：钉住展开，指针回设置窗也不收。
                if !viewModel.isExpanded {
                    expand(reason: "settingsPreview")
                }
            } else if leftIsland, !isMouseDownInIsland {
                // 控制台 / 小组件设计页：设置窗与展开岛几何重叠，
                // 延迟收起的 stillOver 复查会误判「还在岛上」→ 必须立刻收起。
                // 瞬时 tip 除外：约 3s 常驻展示，指针在设置窗上也不得收掉。
                collapseWorkItem?.cancel()
                collapseWorkItem = nil
                if keepsExpandedWithoutHoverNow {
                    AppLog.debug("Island", "设置窗命中中，常驻展开保持", [
                        "notice": IslandNoticeCenter.shared.current?.id ?? "",
                        "focusCompleted": FocusTimerSession.shared.keepsIslandExpandedWithoutHover
                    ])
                } else {
                    collapse(reason: "pointerOverSettings")
                }
            }
            return
        }

        // 可点 / 保展开都以当前页可视面板为准；保展开略外扩，避免贴边抖动误收。
        let hit = pointerIslandHit(
            mouse: mouse,
            geometry: geometry,
            expanded: viewModel.isExpanded
        )
        let overInteractive = hit.interactive
        let overRetention = hit.retention
        let fileDrag = Self.isFileDragInProgress()
        // 拖文件松手边沿：未入舱则强收 + 冷却，防止大岛留着 / 回头再开。
        if wasFileDragInProgress, !fileDrag {
            handleShelfFileDragMouseUp(mouse: mouse, geometry: geometry)
        }
        wasFileDragInProgress = fileDrag
        let shelfEnabled = ControlDeckSettings.shared.isModuleEnabled("shelf")
        // 拖文件接近区与「磁吸拖放」开关无关：开/关都是刘海宽 × ≥3 刘海高。
        // 开关只控制磁吸暂存面；关闭时仍用同一接近区展开，但只走普通货架投放。
        let magnetic = ShelfSettings.shared.magneticDropCaptureEnabled
        let approachArmed = IslandExpandedPanelPolicy.isFileDragApproachEnabled(
            shelfEnabled: shelfEnabled,
            isFileDrag: fileDrag
        )
        let approach = approachArmed
            && pointerIsInShelfDropApproachZone(mouse: mouse, geometry: geometry)
        let hoverExpandSuppressed = Date() < suppressHoverExpandUntil

        // 左键从岛上按下后拖出：在松开前不收岛（翻页手势 / ScrollView / 滑条都算）。
        // 拖文件经接近区进入时也可能尚未 overRetention，须把 approach / shelf 钉住算入。
        let leftDown = NSEvent.pressedMouseButtons & (1 << 0) != 0
        if leftDown {
            if overInteractive || overRetention || approach || isShelfDropTargeted
                || pointerDragHoldingExpand || isMouseDownInIsland
            {
                if !pointerDragHoldingExpand {
                    AppLog.debug("Island", "按住拖动：钉住展开", [
                        "interactive": overInteractive,
                        "retention": overRetention,
                        "approach": approach,
                        "panelW": Int(viewModel.panelSize.width),
                        "panelH": Int(viewModel.panelSize.height)
                    ])
                }
                pointerDragHoldingExpand = true
            }
        } else if pointerDragHoldingExpand {
            pointerDragHoldingExpand = false
            AppLog.debug("Island", "按住拖动：已松开")
        }
        let dragHold = isMouseDownInIsland || pointerDragHoldingExpand
        let scrollHold = IslandExpandedPanelPolicy.shouldHoldExpandForRecentScroll(
            lastScrollAt: lastContentScrollAt
        )

        // 钉住展开：磁吸开=接近区或岛上；磁吸关=仅岛上 / 投放命中（须拖入感知区）。
        let wantShelfHold = shelfEnabled
            && (overRetention || isShelfDropTargeted || approach)
            && (fileDrag || isShelfDropTargeted)
        if isShelfFileDragPinned != wantShelfHold {
            isShelfFileDragPinned = wantShelfHold
            if wantShelfHold {
                ControlDeckSettings.shared.focusShelfForDrop()
                AppLog.warn("Island", "货架拖入：钉住展开", [
                    "interactive": overInteractive,
                    "retention": overRetention,
                    "targeted": isShelfDropTargeted,
                    "approach": approach,
                    "magnetic": magnetic,
                    "fileDrag": fileDrag
                ])
            } else {
                AppLog.warn("Island", "货架拖入：解除钉住", [
                    "interactive": overInteractive,
                    "retention": overRetention,
                    "targeted": isShelfDropTargeted,
                    "fileDrag": fileDrag,
                    "approach": approach,
                    "magnetic": magnetic
                ])
            }
        }
        // 磁吸暂存须磁吸开 + 正在拖文件。松手后 isTargeted 常滞后，
        // 若仍用 wantShelfHold（含裸 targeted）会在 dropComplete 退出后再点亮一次。
        let wantMagneticStaging = IslandExpandedPanelPolicy.isMagneticStagingEnabled(
            shelfEnabled: shelfEnabled,
            magneticEnabled: magnetic,
            isFileDrag: fileDrag
        ) && (overRetention || isShelfDropTargeted || approach)
        ShelfDropSession.shared.setActive(
            wantMagneticStaging,
            reason: wantMagneticStaging
                ? (isShelfDropTargeted ? "dropTargeted" : (approach ? "approach" : "over"))
                : (wantShelfHold ? "magneticOffOrMouseUp" : "dragEnded")
        )
        setShelfDragWindowElevation(wantShelfHold)

        // 窗体始终按展开尺寸占位；收起时刘海以外必须穿透。
        // 货架接近 / 投放命中时不穿透，否则收不到 onDrop。
        let shelfHold = isShelfFileDragPinned || isShelfDropTargeted
        let shouldIgnore = !overInteractive && !dragHold && !shelfHold
        setClickThrough(
            shouldIgnore,
            reason: shelfHold
                ? "shelfDropHold"
                : (overInteractive ? "pointerOver" : (dragHold ? "dragHold" : "pointerAway"))
        )

        if isSettingsLivePreview {
            isPointerOverIsland = overRetention
            if !viewModel.isExpanded {
                expand(reason: "settingsPreview")
            }
            return
        }

        // 拖文件进入磁吸区 / 投放区：提前展开，松手点落在面板中部，躲开顶边调度中心。
        if shelfHold {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            if !viewModel.isExpanded {
                islandExpandedForShelfFileDrag = true
                expand(reason: approach && !overRetention ? "shelfDropApproach" : "shelfDrop")
            } else if IslandExpandedPanelPolicy.isCollapsedSizedWhileExpanded(
                panel: viewModel.panelSize,
                notch: CGSize(width: viewModel.notchWidth, height: viewModel.notchHeight),
                isExpanded: true
            ) {
                // 已展开但仍是刘海尺寸：补套控制台画布（常见于暂存区切掉了 Preference 上报）。
                applyShelfDropPanelSizeIfNeeded(reason: "shelfHoldResize")
            }
            isPointerOverIsland = overRetention || isShelfDropTargeted || approach
            return
        }

        // 收起双翼 / 计时待命：panelSize 过窄时右翼落在可点区外 → 穿透 → morph 误收。
        ensureCollapsedCompactPanelSizeIfNeeded(geometry: geometry)

        // 左音乐·右计时 / 左下载·右计时：右翼只出操作钮，禁止开媒体大面板。
        // media 用 isActive（与 ContentView 双翼条件一致），勿仅靠 isVisiblyShowingCompact——
        // slots 尚未写成 .dual 时会误判成左翼，往右滑开媒体 / 收 morph。
        let focusTrailingDualVisible = IslandExpandedPanelPolicy.isFocusTrailingDualStandby(
            mediaVisible: MediaCompactPresence.isActive,
            downloadActive: DownloadCompactPresence.isActive,
            focusStandby: FocusTimerSession.shared.showsCompactStandby,
            hasNoticePayload: IslandNoticeCenter.shared.slots.hasNoticePayload
        )
        let compactPanelOnScreen = geometry.panelFrameOnScreen(
            size: viewModel.panelSize,
            horizontalOffset: currentPanelHorizontalOffset(panel: viewModel.panelSize)
        )
        let overFocusTrailingWing = IslandExpandedPanelPolicy.isPointerOverFocusTrailingWing(
            mouse: mouse,
            notchFrame: geometry.notchFrame,
            panelFrame: compactPanelOnScreen,
            focusTrailingDualVisible: focusTrailingDualVisible
        )
        // 钉住右翼 morph：与可点框同步，避免 SwiftUI onHover 贴边先丢、按钮点空。
        FocusTrailingWingHover.shared.setActive(
            overFocusTrailingWing && !viewModel.isExpanded,
            reason: overFocusTrailingWing ? "pointerOverTrailing" : "pointerAway"
        )

        // 按住拖动 / 列表纵滑宽限内：保持展开，避免滚一半指针微移就收岛。
        if dragHold || scrollHold {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            isPointerOverIsland = true
            if !viewModel.isExpanded {
                let holdReason = dragHold ? "dragHold" : "scrollHold"
                let mediaReason = dragHold ? "compactDragHold" : "compactScrollHold"
                // 右专注翼按住操作钮：勿抢媒体；左翼/刘海仍先开媒体，禁止裸 expand 落到空态。
                if !overFocusTrailingWing,
                   MediaCompactPresence.openExpandedPanel(reason: mediaReason)
                {
                    return
                }
                if overFocusTrailingWing {
                    AppLog.debug("Island", "右专注翼按住：保持待命操作钮", [
                        "reason": holdReason
                    ])
                    return
                }
                if shouldExpandForPointerInteraction(reason: holdReason) {
                    expand(reason: holdReason)
                } else {
                    AppLog.warn("Island", "按住展开已跳过：当前无面板可展示", [
                        "reason": holdReason,
                        "empty": WidgetRuntime.shared.isShowingEmpty,
                        "page": WidgetRuntime.shared.activeID ?? "nil",
                        "mediaActive": MediaCompactPresence.isActive
                    ])
                }
            }
            return
        }

        // 收起态悬停展开：默认仅刘海；播放小岛可见时左翼也算；右专注翼除外。
        // 「在岛上」与「要展开」分离：右翼 / 专注待命宽胶囊仍算在岛上，禁止误 scheduleCollapse。
        // 拖文件接近区只在 fileDrag 时由上面 shelfHold 处理。
        let notchHoverExpand = IslandExpandedPanelPolicy.shouldExpandCollapsedForPointer(
            mouse: mouse,
            notchFrame: geometry.notchFrame,
            isFileDrag: false,
            fileDragApproachContainsMouse: false,
            hoverExpandSuppressed: hoverExpandSuppressed
        )
        let wantCollapsedHoverExpand = !viewModel.isExpanded
            && IslandExpandedPanelPolicy.shouldExpandCollapsedForMediaCompact(
                notchHover: notchHoverExpand,
                pointerOverCompactPanel: overInteractive,
                mediaCompactVisible: MediaCompactPresence.isVisiblyShowingCompact,
                hoverExpandSuppressed: hoverExpandSuppressed,
                pointerOverFocusTrailingWing: overFocusTrailingWing
            )
        // 展开态跟保展开区；收起态跟可点区（含右专注翼操作钮、专注待命左右缘）。
        let pointerPresent = viewModel.isExpanded ? overRetention : overInteractive

        if pointerPresent {
            let wasPresent = isPointerOverIsland
            isPointerOverIsland = true
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            if viewModel.isExpanded {
                return
            }
            if hoverExpandSuppressed {
                AppLog.warn("Island", "拖文件松手冷却中，忽略悬停展开", [
                    "remainMs": Int(suppressHoverExpandUntil.timeIntervalSinceNow * 1000)
                ])
                return
            }
            // 仅左翼/刘海开媒体；右专注翼只保存在岛上，留给 morph 操作钮。
            if wantCollapsedHoverExpand {
                if MediaCompactPresence.openExpandedPanel(reason: "compactHover") {
                    AppLog.warn("Island", "播放小岛悬停展开媒体", [
                        "notchHover": notchHoverExpand,
                        "overWing": overInteractive,
                        "focusTrailing": overFocusTrailingWing,
                        "focusDual": focusTrailingDualVisible
                    ])
                    return
                }
                if shouldExpandForPointerInteraction(reason: "hover") {
                    expand(reason: "hover")
                } else if !wasPresent {
                    AppLog.debug("Island", "无面板上岛，忽略悬停展开", [
                        "page": WidgetRuntime.shared.activeID ?? "nil",
                        "pages": WidgetRuntime.shared.pageIDs.count,
                        "empty": WidgetRuntime.shared.isShowingEmpty,
                        "notice": IslandNoticeCenter.shared.current?.id ?? ""
                    ])
                }
            } else if overFocusTrailingWing {
                if !wasPresent {
                    AppLog.warn("Island", "右专注翼悬停：保持操作钮，不开媒体", [
                        "interactive": overInteractive,
                        "dual": focusTrailingDualVisible
                    ])
                }
            }
            return
        }

        if isPointerOverIsland == false { return }
        isPointerOverIsland = false

        if keepsExpandedWithoutHoverNow, viewModel.isExpanded {
            // 会议 tip / 专注终局：离开热区也不安排收起，岛保持全岛展开。
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
        } else {
            let retentionSize = viewModel.retentionPanelSize(
                notchWidth: geometry.notchWidth,
                notchHeight: geometry.notchHeight
            )
            AppLog.warn("Island", "指针离开保展开区，安排收起", [
                "interactive": overInteractive,
                "panelW": Int(viewModel.panelSize.width),
                "panelH": Int(viewModel.panelSize.height),
                "retentionW": Int(retentionSize.width),
                "retentionH": Int(retentionSize.height),
                "stableW": Int(viewModel.lastStableExpandedPanelSize.width),
                "stableH": Int(viewModel.lastStableExpandedPanelSize.height),
                "notchW": Int(geometry.notchWidth),
                "notchH": Int(geometry.notchHeight),
                "page": WidgetRuntime.shared.activeID ?? "nil",
                "controlDeck": WidgetRuntime.shared.isControlDeckPage
            ])
            scheduleCollapse()
        }
    }

    /// 控制台 `AlwaysVisibleScrollView` / 纵滑滚轮：刷新保展开宽限。
    func noteContentScrollActivity(reason: String) {
        lastContentScrollAt = Date()
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        if viewModel.isExpanded {
            isPointerOverIsland = true
        }
        AppLog.debug("Island", "内容滚动：保展开", [
            "reason": reason,
            "expanded": viewModel.isExpanded,
            "graceMs": Int(IslandExpandedPanelPolicy.contentScrollHoldGrace * 1000)
        ])
    }

    /// 货架 SwiftUI drop 命中变化：命中期间同样钉住展开。
    func setShelfDropTargeted(_ targeted: Bool) {
        guard isShelfDropTargeted != targeted else { return }
        isShelfDropTargeted = targeted
        let magnetic = ShelfSettings.shared.magneticDropCaptureEnabled
        let fileDrag = Self.isFileDragInProgress()
        AppLog.warn("Island", "货架投放区命中", [
            "targeted": targeted,
            "magnetic": magnetic,
            "fileDrag": fileDrag
        ])
        if targeted {
            isShelfFileDragPinned = true
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            ControlDeckSettings.shared.focusShelfForDrop()
            // 磁吸暂存仅磁吸 + 仍在拖文件；裸 targeted（松手滞后）不得再点亮。
            if magnetic, fileDrag {
                ShelfDropSession.shared.setActive(true, reason: "dropTargeted")
            } else if !fileDrag {
                ShelfDropSession.shared.setActive(false, reason: "targetedWithoutFileDrag")
            } else {
                ShelfDropSession.shared.setActive(false, reason: "magneticOffDropTargeted")
            }
            if !viewModel.isExpanded {
                islandExpandedForShelfFileDrag = true
                expand(reason: "shelfDropTargeted")
            }
            setClickThrough(false, reason: "shelfDropTargeted")
        } else if !isShelfFileDragPinned {
            ShelfDropSession.shared.setActive(false, reason: "dropUntargeted")
        }
    }

    /// 投放完成：清钉住 / 命中，避免异步 ingest 结束后 SwiftUI targeted 残影再次吸住。
    func noteShelfDropFinished(reason: String) {
        let wasTargeted = isShelfDropTargeted
        let wasPinned = isShelfFileDragPinned
        isShelfDropTargeted = false
        isShelfFileDragPinned = false
        if reason == "dropComplete" || reason == "airDropComplete" {
            islandExpandedForShelfFileDrag = false
        }
        setShelfDragWindowElevation(false)
        AppLog.warn("Island", "货架投放结束，清除钉住", [
            "reason": reason,
            "wasTargeted": wasTargeted,
            "wasPinned": wasPinned
        ])
    }

    /// 拖文件左键松开：清双舱钉住；仅当指针已离开展开大面板才强收（大岛内松手须留着）。
    private func handleShelfFileDragMouseUp(mouse: NSPoint, geometry: NotchGeometry) {
        let hadExpand = islandExpandedForShelfFileDrag
            || isShelfFileDragPinned
            || ShelfDropSession.shared.isActive
        let dropDone = ShelfDropSession.shared.dropCompletedRecently()
        // 展开态保展开跟大面板走，禁止用「是否在刘海」决定强收——否则下半截一松手就收。
        let inExpandedRetention = pointerIslandHit(
            mouse: mouse,
            geometry: geometry,
            expanded: true
        ).retention
        let forceCollapse = IslandExpandedPanelPolicy.shouldForceCollapseAfterShelfFileDragMouseUp(
            hadShelfFileDragExpand: hadExpand,
            dropCompletedRecently: dropDone,
            isExpanded: viewModel.isExpanded,
            pointerInExpandedRetention: inExpandedRetention
        )

        ShelfDropSession.shared.endAfterDrop(reason: dropDone ? "fileDragMouseUpAfterDrop" : "fileDragCanceled")
        noteShelfDropFinished(reason: dropDone ? "fileDragMouseUpAfterDrop" : "fileDragCanceled")
        islandExpandedForShelfFileDrag = false

        // 未入舱且已离开大岛：冷却挡住普通悬停立刻再开。仍在大岛上则保持 isPointerOverIsland。
        if !dropDone, hadExpand {
            suppressHoverExpandUntil = Date().addingTimeInterval(
                IslandExpandedPanelPolicy.postFileDragHoverSuppress
            )
            if forceCollapse {
                isPointerOverIsland = false
            } else if inExpandedRetention {
                isPointerOverIsland = true
            }
            AppLog.warn("Island", "拖文件未入舱松手", [
                "suppressMs": Int(IslandExpandedPanelPolicy.postFileDragHoverSuppress * 1000),
                "forceCollapse": forceCollapse,
                "inExpandedRetention": inExpandedRetention,
                "panelW": Int(viewModel.panelSize.width),
                "panelH": Int(viewModel.panelSize.height)
            ])
        }

        if forceCollapse {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            collapse(reason: "fileDragCanceled")
        }
    }

    /// 拖放剪贴板 changeCount 基线：松手后类型常残留，不能只靠 `types.contains(.fileURL)`。
    private static var dragPasteboardBaselineChangeCount = NSPasteboard(name: .drag).changeCount

    /// 正在拖文件：左键按下，且拖放剪贴板相对基线有变更，并带 fileURL。
    private static func isFileDragInProgress() -> Bool {
        let drag = NSPasteboard(name: .drag)
        let leftDown = NSEvent.pressedMouseButtons & (1 << 0) != 0
        if !leftDown {
            dragPasteboardBaselineChangeCount = drag.changeCount
            return false
        }
        guard drag.changeCount != dragPasteboardBaselineChangeCount else { return false }
        guard let types = drag.types, !types.isEmpty else { return false }
        return types.contains(.fileURL)
            || types.contains(NSPasteboard.PasteboardType("public.file-url"))
    }

    /// 拖文件磁吸区：刘海外扩一圈（仅 fileDrag 路径调用）。
    /// 普通鼠标移入不得用此区——收起态悬停展开只认刘海。
    private func pointerIsInShelfDropApproachZone(mouse: NSPoint, geometry: NotchGeometry) -> Bool {
        IslandExpandedPanelPolicy.fileDragApproachFrame(
            notchFrame: geometry.notchFrame
        ).contains(mouse)
    }

    private func setShelfDragWindowElevation(_ elevated: Bool) {
        guard isShelfDragElevated != elevated else { return }
        // 设置展示中禁止抬层，否则盖住设置红灯。
        if elevated, MenuBarController.shared?.isSettingsPresented == true {
            AppLog.warn("Island", "设置展示中跳过货架抬层")
            return
        }
        isShelfDragElevated = elevated
        if elevated {
            // 抬到弹出菜单级，仍低于系统拖影；提高相对其它浮层的投放命中机会。
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.popUpMenuWindow)) + 1)
            window.orderFrontRegardless()
            AppLog.debug("Island", "货架拖入：抬高窗口层级")
        } else if isOCRCaptureElevated {
            // OCR 仍在：保持高于遮罩，勿掉回 resting。
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)) + 1)
            AppLog.debug("Island", "货架拖入结束：仍保持 OCR 抬高层级")
        } else {
            window.level = islandRestingLevel
            AppLog.debug("Island", "货架拖入：恢复窗口层级")
        }
    }

    private func setOCRCaptureWindowElevation(_ elevated: Bool) {
        guard isOCRCaptureElevated != elevated else { return }
        if elevated, MenuBarController.shared?.isSettingsPresented == true {
            AppLog.warn("Island", "设置展示中跳过 OCR 抬层")
            return
        }
        isOCRCaptureElevated = elevated
        if elevated {
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)) + 1)
            window.orderFrontRegardless()
            AppLog.warn("Island", "OCR 框选：岛窗抬到遮罩之上", [
                "level": window.level.rawValue
            ])
        } else if isShelfDragElevated {
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.popUpMenuWindow)) + 1)
            AppLog.debug("Island", "OCR 结束：仍保持货架拖入层级")
        } else {
            window.level = islandRestingLevel
            AppLog.warn("Island", "OCR 框选：岛窗恢复 resting 层级")
        }
    }

    /// `true` = 整窗点击穿透到下层 App；悬停进入可交互区后再关闭穿透。
    private func setClickThrough(_ enabled: Bool, reason: String) {
        guard window.ignoresMouseEvents != enabled else { return }
        window.ignoresMouseEvents = enabled
        // 关穿透：只收鼠标，禁止 activate（会议 tip 贴顶时指针常扫过，一悬停就抢前台）。
        // 开穿透：立刻 resignKey + 降 accessory，否则常驻展开会把键盘粘在 Ridge 上。
        if enabled, IslandFocusPolicy.shouldResignKeyWhenEnablingClickThrough {
            releaseIslandKeyboardFocusIfNeeded(reason: "clickThroughOn:\(reason)")
        } else if !enabled, IslandFocusPolicy.shouldActivateAppWhenDisablingClickThrough {
            ensureIslandInteractionReady(reason: "clickThroughOff:\(reason)")
        } else if !enabled {
            AppLog.debug("Overlay", "关闭穿透但不抢前台", [
                "reason": reason,
                "expanded": viewModel.isExpanded,
                "key": window.isKeyWindow,
                "appActive": NSApp.isActive
            ])
        }
        let meetingTip = IslandNoticeCenter.shared.slots.anyUsesNotchWingChrome
        // 会议 tip 穿透切换必须落盘：按钮点穿多半是可点区过窄 + 仍穿透。
        if meetingTip || WidgetRuntime.shared.isControlDeckPage {
            AppLog.warn("Overlay", enabled ? "开启点击穿透" : "关闭点击穿透", [
                "reason": reason,
                "expanded": viewModel.isExpanded,
                "meetingTip": meetingTip,
                "panelW": Int(viewModel.panelSize.width),
                "panelH": Int(viewModel.panelSize.height),
                "islandKey": window.isKeyWindow,
                "appActive": NSApp.isActive
            ])
        } else {
            AppLog.debug("Overlay", enabled ? "开启点击穿透" : "关闭点击穿透", [
                "reason": reason,
                "expanded": viewModel.isExpanded,
                "islandKey": window.isKeyWindow,
                "appActive": NSApp.isActive
            ])
        }
    }

    /// 文本输入等少数路径才升 regular + activate；悬停 / 普通点击禁止走这里。
    private func ensureIslandInteractionReady(reason: String) {
        if isSettingsSessionActive {
            AppLog.debug("Overlay", "设置会话中跳过岛激活", [
                "reason": reason,
                "appActive": NSApp.isActive,
                "key": Self.describeKeyWindow()
            ])
            return
        }
        if isExternalPointerToolActive {
            AppLog.warn("Overlay", "外部指针工具中跳过岛激活", [
                "reason": reason
            ])
            return
        }
        IslandInteractionFocus.prepare(window: window, reason: "islandReady:\(reason)")
    }

    /// 指针离开可点区 / 收起：交还 key，避免其它 App 点不进输入框。
    private func releaseIslandKeyboardFocusIfNeeded(reason: String) {
        if isSettingsSessionActive { return }
        if MenuBarController.shared?.settingsWindow != nil { return }
        if IslandInteractionFocus.isEditing(in: window) {
            _ = window.makeFirstResponder(nil)
            AppLog.warn("Overlay", "穿透前结束岛内编辑", ["reason": reason])
        }
        if window.isKeyWindow {
            window.resignKey()
            AppLog.info("Overlay", "已 resignKey 交还键盘", [
                "reason": reason,
                "key": Self.describeKeyWindow(),
                "appActive": NSApp.isActive
            ])
        }
        demoteIslandInteractionIfNeeded(reason: reason)
    }

    /// 收起后若设置窗 / 引导窗未开，降回 accessory，避免常驻 Dock。
    private func demoteIslandInteractionIfNeeded(reason: String) {
        if isSettingsSessionActive { return }
        if MenuBarController.shared?.settingsWindow != nil { return }
        // 引导进行中保持 regular：否则一降 accessory，引导窗立刻被其它 App 盖住。
        if OnboardingController.shared.isPresenting { return }
        guard NSApp.activationPolicy() == .regular else { return }
        NSApp.setActivationPolicy(.accessory)
        AppLog.info("Overlay", "降回 accessory", [
            "reason": reason,
            "appActive": NSApp.isActive
        ])
    }

    private struct IslandPointerHit {
        /// 当前页可视面板（含刘海）：决定是否接收点击。
        let interactive: Bool
        /// 可视面板略外扩：决定是否保持展开；离开后应收岛。
        let retention: Bool
    }

    /// 可点：收起态可见小岛 ∪ 刘海（播放两翼仍可点）；展开态跟大面板。
    /// 悬停识别 / 保展开：收起态仅刘海；展开态大面板外扩；拖文件接近区另算。
    private func pointerIslandHit(
        mouse: NSPoint,
        geometry: NotchGeometry,
        expanded: Bool
    ) -> IslandPointerHit {
        // 保展开用「稳定大面板」尺寸，避免 Preference 误缩成刘海后下半截一移就收。
        let retentionSize = viewModel.retentionPanelSize(
            notchWidth: geometry.notchWidth,
            notchHeight: geometry.notchHeight
        )
        // 翼 tip（通知或专注终局）：可点区至少预备双翼宽，避免右翼控件点穿。
        let noticeSlots = IslandNoticeCenter.shared.slots
        let focusCompletedWing = WidgetRuntime.shared.activeID == FocusTimerWidget.manifest.id
            && FocusTimerSession.shared.phase == .completed
        let interactivePanel = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
            current: viewModel.panelSize,
            notchWidth: geometry.notchWidth,
            notchHeight: geometry.notchHeight,
            usesNotchWingChrome: noticeSlots.anyUsesNotchWingChrome || focusCompletedWing,
            wingWidth: focusCompletedWing
                ? FocusTimerContentSize.completedWingWidth
                : noticeSlots.wingTipPreparedWingWidth,
            focusCompletedFlush: focusCompletedWing
        )
        let panelOffsetX = currentPanelHorizontalOffset(panel: interactivePanel)
        let retentionOffsetX = currentPanelHorizontalOffset(panel: retentionSize)
        var pageBody = geometry.panelFrameOnScreen(size: interactivePanel, horizontalOffset: panelOffsetX)
        var retentionBody = geometry.panelFrameOnScreen(size: retentionSize, horizontalOffset: retentionOffsetX)
        if retentionSize != viewModel.panelSize, expanded {
            AppLog.warn("Island", "保展开改用稳定面板尺寸", [
                "panelW": Int(viewModel.panelSize.width),
                "panelH": Int(viewModel.panelSize.height),
                "stableW": Int(retentionSize.width),
                "stableH": Int(retentionSize.height)
            ])
        }
        // 刚从控制台翻到矮页：短暂并入大热区，避免指针还在原下半截被当成离开。
        if expanded, let boost = hoverLayoutBoost, Date() < hoverLayoutBoostUntil {
            let width = CGFloat(IslandSettings.shared.expandedWidth)
            let boostFrame = geometry.expandedFrameOnScreen(width: width, layout: boost)
            pageBody = pageBody.union(boostFrame)
            retentionBody = retentionBody.union(boostFrame)
        } else if hoverLayoutBoost != nil {
            hoverLayoutBoost = nil
        }

        let retentionFrame = IslandExpandedPanelPolicy.retentionFrame(
            notchFrame: geometry.notchFrame,
            panelFrame: retentionBody,
            expanded: expanded
        )
        // 收起态可点区须含可见小岛两翼并外扩；过紧时右计时翼 morph 会因穿透误收。
        // 展开态保展开见 retention；可点仍跟面板略外扩。
        let interactiveFrame: CGRect = {
            if expanded {
                return pageBody
                    .insetBy(dx: -2, dy: -2)
                    .union(IslandExpandedPanelPolicy.hoverExpandFrame(notchFrame: geometry.notchFrame))
            }
            return IslandExpandedPanelPolicy.collapsedInteractiveFrame(
                panelFrame: pageBody,
                notchFrame: geometry.notchFrame
            )
        }()

        return IslandPointerHit(
            interactive: interactiveFrame.contains(mouse),
            retention: retentionFrame.contains(mouse)
        )
    }

    private func pointerIsOverIsland(
        mouse: NSPoint,
        geometry: NotchGeometry,
        expanded: Bool
    ) -> Bool {
        pointerIslandHit(mouse: mouse, geometry: geometry, expanded: expanded).retention
    }

    private func scheduleCollapse() {
        collapseWorkItem?.cancel()
        // 刚翻页时高度会变，给指针一点时间落在新面板上，避免误收；整体偏短，收岛更跟手。
        let delay: TimeInterval = Date().timeIntervalSince(lastPageSwipeAt) < 0.45 ? 0.22 : 0.10
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            // 会议等常驻提示：宽限到期也不收。
            if self.keepsExpandedWithoutHoverNow {
                AppLog.debug("Island", "收起前复查：常驻展开，取消收起", [
                    "notice": IslandNoticeCenter.shared.current?.id ?? "",
                    "dual": IslandNoticeCenter.shared.slots.isDual,
                    "focusCompleted": FocusTimerSession.shared.keepsIslandExpandedWithoutHover
                ])
                return
            }
            // 收起前再确认一次，避免边缘抖动。
            guard let geometry else {
                self.collapse(reason: "hoverEnd")
                return
            }
            let mouse = NSEvent.mouseLocation
            // 设置窗盖住岛展开区时，不算「还在岛上」（否则设计页永远收不起来）。
            if self.isPointerOverSettingsWindow(mouse), !self.isSettingsLivePreview {
                self.isPointerOverIsland = false
                AppLog.info("Island", "收起前复查：指针在设置窗", ["reason": "hoverEnd"])
                self.collapse(reason: "hoverEnd")
                return
            }
            let hit = self.pointerIslandHit(
                mouse: mouse,
                geometry: geometry,
                expanded: true
            )
            if hit.retention {
                self.isPointerOverIsland = true
                AppLog.debug("Island", "收起前复查：仍在保展开区，取消收起", [
                    "interactive": hit.interactive
                ])
                return
            }
            // 编辑中也收：collapse(hoverEnd) 会先卸焦再收起；勿在此挡收，否则移出岛外岛不消失。
            // 复查时若仍按住左键，视为拖动未结束，不收。
            if NSEvent.pressedMouseButtons & (1 << 0) != 0 {
                self.pointerDragHoldingExpand = true
                self.isPointerOverIsland = true
                AppLog.warn("Island", "收起前复查：仍在拖动，取消收起", [
                    "panelW": Int(self.viewModel.panelSize.width),
                    "panelH": Int(self.viewModel.panelSize.height)
                ])
                return
            }
            if IslandExpandedPanelPolicy.shouldHoldExpandForRecentScroll(
                lastScrollAt: self.lastContentScrollAt
            ) {
                self.isPointerOverIsland = true
                AppLog.warn("Island", "收起前复查：内容滚动宽限内，取消收起", [
                    "panelW": Int(self.viewModel.panelSize.width),
                    "panelH": Int(self.viewModel.panelSize.height)
                ])
                return
            }
            AppLog.warn("Island", "收起前复查：已离开保展开区", [
                "interactive": hit.interactive,
                "panelW": Int(self.viewModel.panelSize.width),
                "panelH": Int(self.viewModel.panelSize.height),
                "notchW": Int(geometry.notchWidth),
                "notchH": Int(geometry.notchHeight),
                "editing": IslandInteractionFocus.isEditing(in: self.window)
            ])
            self.collapse(reason: "hoverEnd")
        }
        collapseWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func isPointerOverSettingsWindow(_ mouse: NSPoint) -> Bool {
        MenuBarController.shared?.isPointerOverPresentedSettings(mouse) == true
    }

    private static func expandedLayout(for runtime: WidgetRuntime) -> NotchGeometry.ExpandedLayout {
        if runtime.isControlDeckPage {
            if isBatteryControlDeckPage(runtime) {
                return NotchGeometry.controlDeckBatteryLayout(
                    deviceCount: BatterySession.shared.devices.count
                )
            }
            return .controlDeck
        }
        if runtime.isTransientNoticePage { return .notice }
        if runtime.isComboPage { return .combo }
        if runtime.activeID == FocusTimerWidget.manifest.id { return .focusTimer }
        return .standard
    }

    private static func isBatteryControlDeckPage(_ runtime: WidgetRuntime) -> Bool {
        if let id = runtime.activeID,
           ControlDeckSettings.Pane.from(pageID: id) == .battery
        {
            return true
        }
        return runtime.isControlDeckPage && ControlDeckSettings.shared.activePane == .battery
    }

    // MARK: - Layout

    private func installContent() {
        let root = IslandContentView(
            viewModel: viewModel,
            settings: settings,
            runtime: WidgetRuntime.shared
        )
        let hosting = IslandHostingView(rootView: root)
        hosting.translatesAutoresizingMaskIntoConstraints = true
        hosting.appearance = NSAppearance(named: .darkAqua)
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = NSColor.clear.cgColor
        hosting.onHorizontalPageSwipe = { [weak self] offset in
            self?.commitPageSwipe(offset: offset, source: "hostingScroll")
        }
        hostingView = hosting
        AppLog.info("Island", "Hosting 安全区已清零，贴顶进刘海", [
            "safeAreaTop": Int(hosting.safeAreaInsets.top)
        ])

        hitTestView.wantsLayer = true
        hitTestView.layer?.backgroundColor = NSColor.clear.cgColor
        hitTestView.addSubview(hosting)

        // SwiftUI DragGesture 在 nonactivating Panel 上不可靠；用 AppKit 平移识别拖拽翻页。
        // 不可 delaysPrimaryMouseButtonEvents：否则会吞掉混音台按钮的 mouseDown。
        let pan = HorizontalPagePanRecognizer(target: self, action: #selector(handlePagePan(_:)))
        pan.delaysPrimaryMouseButtonEvents = false
        hitTestView.addGestureRecognizer(pan)
        pagePanRecognizer = pan
        updatePagePanEnabled()

        window.contentView = hitTestView
        // 主题框层偶发带灰底，清掉后纯黑 fill 才贴得上刘海。
        if let frameView = hitTestView.superview {
            frameView.wantsLayer = true
            frameView.layer?.backgroundColor = NSColor.clear.cgColor
        }
        AppLog.info("Island", "已安装岛内容与 device 纯黑底", [
            "theme": settings.theme.rawValue,
            "appearance": "darkAqua",
            "fill": "deviceRGB"
        ])
    }

    /// 多页时可横滑翻页（含多个控制台模块页）；单页 / 瞬时通知页关掉，避免抢按钮或滑走提示。
    private func updatePagePanEnabled() {
        let runtime = WidgetRuntime.shared
        let multi = runtime.pageIDs.count > 1 && !runtime.isTransientNoticePage
        pagePanRecognizer?.isEnabled = multi
        if runtime.isTransientNoticePage {
            AppLog.debug("Overlay", "瞬时通知页已禁用翻页手势")
        }
    }

    // MARK: - 分页手势（触控板 / 拖拽）

    private func startScrollPagingMonitors() {
        stopScrollPagingMonitors()
        scrollAccumX = 0

        scrollLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            guard let self else { return event }
            if self.handleScrollPaging(event) {
                // 吃掉横滑，避免再派给下层或重复进 hosting。
                return nil
            }
            return event
        }

        // 前台是别的 App 时，滚轮常不进本进程；全局监视仍能看到（无需改事件）。
        scrollGlobalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            self?.handleScrollPaging(event)
        }
        AppLog.debug("Overlay", "已启动触控板横滑监视", ["expanded": true])
    }

    private func stopScrollPagingMonitors() {
        if let scrollLocalMonitor {
            NSEvent.removeMonitor(scrollLocalMonitor)
            self.scrollLocalMonitor = nil
        }
        if let scrollGlobalMonitor {
            NSEvent.removeMonitor(scrollGlobalMonitor)
            self.scrollGlobalMonitor = nil
        }
    }

    /// 处理触控板 / 鼠标滚轮横滑。返回 `true` 表示已作为翻页消费。
    @discardableResult
    private func handleScrollPaging(_ event: NSEvent) -> Bool {
        guard viewModel.isExpanded else { return false }
        // 瞬时通知不是正规分页内容，禁止横滑切走。
        if WidgetRuntime.shared.isTransientNoticePage {
            scrollAccumX = 0
            return false
        }
        guard let geometry else { return false }
        guard pointerIsOverIsland(
            mouse: NSEvent.mouseLocation,
            geometry: geometry,
            expanded: true
        ) else {
            scrollAccumX = 0
            return false
        }

        // 忽略惯性阶段，避免一次轻扫翻多页。
        if event.momentumPhase != [] && event.momentumPhase != .began {
            scrollAccumX = 0
            return false
        }

        let dx: CGFloat
        let dy: CGFloat
        if event.hasPreciseScrollingDeltas {
            dx = event.scrollingDeltaX
            dy = event.scrollingDeltaY
        } else {
            dx = event.deltaX
            dy = event.deltaY
        }

        // 控制台（电量 / 货架 / 混音）需要纵向滚动：纵滑放行给 AlwaysVisibleScrollView；
        // 仅横滑主导时才翻页。以前整页 return false 导致电量页左右滑失效。
        guard abs(dx) > abs(dy), abs(dx) > 0.05 else {
            if abs(dy) > 0.05 {
                noteContentScrollActivity(reason: "verticalWheel")
            }
            if event.phase == .ended || event.phase == .cancelled {
                scrollAccumX = 0
            }
            return false
        }

        scrollAccumX += dx
        AppLog.debug("Overlay", "触控板横滑累加", [
            "dx": dx,
            "accum": scrollAccumX,
            "phase": event.phase.rawValue,
            "controlDeck": WidgetRuntime.shared.isControlDeckPage
        ])

        if scrollAccumX <= -10 {
            commitPageSwipe(offset: 1, source: "trackpad")
            scrollAccumX = 0
            return true
        }
        if scrollAccumX >= 10 {
            commitPageSwipe(offset: -1, source: "trackpad")
            scrollAccumX = 0
            return true
        }

        if event.phase == .ended || event.phase == .cancelled {
            scrollAccumX = 0
        }
        return true
    }

    private func commitPageSwipe(offset: Int, source: String) {
        guard viewModel.isExpanded else { return }
        if WidgetRuntime.shared.isTransientNoticePage {
            AppLog.debug("Overlay", "瞬时通知页禁止翻页", ["source": source])
            return
        }
        // 防抖：local + hosting / global 可能短时间重复触发。
        let now = Date()
        guard now.timeIntervalSince(lastPageSwipeAt) > 0.28 else {
            AppLog.debug("Overlay", "翻页防抖忽略", ["source": source, "offset": offset])
            return
        }
        lastPageSwipeAt = now
        let pages = WidgetRuntime.shared.pageIDs.count
        AppLog.info("Overlay", "翻页手势", [
            "source": source,
            "offset": offset,
            "pages": pages
        ])
        guard pages >= 2 else {
            AppLog.warn("Overlay", "可切换页不足，无法翻页", ["pages": pages])
            return
        }
        let wasControlDeck = WidgetRuntime.shared.isControlDeckPage
        // 翻页瞬间高度会变，先取消待收起，避免「还在下半截」被当成离开。
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
        isPointerOverIsland = true
        viewModel.allowPanelShrink(for: 0.7, reason: "pageSwipe")
        WidgetRuntime.shared.selectPage(offset: offset)
        let nowControlDeck = WidgetRuntime.shared.isControlDeckPage
        if wasControlDeck, !nowControlDeck {
            hoverLayoutBoost = .controlDeck
            hoverLayoutBoostUntil = Date().addingTimeInterval(0.55)
            AppLog.debug("Island", "翻离控制台，短暂保留大热区", ["seconds": 0.55])
        } else {
            hoverLayoutBoost = nil
        }
        updateInteractiveFrame(expanded: true)
        AppLog.debug("Island", "翻页后悬停热区", [
            "pageLayout": "\(Self.expandedLayout(for: WidgetRuntime.shared))",
            "page": WidgetRuntime.shared.activeID ?? "nil",
            "boost": hoverLayoutBoost != nil,
            "retention": "pagePadded"
        ])
    }

    @objc private func handlePagePan(_ gr: NSPanGestureRecognizer) {
        switch gr.state {
        case .began:
            // 仅在确认为横向拖拽后才钉住不穿透；纯点击不会进 began（见 HorizontalPagePanRecognizer）。
            isMouseDownInIsland = true
            setClickThrough(false, reason: "panBegan")
            AppLog.debug("Overlay", "横向拖拽翻页开始")
        case .ended, .cancelled, .failed:
            defer {
                isMouseDownInIsland = false
                gr.setTranslation(.zero, in: hitTestView)
            }
            guard viewModel.isExpanded, gr.state == .ended else { return }
            let dx = gr.translation(in: hitTestView).x
            if dx <= -28 {
                AppLog.debug("Overlay", "鼠标拖拽翻页", ["offset": 1, "dx": dx])
                commitPageSwipe(offset: 1, source: "pan")
            } else if dx >= 28 {
                AppLog.debug("Overlay", "鼠标拖拽翻页", ["offset": -1, "dx": dx])
                commitPageSwipe(offset: -1, source: "pan")
            }
        default:
            break
        }
    }

    private func relayout(reason: String) {
        let capsuleEnabled = settings.capsuleOnExternalDisplay
        guard let preferred = NotchGeometryResolver.preferred(capsuleOnExternal: capsuleEnabled) else {
            geometry = nil
            targetScreen = nil
            viewModel.isVisibleOnDisplay = false
            viewModel.usesCapsulePresentation = false
            window.orderOut(nil)
            AppLog.warn("Island", "无可用屏几何，岛窗口已隐藏（可走菜单栏）", [
                "reason": reason,
                "capsuleSetting": capsuleEnabled
            ])
            return
        }

        targetScreen = preferred.0
        geometry = preferred.1
        viewModel.notchHeight = preferred.1.notchHeight
        viewModel.notchWidth = preferred.1.notchWidth
        viewModel.usesCapsulePresentation = preferred.1.isCapsulePresentation
        viewModel.isVisibleOnDisplay = true
        viewModel.maxExpandedWidth = preferred.1.maxExpandedWidth
        if !viewModel.isExpanded {
            viewModel.panelSize = preferred.1.compactSize
        }
        AppLog.info("Notch", preferred.1.isCapsulePresentation ? "对齐外接胶囊" : "对齐刘海", [
            "reason": reason,
            "display": Int(preferred.1.screenID),
            "capsule": preferred.1.isCapsulePresentation,
            "topGap": preferred.1.topGap,
            "notchW": preferred.1.notchWidth,
            "notchH": preferred.1.notchHeight,
            "panelW": viewModel.panelSize.width,
            "panelH": viewModel.panelSize.height,
            "windowW": preferred.1.windowSize.width
        ])
        // 窗口固定最大宽占位；面板由内容测量撑开，在窗内居中。
        applyWindowFrame(animated: false)
        updateVisibility()
    }

    private func handleAppearanceChange(_ appearance: IslandAppearance) {
        AppLog.info("Island", appearance == .expanded ? "切换到展开态" : "切换到常驻态", [
            "expanded": appearance == .expanded
        ])
        // 以 sink 收到的 appearance 为准，避免与 viewModel 时序错位时热区停在刘海尺寸。
        updateInteractiveFrame(expanded: appearance == .expanded)
        // 仅展开时震动；收起保持安静。节流：互殴连震时触控板会抖个不停。
        if appearance == .expanded {
            let now = Date()
            if now.timeIntervalSince(lastExpandHapticAt) < 0.4 {
                AppLog.debug("Island", "展开触感节流，跳过", [
                    "sinceMs": Int(now.timeIntervalSince(lastExpandHapticAt) * 1000)
                ])
                return
            }
            lastExpandHapticAt = now
            IslandHaptics.play(settings.hapticIntensity)
        }
    }

    private func applyWindowFrame(animated: Bool) {
        guard let geometry else { return }
        _ = animated // 窗体尺寸不跟宽度做 AppKit 动画，避免与 SwiftUI 面板抢裁切。
        viewModel.maxExpandedWidth = geometry.maxExpandedWidth
        // 窗口始终按最大占位；可见面板宽高由内容测量写入 viewModel.panelSize。
        let frame = geometry.windowFrameOnScreen()
        window.setFrame(frame, display: true)
        hostingView?.frame = hitTestView.bounds
        updateInteractiveFrame()
        AppLog.debug("Island", "窗口占位已更新", [
            "windowW": frame.width,
            "windowH": frame.height,
            "panelW": viewModel.panelSize.width,
            "panelH": viewModel.panelSize.height
        ])

        if viewModel.isVisibleOnDisplay && !viewModel.isHiddenForFullscreen {
            window.orderFrontRegardless()
        }
    }

    private func updateInteractiveFrame(expanded: Bool? = nil) {
        guard let geometry else { return }
        let windowFrame = window.frame
        let isExpanded = expanded ?? viewModel.isExpanded
        // 展开 / 收起 / 待命一律以内容（或收起几何）写入的 panelSize 为准；
        // 翼 tip（通知 / 专注终局）额外抬到预备双翼宽，保证右翼控件落在 HitTest 内。
        let noticeSlots = IslandNoticeCenter.shared.slots
        let focusCompletedWing = WidgetRuntime.shared.activeID == FocusTimerWidget.manifest.id
            && FocusTimerSession.shared.phase == .completed
        let panel = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
            current: viewModel.panelSize,
            notchWidth: geometry.notchWidth,
            notchHeight: geometry.notchHeight,
            usesNotchWingChrome: noticeSlots.anyUsesNotchWingChrome || focusCompletedWing,
            wingWidth: focusCompletedWing
                ? FocusTimerContentSize.completedWingWidth
                : noticeSlots.wingTipPreparedWingWidth,
            focusCompletedFlush: focusCompletedWing
        )
        let offsetX = currentPanelHorizontalOffset(panel: panel)
        // 面板在窗内水平居中（圆岛再加右偏）、贴顶（AppKit 原点左下）。
        // 收起态外扩：右计时翼 / 停止钮加大热区时仍落在 hitTest 内，禁止贴边穿透掐 hover。
        let padX = isExpanded ? 0 : IslandExpandedPanelPolicy.collapsedInteractivePadX
        let padY = isExpanded ? 0 : IslandExpandedPanelPolicy.collapsedInteractivePadY
        let interactive = CGRect(
            x: (windowFrame.width - panel.width) / 2 + offsetX - padX,
            y: windowFrame.height - panel.height - padY,
            width: panel.width + padX * 2,
            height: panel.height + padY * 2
        )
        hitTestView.interactiveFrame = interactive
        window.interactiveFrameInWindow = interactive
        let fields: [String: Any] = [
            "expanded": isExpanded,
            "vmExpanded": viewModel.isExpanded,
            "x": Int(interactive.origin.x),
            "y": Int(interactive.origin.y),
            "w": Int(interactive.width),
            "h": Int(interactive.height),
            "offsetX": Int(offsetX),
            "clickThrough": window.ignoresMouseEvents,
            "controlDeck": WidgetRuntime.shared.isControlDeckPage
        ]
        if WidgetRuntime.shared.isControlDeckPage || isExpanded {
            AppLog.info("Overlay", "可点区域已更新", fields)
        } else {
            AppLog.debug("Overlay", "可点区域已更新", fields)
        }
    }

    /// 收起态双翼 / 仅计时：可点区不得窄于可见待命，否则右翼 morph 贴边误收。
    private func ensureCollapsedCompactPanelSizeIfNeeded(geometry: NotchGeometry) {
        guard !viewModel.isExpanded else { return }
        let slots = IslandNoticeCenter.shared.slots
        let mediaFocusDual = MediaCompactPresence.isActive
            && FocusTimerSession.shared.showsCompactStandby
            && !DownloadCompactPresence.isActive
            && !slots.hasNoticePayload
        let downloadFocusDual = DownloadCompactPresence.isActive
            && FocusTimerSession.shared.showsCompactStandby
            && !MediaCompactPresence.isActive
            && !slots.hasNoticePayload
        let size: CGSize
        let reason: String
        // 音乐+计时 / 下载+计时：即使 slots 尚未写成 .dual，也按双翼地板抬宽，避免右翼落在可点区外。
        if case .dual = slots.resolvedLayout {
            size = IslandChrome.preparedDualFlushPanelSize(
                notchWidth: geometry.notchWidth,
                notchHeight: geometry.notchHeight,
                rightIsOrb: slots.usesDualFlushWithRightOrb,
                wingWidth: slots.dualFlushWingWidth
            )
            reason = "compactDualFlushFloor"
        } else if mediaFocusDual || downloadFocusDual {
            size = IslandChrome.preparedDualFlushPanelSize(
                notchWidth: geometry.notchWidth,
                notchHeight: geometry.notchHeight,
                rightIsOrb: false,
                wingWidth: IslandChrome.dualFlushLeftWingWidth
            )
            reason = mediaFocusDual ? "mediaFocusDualFloor" : "downloadFocusDualFloor"
        } else if FocusTimerSession.shared.showsCompactStandby,
                  !MediaCompactPresence.isActive,
                  !DownloadCompactPresence.isActive
        {
            let height = NotchGeometry.compactPanelHeight(notchHeight: geometry.notchHeight)
            let width: CGFloat = {
                if FocusTimerSession.shared.snapshot.isCountUp {
                    return NotchGeometry.focusTimerCountUpStandbyWidth(
                        elapsedSeconds: FocusTimerSession.shared.snapshot.elapsedSeconds
                    )
                }
                return NotchGeometry.focusTimerStandbyWidth(
                    extendStepMinutes: FocusTimerSettings.shared.extendStepMinutes
                )
            }()
            size = CGSize(
                width: NotchGeometry.pixelAlign(max(geometry.notchWidth * NotchGeometry.compactScale, width)),
                height: height
            )
            reason = "focusStandbyFloor"
        } else {
            return
        }
        let needs =
            size.width - viewModel.panelSize.width > 0.5
            || size.height - viewModel.panelSize.height > 0.5
        guard needs else { return }
        AppLog.warn("Island", "收起待命可点区过窄，抬回可见宽", [
            "reason": reason,
            "fromW": Int(viewModel.panelSize.width),
            "fromH": Int(viewModel.panelSize.height),
            "toW": Int(size.width),
            "toH": Int(size.height)
        ])
        // 直接抬宽，勿走 forcePanelSize（会 allowPanelShrink，Preference 立刻又缩回去抖 hover）。
        viewModel.panelSize = IslandPanelSizing.clamp(
            size,
            notchWidth: viewModel.notchWidth,
            notchHeight: viewModel.notchHeight,
            maxWidth: viewModel.maxExpandedWidth
        )
        updateInteractiveFrame(expanded: false)
    }

    /// 「已复制」圆岛相对刘海中心右偏；双槽非对称左移让左翼往左伸；其它为 0。
    private func currentPanelHorizontalOffset(panel: CGSize) -> CGFloat {
        let slots = IslandNoticeCenter.shared.slots
        let orbActive = slots.anyUsesNotchRightOrbChrome
            || IslandChrome.isNotchRightOrbPanelSize(panel)
        if orbActive {
            return IslandChrome.notchRightOrbCenterOffsetX(notchWidth: viewModel.notchWidth)
        }
        if slots.usesDualFlushChrome {
            return IslandChrome.dualFlushHorizontalOffsetX(
                rightIsOrb: slots.usesDualFlushWithRightOrb,
                wingWidth: slots.dualFlushWingWidth
            )
        }
        return 0
    }

    private func applyFullscreen(appFullscreen: Bool, systemOverlay: Bool) {
        // Dock「App」/ Siri 启动台层级低于岛窗，必须让路；不受「全屏时禁用」开关影响。
        let shouldHide = IslandFullscreenHidePolicy.shouldHideIsland(
            appFullscreen: appFullscreen,
            systemOverlay: systemOverlay,
            hideInFullscreenSetting: settings.hideInFullscreen
        )
        viewModel.isHiddenForFullscreen = shouldHide
        if shouldHide {
            collapseWorkItem?.cancel()
            isPointerOverIsland = false
            setClickThrough(true, reason: systemOverlay ? "systemOverlayHide" : "fullscreenHide")
            if viewModel.isExpanded {
                viewModel.collapse()
            }
        }
        AppLog.warn("Overlay", shouldHide ? "遮罩隐藏岛" : "遮罩恢复岛", [
            "appFullscreen": appFullscreen,
            "systemOverlay": systemOverlay,
            "setting": settings.hideInFullscreen,
            "shouldHide": shouldHide
        ])
        updateVisibility()
    }

    private func updateVisibility() {
        let show = viewModel.isVisibleOnDisplay && !viewModel.isHiddenForFullscreen
        if show {
            window.alphaValue = 1
            window.orderFrontRegardless()
            // 下一帧 poll 会按指针位置决定是否穿透；默认先穿透，避免启动即挡点击。
            if !isPointerOverIsland {
                setClickThrough(true, reason: "shownIdle")
            }
        } else if viewModel.isVisibleOnDisplay, viewModel.isHiddenForFullscreen {
            // 真正移出屏幕层级，避免仍挡事件；常驻黑块本身也看不见，靠「悬停无法展开」验证。
            setClickThrough(true, reason: "orderOutFullscreen")
            window.alphaValue = 0
            window.orderOut(nil)
        } else {
            setClickThrough(true, reason: "orderOut")
            window.orderOut(nil)
        }
    }
}
