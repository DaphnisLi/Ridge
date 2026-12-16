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
    /// 每块选中屏一座浮层；共享 `viewModel`。
    private var overlays: [IslandOverlaySession] = []
    /// 当前指针悬停的双翼侧（取首个浮层）；非半岛或未悬停返回 nil。
    var currentHoverWingSide: IslandFlushWingStyle.Side? {
        overlays.first?.pointerWingSide
    }
    /// 指针最近命中的屏（键盘/穿透优先跟此窗）。
    private var pointerFocusDisplayID: CGDirectDisplayID?
    private var geometry: NotchGeometry? {
        focusedOverlay?.geometry ?? overlays.first?.geometry
    }
    private var targetScreen: NSScreen? {
        focusedOverlay?.screen ?? overlays.first?.screen
    }
    /// 无浮层时的占位窗（测试收尾 / 短暂空选）；正式路径应很快被 `syncOverlays` 填上。
    private lazy var placeholderOverlay = IslandOverlaySession(displayID: 0)

    private var window: IslandWindow {
        (focusedOverlay ?? overlays.first ?? placeholderOverlay).window
    }
    private var hitTestView: IslandHitTestView {
        (focusedOverlay ?? overlays.first ?? placeholderOverlay).hitTestView
    }
    private var hostingView: IslandHostingView<IslandContentView>? {
        get { focusedOverlay?.hostingView ?? overlays.first?.hostingView }
        set {
            if let overlay = focusedOverlay ?? overlays.first {
                overlay.hostingView = newValue
            }
        }
    }
    private var focusedOverlay: IslandOverlaySession? {
        if let id = pointerFocusDisplayID {
            return overlays.first { $0.displayID == id }
        }
        return overlays.first
    }

    private let fullscreenMonitor = FullscreenMonitor()
    private let displayMonitor = DisplayMonitor()
    private var appearanceObserver: AnyCancellable?
    private var settingsObservers: Set<AnyCancellable> = []

    /// 用屏幕坐标轮询指针，避免 trackingArea 随窗口变形导致抖动。
    private var hoverTimer: Timer?
    /// 指针是否在岛热区内（瞬时通知据此暂停 2s 自动收起）。
    private(set) var isPointerOverIsland = false
    /// 最新一次轮询：指针是否落在**已展开**的岛面板内（设置窗重叠时仍算可点）。
    private var isPointerOnExpandedPanel = false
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
            || DownloadCompleteSession.shared.keepsIslandExpandedWithoutHover
    }
    private var collapseWorkItem: DispatchWorkItem?
    /// 岛内按下拖拽中：保持接收事件，避免穿透把翻页掐断。
    private var isMouseDownInIsland = false
    /// 左键按住且从岛上开始：拖动期间钉住展开（含 ScrollView / 滑条，不依赖翻页手势）。
    private var pointerDragHoldingExpand = false
    /// 控制台列表最近一次纵滑时间；宽限内钉住展开（滚轮无左键）。
    private var lastContentScrollAt: Date = .distantPast
    /// 「保展开改用稳定面板」每帧刷屏限流。
    private var lastRetentionMismatchLogAt: Date = .distantPast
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
    /// 截屏 / 录屏 / 框选的全屏遮罩是 screenSaver 级；引导 tip 须抬到其上方才看得见，且保持穿透。
    private var isCaptureOverlayElevated = false
    /// 取色 / OCR 进行中：强制整窗穿透，且禁止悬停再展开，避免挡系统放大镜或吞掉 mouseUp。
    private var isExternalPointerToolActive = false
    /// 整岛暂存拖入会话是否仍有效（接近区或投放命中）。
    var isShelfDragSessionActive: Bool {
        isShelfFileDragPinned || isShelfDropTargeted
    }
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
    private var islandRestingLevelStorage: NSWindow.Level?

    private var islandRestingLevel: NSWindow.Level {
        get { islandRestingLevelStorage ?? window.level }
        set { islandRestingLevelStorage = newValue }
    }

    func start() {
        Self.shared = self
        WidgetRuntime.shared.start()
        syncOverlays(reason: "start")

        displayMonitor.onScreensChanged = { [weak self] in
            self?.relayout(reason: "screenParams")
        }
        displayMonitor.start()

        fullscreenMonitor.onChange = { [weak self] coveredIDs, systemOverlay in
            self?.applyFullscreen(coveredDisplayIDs: coveredIDs, systemOverlay: systemOverlay)
        }
        fullscreenMonitor.start()

        appearanceObserver = viewModel.$appearance
            .removeDuplicates()
            .sink { [weak self] appearance in
                self?.handleAppearanceChange(appearance)
                self?.refreshCapsuleIdleVisual(reason: "appearance")
            }

        viewModel.$panelSize
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] size in
                AppLog.debug("Overlay", "面板尺寸变更，刷新可点区", [
                    "w": size.width,
                    "h": size.height
                ])
                self?.propagatePanelSizeToExpandedOverlays(size)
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
                    coveredDisplayIDs: self.fullscreenMonitor.fullscreenDisplayIDs,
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

        // 显示器勾选不走 Combine：连点时 $selectedDisplayIDs 回调会落后一拍，
        // sink 里的 ids 与 settings.selectedDisplayIDs 错位 → 建拆乱套。
        // 改由 IslandSettings.toggle / restoreDefaults 同步调用 applySelectedDisplays()。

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
                self?.refreshCapsuleIdleVisual(reason: "transientPage")
            }
            .store(in: &settingsObservers)

        IslandNoticeCenter.shared.$slots
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] _ in
                self?.refreshCapsuleIdleVisual(reason: "noticeSlots")
            }
            .store(in: &settingsObservers)

        // 必须跟「正在播放」走：仅 `snapshot != nil` 会漏掉暂停→播放，胶囊一直藏着。
        NowPlayingService.shared.$snapshot
            .map { snap in
                snap?.hasTrack == true && snap?.isPlaying == true
            }
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] playingResident in
                AppLog.info("Island", "媒体播放常驻变更，刷新胶囊可视", [
                    "playingResident": playingResident
                ])
                self?.refreshCapsuleIdleVisual(reason: "mediaPlaying")
                self?.updateInteractiveFrame()
            }
            .store(in: &settingsObservers)

        WidgetSettings.shared.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshCapsuleIdleVisual(reason: "widgetSettings")
            }
            .store(in: &settingsObservers)

        DownloadCompleteSession.shared.$pending
            .map { $0 != nil }
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] _ in
                self?.refreshCapsuleIdleVisual(reason: "download")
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
                self?.refreshCapsuleIdleVisual(reason: "focusPhase")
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
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] _ in
                self?.updatePagePanEnabled()
                self?.refreshCapsuleIdleVisual(reason: "pageIDs")
            }
            .store(in: &settingsObservers)

        startHoverPolling()
        relayout(reason: "start")
        scheduleStartupGeometryRetries()
        AppLog.info("Island", "控制器已启动")
    }

    /// 冷启动（登录项自启）时显示器可能尚未就绪：`safeAreaInsets.top` 返回 0 → `resolve()` 回退胶囊，
    /// 屏幕参数通知又不会补发，岛会一直停在错位几何。启动后按递增间隔重解，拿到硬件刘海即停。
    private func scheduleStartupGeometryRetries() {
        let delays: [TimeInterval] = [0.6, 1.5, 3.0, 6.0]
        for delay in delays {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                if self.overlays.contains(where: { $0.geometry?.hasNotch == true }) { return }
                AppLog.warn("Island", "启动几何重试", [
                    "delay": delay,
                    "overlays": self.overlays.count,
                    "visible": self.viewModel.isVisibleOnDisplay
                ])
                self.relayout(reason: "startupRetry")
            }
        }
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
        for overlay in overlays {
            overlay.tearDown()
        }
        overlays.removeAll()
        if Self.shared === self {
            Self.shared = nil
        }
    }

    /// 设置页勾选显示器后立刻按当前 `selectedDisplayIDs` 建/拆浮层（同步、可重入安全）。
    func applySelectedDisplays() {
        let selected = settings.selectedDisplayIDs
        AppLog.warn("Island", "按勾选同步挂窗", [
            "count": selected.count,
            "ids": selected.map { Int($0) }
        ])
        relayout(reason: "displaySelection")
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
        if anyOverlayExpanded || viewModel.isExpanded {
            // 须清各屏 isExpanded，禁止只 collapse VM 留下本屏展开态。
            collapse(reason: "settingsOpen")
            applyWindowFrame(animated: true)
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
        guard isShelfDragElevated || isCaptureOverlayElevated else { return }
        isShelfDragElevated = false
        isCaptureOverlayElevated = false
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
        // 完成态展开大面板驻留：禁止被压回收缩待命（自动撤常驻时一并收岛）。
        if DownloadCompleteSession.shared.keepsIslandExpandedWithoutHover { return }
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
                    rightIsOrb: false,
                    isCapsulePresentation: viewModel.usesCapsulePresentation
                )
                return CGSize(
                    width: NotchGeometry.pixelAlign(dual.width),
                    height: dual.height
                )
            }
            let settings = DownloadCompleteSettings.shared
            let phase = DownloadCompleteSession.shared.pending?.phase ?? .downloading
            return CGSize(
                width: NotchGeometry.pixelAlign(
                    NotchGeometry.downloadStandbyWidth(
                        phase: phase,
                        showsOpenShortcutChip: settings.keyboardShortcutEnabled,
                        shortcutLabel: settings.hotKey.displayString,
                        notchWidth: viewModel.notchWidth,
                        isCapsulePresentation: viewModel.usesCapsulePresentation
                    )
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

    /// 默认按屏独立；仅 tip 共享展开（见 `IslandDisplayPolicy`）。
    private static func isPerDisplayExpandReason(_ reason: String) -> Bool {
        IslandDisplayPolicy.isPerDisplayExpandReason(reason)
    }

    private var anyOverlayExpanded: Bool {
        overlays.contains(where: \.isExpanded)
    }

    private func expandTargetOverlays(for reason: String) -> [IslandOverlaySession] {
        if Self.isPerDisplayExpandReason(reason) {
            if let focused = focusedOverlay { return [focused] }
            if let id = pointerFocusDisplayID,
               let match = overlays.first(where: { $0.displayID == id })
            {
                return [match]
            }
            return overlays.first.map { [$0] } ?? []
        }
        return overlays
    }

    private func setOverlayExpanded(
        _ overlay: IslandOverlaySession,
        expanded: Bool,
        reason: String
    ) {
        let was = overlay.isExpanded
        overlay.isExpanded = expanded
        if expanded {
            let slots = IslandNoticeCenter.shared.slots
            if let geo = overlay.geometry, slots.usesDualFlushChrome {
                if geo.isCapsulePresentation, case .fullNotice = slots.resolvedLayout {
                    let width = slots.dualFlushWingWidth * 2
                    overlay.panelSize = CGSize(
                        width: NotchGeometry.pixelAlign(width),
                        height: NotchGeometry.compactPanelHeight(notchHeight: geo.notchHeight)
                    )
                } else {
                    overlay.panelSize = IslandChrome.preparedDualFlushPanelSize(
                        notchWidth: geo.notchWidth,
                        notchHeight: geo.notchHeight,
                        rightIsOrb: slots.usesDualFlushWithRightOrb,
                        wingWidth: slots.dualFlushWingWidth,
                        isCapsulePresentation: geo.isCapsulePresentation
                    )
                }
            } else if let geo = overlay.geometry, slots.anyUsesNotchWingChrome {
                overlay.panelSize = IslandChrome.preparedWingTipPanelSize(
                    notchWidth: geo.notchWidth,
                    notchHeight: geo.notchHeight,
                    wingWidth: slots.wingTipPreparedWingWidth,
                    isCapsulePresentation: geo.isCapsulePresentation
                )
            } else if viewModel.panelSize.width > 1, viewModel.panelSize.height > 1 {
                overlay.panelSize = viewModel.panelSize
            } else if let geo = overlay.geometry {
                overlay.panelSize = geo.compactSize
            }
        } else if let geo = overlay.geometry {
            // 收起立刻落到可见待命宽（音乐全岛 / 双翼），禁止裸刘海宽导致可点区与画面脱节。
            overlay.panelSize = Self.collapsedStandbyPanelSize(for: geo)
        }
        if was != expanded || expanded {
            overlay.refreshRoot(
                viewModel: viewModel,
                settings: settings,
                runtime: WidgetRuntime.shared
            )
        }
        if was != expanded {
            AppLog.warn("Island", expanded ? "本屏展开" : "本屏收起", [
                "id": Int(overlay.displayID),
                "capsule": overlay.geometry?.isCapsulePresentation == true,
                "reason": reason,
                "perDisplay": Self.isPerDisplayExpandReason(reason)
            ])
        }
    }

    private func syncViewModelAppearanceFromOverlays() {
        if anyOverlayExpanded {
            if !viewModel.isExpanded { viewModel.expand() }
        } else if viewModel.isExpanded {
            viewModel.collapse()
        }
    }

    private func propagatePanelSizeToExpandedOverlays(_ size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }
        let slots = IslandNoticeCenter.shared.slots
        let dualFlush = slots.usesDualFlushChrome
        let wingTip = slots.anyUsesNotchWingChrome
        for overlay in overlays where overlay.isExpanded {
            let target: CGSize = {
                guard let geo = overlay.geometry else { return size }
                // 双槽 / 翼 tip 按本屏胶囊重算；禁止把内置屏宽原样抄到外接。
                if dualFlush {
                    if geo.isCapsulePresentation,
                       case .fullNotice = slots.resolvedLayout
                    {
                        // 外接单 tip：并成一颗居中。
                        let width = slots.dualFlushWingWidth * 2
                        return CGSize(
                            width: NotchGeometry.pixelAlign(width),
                            height: NotchGeometry.compactPanelHeight(notchHeight: geo.notchHeight)
                        )
                    }
                    return IslandChrome.preparedDualFlushPanelSize(
                        notchWidth: geo.notchWidth,
                        notchHeight: geo.notchHeight,
                        rightIsOrb: slots.usesDualFlushWithRightOrb,
                        wingWidth: slots.dualFlushWingWidth,
                        isCapsulePresentation: geo.isCapsulePresentation
                    )
                }
                if wingTip {
                    return IslandChrome.preparedWingTipPanelSize(
                        notchWidth: geo.notchWidth,
                        notchHeight: geo.notchHeight,
                        wingWidth: slots.wingTipPreparedWingWidth,
                        isCapsulePresentation: geo.isCapsulePresentation
                    )
                }
                return size
            }()
            guard abs(overlay.panelSize.width - target.width) > 0.5
                || abs(overlay.panelSize.height - target.height) > 0.5
            else { continue }
            overlay.panelSize = target
            overlay.refreshRoot(
                viewModel: viewModel,
                settings: settings,
                runtime: WidgetRuntime.shared
            )
        }
    }

    private func revealCapsuleOverlays(
        _ targets: [IslandOverlaySession],
        reason: String
    ) {
        var revealed = 0
        for overlay in targets {
            guard overlay.geometry?.isCapsulePresentation == true, overlay.hidesIdleVisual else {
                continue
            }
            overlay.hidesIdleVisual = false
            overlay.refreshRoot(
                viewModel: viewModel,
                settings: settings,
                runtime: WidgetRuntime.shared
            )
            overlay.window.alphaValue = 1
            revealed += 1
        }
        if revealed > 0 {
            viewModel.hidesCapsuleIdleVisual = overlays.contains { $0.hidesIdleVisual }
            AppLog.warn("Island", "胶囊展开揭显", [
                "reason": reason,
                "revealed": revealed,
                "targets": targets.map { Int($0.displayID) }
            ])
        }
    }

    func expand(reason: String) {
        let shelfDropExpand = Self.isShelfDropExpandReason(reason)
        let noticeExpand = Self.isNoticeExpandReason(reason)
        let settingsExpand = reason.hasPrefix("settings")
        let perDisplay = Self.isPerDisplayExpandReason(reason)
        let targets = expandTargetOverlays(for: reason)
        // 下载常驻（打开钮）期间禁止番茄/悬停等把岛展开盖住；会议/通知 tip / 货架 / 设置预览 / 完成态大面板除外。
        if DownloadCompactPresence.isActive,
           !noticeExpand,
           !shelfDropExpand,
           !settingsExpand,
           !reason.hasPrefix("downloadCompleted")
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
        let already = targets.allSatisfy(\.isExpanded) && !targets.isEmpty
        // 已展开时仍要刷番茄画布：进行中→终局不会再走展开，否则 Preference 矮框会一直压住备注热区。
        if already {
            revealCapsuleOverlays(targets, reason: "expandAlready:\(reason)")
            // 短提示替换（取色/OCR →「已复制」圆岛等）：必须允许缩宽，否则卡在上一翼尺寸看不见。
            if noticeExpand {
                viewModel.allowPanelShrink(for: 0.8, reason: "expandAlready:\(reason)")
                applyNoticeTipPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
                AppLog.warn("Island", "通知替换：已允许面板缩小", ["reason": reason])
            } else if reason.hasPrefix("downloadCompleted") {
                prepareExpandedNoticeLayout(reason: "expandAlready:\(reason)")
            } else if shelfDropExpand {
                applyFocusTimerPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
                applyShelfDropPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
            } else {
                applyFocusTimerPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
                applyControlDeckExpandedPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
                applyMediaExpandedPanelSizeIfNeeded(reason: "expandAlready:\(reason)")
            }
            propagatePanelSizeToExpandedOverlays(viewModel.panelSize)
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
            // 展开成功即让 window 成为 key（不 activate），避免首次要点一下才让玻璃 / 边框进到 hover 态。
            syncPointerDrivenExpansion(reason: "expandAlready:\(reason)")
            forceExpandedOverlayToKey(reason: "expandAlready:\(reason)")
            stabilizeMediaGlassKeyIfNeeded(reason: "expandAlready:\(reason)")
            return
        }
        AppLog.warn("Island", "展开灵动岛", [
            "reason": reason,
            "expanded": true,
            "perDisplay": perDisplay,
            "targets": targets.map { Int($0.displayID) },
            "settingsSession": isSettingsSessionActive,
            "settingsPreview": isSettingsLivePreview,
            "active": WidgetRuntime.shared.activeID ?? "nil"
        ])
        for overlay in targets {
            setOverlayExpanded(overlay, expanded: true, reason: reason)
        }
        syncViewModelAppearanceFromOverlays()
        // 胶囊空闲曾 alpha=0：展开当帧必须显形，否则外接屏悬停「展开了但看不见」随即误收。
        revealCapsuleOverlays(targets, reason: "expand:\(reason)")
        // 通知 tip 必须先套圆岛/翼尺寸；勿走控制台/媒体画布把 Ø32 盖掉。
        if noticeExpand {
            applyNoticeTipPanelSizeIfNeeded(reason: "expand:\(reason)")
        } else if reason.hasPrefix("downloadCompleted") {
            // 下载完成展开态大面板：先抬到面板尺寸，避免 Preference 未到时卡在刘海宽。
            prepareExpandedNoticeLayout(reason: "expand:\(reason)")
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
        propagatePanelSizeToExpandedOverlays(viewModel.panelSize)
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
        // 展开成功即让 window 成为 key（不 activate），避免首次要点一下才让玻璃 / 边框进到 hover 态。
        syncPointerDrivenExpansion(reason: "expand:\(reason)")
        forceExpandedOverlayToKey(reason: "expand:\(reason)")
        // 媒体玻璃：非 key 会发灰；展开后立刻 makeKey（不 activate），避免要点一下才变黑。
        stabilizeMediaGlassKeyIfNeeded(reason: "expand:\(reason)")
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
        if slots.anyUsesExpandedNoticePanel {
            prepareExpandedNoticeLayout(reason: reason)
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

    /// 展开态通知大面板（外设接入 / 本机电量）：上岛前先抬到面板尺寸，避免 Preference 未到时卡在刘海宽。
    func prepareExpandedNoticeLayout(reason: String) {
        for overlay in overlays {
            guard let geo = overlay.geometry else { continue }
            overlay.panelSize = IslandChrome.preparedExpandedNoticePanelSize(
                notchWidth: geo.notchWidth,
                notchHeight: geo.notchHeight
            )
        }
        let size = IslandChrome.preparedExpandedNoticePanelSize(
            notchWidth: viewModel.notchWidth,
            notchHeight: viewModel.notchHeight
        )
        viewModel.forcePanelSize(size, reason: reason)
        updateInteractiveFrame(expanded: true)
        AppLog.warn("Island", "展开态通知面板已预备", [
            "reason": reason,
            "w": Int(size.width),
            "h": Int(size.height),
            "notchW": Int(viewModel.notchWidth),
            "notchH": Int(viewModel.notchHeight)
        ])
    }

    /// 音乐/专注 + 短 C：贴刘海左右翼，高=刘海，禁止抬到会议双翼或掉到下方。
    func prepareDualFlushNoticeLayout(reason: String) {
        let slots = IslandNoticeCenter.shared.slots
        let rightOrb = slots.usesDualFlushWithRightOrb
        let wingW = slots.dualFlushWingWidth
        // 每屏按自己的胶囊/刘海宽结算；再写 focus 屏到 VM（propagate 也会按屏重算）。
        for overlay in overlays {
            guard let geo = overlay.geometry else { continue }
            let size = IslandChrome.preparedDualFlushPanelSize(
                notchWidth: geo.notchWidth,
                notchHeight: geo.notchHeight,
                rightIsOrb: rightOrb,
                wingWidth: wingW,
                isCapsulePresentation: geo.isCapsulePresentation
            )
            overlay.panelSize = size
        }
        let size = IslandChrome.preparedDualFlushPanelSize(
            notchWidth: viewModel.notchWidth,
            notchHeight: viewModel.notchHeight,
            rightIsOrb: rightOrb,
            wingWidth: wingW,
            isCapsulePresentation: viewModel.usesCapsulePresentation
        )
        viewModel.forcePanelSize(size, reason: reason)
        updateInteractiveFrame(expanded: true)
        AppLog.warn("Island", "双槽贴刘海布局已预备", [
            "reason": reason,
            "w": Int(size.width),
            "h": Int(size.height),
            "notchW": Int(viewModel.notchWidth),
            "wingW": Int(wingW),
            "capsule": viewModel.usesCapsulePresentation,
            "rightOrb": rightOrb,
            "overlays": overlays.map { o -> [String: Any] in
                [
                    "id": Int(o.displayID),
                    "capsule": o.geometry?.isCapsulePresentation == true,
                    "w": Int(o.panelSize.width)
                ]
            }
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

    /// 打开媒体列表/设备内嵌区：先抬到含 sheet 的高度，再淡入内容，避免底栏与岛壳抢帧晃动。
    /// `visibleRows`：设备列表按实际台数（上限 3）；队列等可按上限。
    func expandMediaExpandedSheetPanel(
        reason: String,
        visibleRows: Int = MediaExpandedMetrics.sheetMaxVisibleRows
    ) {
        let page = WidgetRuntime.shared.activeID
        guard page == MediaNowPlayingWidget.manifest.id || page == LiveIslandGate.mediaID else { return }
        guard viewModel.isExpanded else { return }
        let isCapsule = viewModel.usesCapsulePresentation
        let rows = max(0, min(visibleRows, MediaExpandedMetrics.sheetMaxVisibleRows))
        let target = MediaExpandedContentSize.panelSizeWithSheet(
            isCapsule: isCapsule,
            visibleRows: max(rows, 1),
            notchHeight: viewModel.notchHeight
        )
        let previous = viewModel.panelSize
        guard abs(previous.height - target.height) > 0.5
            || abs(previous.width - target.width) > 0.5
        else {
            AppLog.debug("Island", "媒体内嵌面板已在目标高，跳过预抬", [
                "reason": reason,
                "h": Int(previous.height),
                "rows": rows
            ])
            return
        }
        withAnimation(.easeOut(duration: 0.22)) {
            viewModel.forcePanelSize(target, reason: reason)
        }
        updateInteractiveFrame(expanded: true)
        AppLog.info("Island", "媒体内嵌面板已预抬高度", [
            "reason": reason,
            "fromW": Int(previous.width),
            "fromH": Int(previous.height),
            "toW": Int(target.width),
            "toH": Int(target.height),
            "rows": rows,
            "capsule": isCapsule
        ])
    }

    /// 收起媒体列表/设备内嵌区：强制缩回媒体下限（展开态默认拒大缩高，否则空白区留下）。
    func collapseMediaExpandedSheetPanel(reason: String) {
        let page = WidgetRuntime.shared.activeID
        guard page == MediaNowPlayingWidget.manifest.id || page == LiveIslandGate.mediaID else { return }
        guard viewModel.isExpanded else { return }
        let isCapsule = viewModel.usesCapsulePresentation
        let floor = MediaExpandedContentSize.panelSize(
            isCapsule: isCapsule,
            notchHeight: viewModel.notchHeight
        )
        let previous = viewModel.panelSize
        guard previous.height + 0.5 > floor.height else {
            viewModel.allowPanelShrink(for: 0.6, reason: reason)
            AppLog.debug("Island", "媒体内嵌已在下限，跳过强制缩高", [
                "reason": reason,
                "h": Int(previous.height),
                "floorH": Int(floor.height)
            ])
            return
        }
        // 用短 ease 缩高，避免 morph 弹簧把底边「弹」一下。
        withAnimation(.easeOut(duration: 0.22)) {
            viewModel.forcePanelSize(floor, reason: reason)
        }
        updateInteractiveFrame(expanded: true)
        AppLog.info("Island", "媒体内嵌面板已收起并缩回下限", [
            "reason": reason,
            "fromW": Int(previous.width),
            "fromH": Int(previous.height),
            "toW": Int(floor.width),
            "toH": Int(floor.height),
            "capsule": isCapsule
        ])
    }

    /// 媒体展开页：先写入下限面板，避免可点区仍是小岛高度、底栏三点不中。
    /// 若仍带着控制台等它页大尺寸，必须允许缩回媒体下限（禁止只 max 抬高）。
    private func applyMediaExpandedPanelSizeIfNeeded(reason: String) {
        guard WidgetRuntime.shared.activeID == MediaNowPlayingWidget.manifest.id else { return }
        guard viewModel.isExpanded || reason.hasPrefix("expand:") else { return }
        let isCapsule = viewModel.usesCapsulePresentation
        let notchH = viewModel.notchHeight
        let floor = MediaExpandedContentSize.panelSize(isCapsule: isCapsule, notchHeight: notchH)
        let current = viewModel.panelSize
        let next = MediaExpandedContentSize.resolvedExpandPanelSize(
            current: current,
            isCapsule: isCapsule,
            notchHeight: notchH
        )
        let strippedOtherPage =
            next.width + 0.5 < current.width || next.height + 0.5 < current.height
        if strippedOtherPage {
            viewModel.forcePanelSize(next, reason: "mediaStripOtherPage:\(reason)")
            AppLog.warn("Island", "媒体展开已去掉它页残留大面板", [
                "reason": reason,
                "fromW": Int(current.width),
                "fromH": Int(current.height),
                "toW": Int(next.width),
                "toH": Int(next.height)
            ])
        } else {
            viewModel.allowPanelShrink(for: 0.8, reason: reason)
            viewModel.applyMeasuredPanelSize(next)
        }
        updateInteractiveFrame(expanded: true)
        AppLog.info("Island", "媒体展开面板尺寸已套用", [
            "reason": reason,
            "w": Int(next.width),
            "h": Int(next.height),
            "floorW": Int(floor.width),
            "floorH": Int(floor.height),
            "capsule": isCapsule,
            "stripped": strippedOtherPage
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
        // 终局翼 tip：只钉高度（矮 tip），宽度交给内容 Preference；force 是为了绕开误缩守卫挡住「展开页大高度 → tip 矮高」。
        if resolved == .completed {
            viewModel.forcePanelSize(
                CGSize(width: viewModel.panelSize.width, height: size.height),
                reason: "focusCompleted:\(reason)"
            )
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

    /// 计时结束专用：强制翼 tip 矮面板（只钉高度，宽度跟内容），可点区立刻覆盖备注；顶距 0 贴刘海。
    func applyFocusTimerCompletedLayout(reason: String) {
        let size = FocusTimerContentSize.panelSize(
            phase: .completed,
            notchHeight: viewModel.notchHeight,
            notchWidth: viewModel.notchWidth
        )
        viewModel.forcePanelSize(
            CGSize(width: viewModel.panelSize.width, height: size.height),
            reason: reason
        )
        updateInteractiveFrame(expanded: true)
        AppLog.warn("Island", "番茄终局翼 tip 布局已预备", [
            "reason": reason,
            "h": Int(size.height)
        ])
    }

    /// 进入取色 / OCR：收岛、清按住态、强制穿透，并挡住悬停展开。
    func beginExternalPointerTool(reason: String) {
        isExternalPointerToolActive = true
        // 只记录设置窗现场、保持可见（不 orderOut）：可见才能被窗口选中截屏命中；
        // 采集期间 screenSaver 级选区层全屏盖住它，结束时 resume 据现场决定留后台还是回前台，
        // 避免采集结束后设置窗停在最前抢焦点。
        MenuBarController.shared?.suspendSettingsForOverlay()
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
        // 截屏 / 录屏 / 框选都自铺 screenSaver 级全屏遮罩，会把 status 级岛窗（含引导 tip）压住；
        // 抬到遮罩之上才能看见「截屏 | 长截屏」「长截屏中 | ⏎ 结束」。
        // 取色是系统放大镜（NSColorSampler），不抬，免得岛盖住采样。
        let lowered = reason.lowercased()
        let hasOwnOverlay = lowered.contains("screenshot")
            || lowered.contains("screenrecord")
            || lowered.contains("ocr")
        setCaptureOverlayElevation(hasOwnOverlay)
        AppLog.warn("Overlay", "外部指针工具开始", [
            "reason": reason,
            "clickThrough": window.ignoresMouseEvents,
            "overlayElevated": isCaptureOverlayElevated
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

    /// 翼 tip 上岛前强制面板：翼宽跟当前 slots（会议 / AI / 久坐 / RAM 等各自收窄）。
    func prepareMeetingWingNoticeLayout(reason: String) {
        let wing = IslandNoticeCenter.shared.slots.wingTipPreparedWingWidth
        prepareWingTipNoticeLayout(
            wingWidth: wing,
            reason: reason,
            logLabel: "翼 tip"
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
        let slots = IslandNoticeCenter.shared.slots
        // 有刘海禁止用 wingTipHugs 强行缩成胶囊宽——会把内容压进摄像头盲区。
        let capsule = viewModel.usesCapsulePresentation
        for overlay in overlays {
            guard let geo = overlay.geometry else { continue }
            overlay.panelSize = IslandChrome.preparedWingTipPanelSize(
                notchWidth: geo.notchWidth,
                notchHeight: geo.notchHeight,
                wingWidth: wingWidth,
                isCapsulePresentation: geo.isCapsulePresentation
            )
        }
        let size = IslandChrome.preparedWingTipPanelSize(
            notchWidth: viewModel.notchWidth,
            notchHeight: viewModel.notchHeight,
            wingWidth: wingWidth,
            isCapsulePresentation: capsule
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
            "notchW": Int(viewModel.notchWidth),
            "capsule": capsule,
            "hugForced": slots.wingTipHugsContentWidth
        ])
    }

    /// 取色 / OCR 结束：清按住钉住。若仍展开（如瞬时通知）只恢复按悬停逻辑穿透，不再强行收岛。
    func endExternalPointerTool(reason: String) {
        isExternalPointerToolActive = false
        // 只在 suspend 过（settingsOverlaySnapshot != nil）时才 resume；
        // 如果 begin 时因「本 App 前台」跳过了 orderOut，这里也跳过恢复。
        MenuBarController.shared?.resumeSettingsAfterOverlay()
        isMouseDownInIsland = false
        setCaptureOverlayElevation(false)
        NSApp.discardEvents(
            matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp],
            before: nil
        )
        let mouse = NSEvent.mouseLocation
        let pointerScreen = overlays.first { $0.screen?.frame.contains(mouse) == true }
        let over: Bool
        if let overlay = pointerScreen, let geo = overlay.geometry {
            over = pointerIslandHit(
                mouse: mouse,
                geometry: geo,
                expanded: overlay.isExpanded,
                panelSizeOverride: overlay.panelSize
            ).interactive
        } else if let geometry {
            over = pointerIslandHit(
                mouse: mouse,
                geometry: geometry,
                expanded: anyOverlayExpanded
            ).interactive
        } else {
            over = false
        }
        if !over {
            isPointerOverIsland = false
            setClickThrough(true, reason: "endExternalTool:\(reason)")
            if window.isKeyWindow, !anyOverlayExpanded {
                window.resignKey()
                demoteIslandInteractionIfNeeded(reason: "endExternalTool:\(reason)")
            }
        }
        AppLog.warn("Overlay", "外部指针工具结束", [
            "reason": reason,
            "overInteractive": over,
            "anyExpanded": anyOverlayExpanded,
            "clickThrough": window.ignoresMouseEvents
        ])
    }

    func collapse(reason: String) {
        guard anyOverlayExpanded || viewModel.isExpanded else { return }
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
        // hoverEnd：收「指针已不在保展开区」的展开屏（勿只收当前焦点——外接在上时焦点已切走会漏收内置）。
        // pointerOverSettings / tip 结束等：各屏已展开的一并收。
        let orphanHoverCollapse = reason == "hoverEnd"
        let targets: [IslandOverlaySession] = {
            if orphanHoverCollapse {
                return expandedOverlaysMissingPointerRetention(mouse: NSEvent.mouseLocation)
            }
            return overlays.filter(\.isExpanded)
        }()
        guard !targets.isEmpty else {
            AppLog.debug("Island", "收起跳过：无目标屏", ["reason": reason])
            return
        }
        AppLog.warn("Island", "收起灵动岛", [
            "reason": reason,
            "expanded": false,
            "orphanHover": orphanHoverCollapse,
            "targets": targets.map { Int($0.displayID) },
            "wasKey": window.isKeyWindow
        ])
        // 非 hover 收起（设置关闭等）：终局不丢已入库记录，回到选时。
        if !orphanHoverCollapse, FocusTimerSession.shared.phase == .completed {
            FocusTimerSession.shared.dismissCompletion()
        }
        for overlay in targets {
            // 收起即回落收缩态：玻璃跟内容一起滞后到竖向落定（见 IslandContentView.syncContentShowsExpanded）。
            overlay.expandedByPointer = false
            setOverlayExpanded(overlay, expanded: false, reason: reason)
        }
        syncViewModelAppearanceFromOverlays()
        // 收起后立刻清掉展开大面板残留尺寸，避免保展开 / 可点仍按上一页 660×300 结算。
        syncCollapsedPanelSizesAfterCollapse(reason: reason)
        updateInteractiveFrame(expanded: anyOverlayExpanded)
        if !anyOverlayExpanded {
            stopScrollPagingMonitors()
            scrollAccumX = 0
        }
        // 媒体大面板非常驻：本屏收起且无其它屏仍展开时，撤出分页。
        if reason != "settingsPreviewEnd",
           !anyOverlayExpanded,
           LiveIslandGate.shared.isOpened(LiveIslandGate.mediaID)
        {
            LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "collapse:\(reason)")
            AppLog.info("Media", "收岛已撤出媒体大面板", ["reason": reason])
        }
        // 媒体自动抢页不写「上次浏览」；全部收起后拨回用户手势停留页。
        if reason != "settingsPreviewEnd", !anyOverlayExpanded {
            WidgetRuntime.shared.restoreRememberedBrowseAfterCollapse(reason: reason)
        }
        // 先让玻璃切回实心黑，再 resign / 开穿透，避免收起动画里灰一下。
        if !anyOverlayExpanded {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                guard !self.anyOverlayExpanded else { return }
                if self.window.isKeyWindow {
                    self.window.resignKey()
                    AppLog.debug("Island", "收起后 resignKey", ["key": Self.describeKeyWindow()])
                }
                self.demoteIslandInteractionIfNeeded(reason: "collapse:\(reason)")
                // 收起后恢复整窗穿透（展开期为稳玻璃曾强制保持收事件）。
                self.setClickThrough(true, reason: "collapseDone:\(reason)")
            }
        } else {
            demoteIslandInteractionIfNeeded(reason: "collapse:\(reason)")
        }
        // 收起后立刻结算胶囊空闲可视，禁止留下空黑条。
        refreshCapsuleIdleVisual(reason: "collapse:\(reason)")
    }

    private static func describeKeyWindow() -> String {
        guard let key = NSApp.keyWindow else { return "nil" }
        let title = key.title.isEmpty ? String(describing: type(of: key)) : key.title
        return "\(title)#\(ObjectIdentifier(key))"
    }

    // MARK: - Hover (screen-space)

    /// 本屏指针所在的双翼侧（按几何反查浮层；多屏各算各的）。
    private func overlayHoverWingSide(for geometry: NotchGeometry) -> IslandFlushWingStyle.Side? {
        overlays.first { $0.geometry?.screenID == geometry.screenID }?.pointerWingSide
    }

    /// 双翼半岛：指针落在哪一侧；落在刘海 / 中缝上返回 nil。
    private func pointerDualWingSide(
        mouse: NSPoint,
        geometry: NotchGeometry
    ) -> IslandFlushWingStyle.Side? {
        let notch = geometry.notchFrame
        // 统一按刘海中心分左右：指针在左半归 leading，右半归 trailing。
        // 旧 underlap=16 的边缘判定会导致刘海中间 145pt 区域恒返回 nil，
        // wingSide 始终取不到值，会议入会行永远无法触发。
        // （真正落在刘海投影区里的判断由上层 pointerOnVisibleShell 承担；
        //  这里只管左右侧分配。）
        if geometry.isCapsulePresentation {
            return mouse.x < notch.midX ? .leading : .trailing
        }
        return mouse.x < notch.midX ? .leading : .trailing
    }

    /// 待命小岛 / tip 的展开态判据（PRODUCT §2.1「按钮只属于展开态」）：
    /// 指针落在本屏岛壳上 → 内容出操作按钮、壳加宽；离开即回落收缩态。
    /// - 判据贴着**可见壳**（内容层上报的壳目标尺寸）：保展开区 `max(stable, panel, floor)` 与翼 tip 预备宽
    ///   都会把热区抬得比 32pt 高的 tip 大出 100pt+，指针在岛下方也会被判成「落在岛上」而凭空出按钮。
    /// - 进入展开态后壳目标尺寸随之加宽，新露出的按钮仍在判据内，不会被判成离岛。
    /// - 左键按下期间钉住展开，避免按下瞬间按钮消失点空。
    private func syncPointerInside() {
        let mouse = NSEvent.mouseLocation
        let pointerOverSettings = MenuBarController.shared?.isPointerOverPresentedSettings(mouse) == true
        let leftDown = NSEvent.pressedMouseButtons & (1 << 0) != 0
        let slots = IslandNoticeCenter.shared.slots
        for overlay in overlays {
            var next = false
            var side: IslandFlushWingStyle.Side?
            if overlay.hidesForFullscreen || isExternalPointerToolActive {
                next = false
            } else if let geo = overlay.geometry {
                next = pointerOnVisibleShell(mouse: mouse, overlay: overlay, geometry: geo)
                // 设置窗盖在岛上方：指针在设置窗上不算落在岛上（岛实时预览样张不算）。
                if pointerOverSettings, !isSettingsLivePreview {
                    next = next && overlay.isExpanded
                }
                if next, slots.usesDualFlushChrome {
                    side = pointerDualWingSide(mouse: mouse, geometry: geo)
                }
            }
            if leftDown, overlay.pointerInside { next = true }
            guard next != overlay.pointerInside
                || (next && side != overlay.pointerWingSide)
            else { continue }
            overlay.pointerInside = next
            overlay.pointerWingSide = next ? side : nil
            if !overlay.isExpanded, let geo = overlay.geometry {
                overlay.panelSize = Self.collapsedStandbyPanelSize(
                    for: geo,
                    pointerInside: overlay.pointerInside,
                    pointerWingSide: overlay.pointerWingSide
                )
            }
            overlay.refreshRoot(
                viewModel: viewModel,
                settings: settings,
                runtime: WidgetRuntime.shared
            )
            updateInteractiveFrame()
            AppLog.warn("Island", next ? "待命展开态：指针落在岛上" : "待命回落收缩态", [
                "id": Int(overlay.displayID),
                "wingSide": overlay.pointerWingSide.map { $0 == .leading ? "leading" : "trailing" } ?? "none",
                "panelW": Int(overlay.panelSize.width),
                "expanded": overlay.isExpanded,
                "shellW": Int(overlay.reportedShellTarget.width),
                "shellH": Int(overlay.reportedShellTarget.height),
                "mouseX": Int(mouse.x),
                "mouseY": Int(mouse.y)
            ])
        }
    }

    /// 展开态判据的壳外扩（pt）：只吃 2pt 边缘抖动，不沿用保展开区的大外扩。
    private static let visibleShellHoverPad = IslandExpandedPanelPolicy.visibleShellHoverPad

    /// 指针是否落在本屏「可见壳」上（待命 / tip 展开态判据）。
    /// 尺寸取内容层旁路上报的壳目标尺寸；水平偏移与可点区同源（`currentPanelHorizontalOffset` + 翼排布实测偏移）。
    private func pointerOnVisibleShell(
        mouse: NSPoint,
        overlay: IslandOverlaySession,
        geometry: NotchGeometry
    ) -> Bool {
        let size = overlay.reportedShellTarget.width > 1
            ? overlay.reportedShellTarget
            : overlay.panelSize
        guard size.width > 1, size.height > 1 else { return false }
        let offset = currentPanelHorizontalOffset(
            panel: size,
            notchWidth: geometry.notchWidth,
            isCapsulePresentation: geometry.isCapsulePresentation,
            hoverWingSide: overlay.pointerWingSide
        ) + overlay.wingAlignment.horizontalOffset
        return IslandExpandedPanelPolicy.visibleShellHoverFrame(
            shellSize: size,
            horizontalOffset: offset,
            geometry: geometry
        ).contains(mouse)
    }

    /// 壳渲染自检（20Hz）：内容层旁路上报的目标 / 可见尺寸若与当前 VM 面板尺寸持续不符，
    /// 说明根视图原地重投后 SwiftUI 未再重算 body（壳停在旧尺寸、内容被裁）→ 整块重建 Hosting 自愈。
    private func syncShellRenderHealth() {
        let vmSize = viewModel.panelSize
        guard vmSize.width > 1, vmSize.height > 1 else { return }
        for overlay in overlays {
            guard overlay.isExpanded,
                  !overlay.hidesForFullscreen,
                  overlay.geometry != nil,
                  overlay.window.alphaValue > 0.01,
                  overlay.reportedShellTarget.width > 1
            else {
                overlay.shellDesyncCount = 0
                continue
            }
            let rendered = overlay.reportedShellSize
            let target = overlay.reportedShellTarget
            let offRendered = abs(rendered.width - target.width) > 2
                || abs(rendered.height - target.height) > 2
            let offVM = abs(overlay.reportedVMSeenSize.width - vmSize.width) > 2
                || abs(overlay.reportedVMSeenSize.height - vmSize.height) > 2
            if overlay.reportedShellAnimating || (!offRendered && !offVM) {
                overlay.shellDesyncCount = 0
                continue
            }
            overlay.shellDesyncCount += 1
            guard overlay.shellDesyncCount >= 8,
                  Date().timeIntervalSince(overlay.lastShellRebuildAt) > 2
            else { continue }
            AppLog.warn("Island", "壳渲染与目标尺寸不符：重建 Hosting 自愈", [
                "id": Int(overlay.displayID),
                "rendered": "\(Int(rendered.width))x\(Int(rendered.height))",
                "target": "\(Int(target.width))x\(Int(target.height))",
                "vmSeen": "\(Int(overlay.reportedVMSeenSize.width))x\(Int(overlay.reportedVMSeenSize.height))",
                "vmNow": "\(Int(vmSize.width))x\(Int(vmSize.height))"
            ])
            overlay.rebuildHosting(
                viewModel: viewModel,
                settings: settings,
                runtime: WidgetRuntime.shared,
                onHorizontalPageSwipe: { [weak self] offset in
                    self?.commitPageSwipe(offset: offset, source: "hostingScroll")
                },
                panTarget: self,
                panAction: #selector(handlePagePan(_:))
            )
            updateInteractiveFrame()
        }
    }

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

    /// 展开态唯一判据（PRODUCT §2.1）：岛已展开 **且** 指针在岛上（悬停 / 点按 / 按住 / 列表滚动 / 拖文件靠近与投放）。
    /// 程序展开（瞬时 tip、常驻提示、专注终局、设置实时预览、测试台）一律算收缩态，岛底走实心黑。
    /// 指针离开但岛即将收起时不清零：留给 `collapse()` 落，玻璃跟内容一起滞后，避免收起前先闪黑。
    private func syncPointerDrivenExpansion(reason: String) {
        let mouse = NSEvent.mouseLocation
        let pointerOverSettings = MenuBarController.shared?.isPointerOverPresentedSettings(mouse) == true
        let holds = isMouseDownInIsland
            || pointerDragHoldingExpand
            || isShelfDropTargeted
            || isShelfFileDragPinned
        // 指针离开后岛仍会留着：常驻 tip / 专注终局 / 设置实时预览 → 必须立刻回落收缩态。
        let staysWithoutPointer = keepsExpandedWithoutHoverNow || isSettingsLivePreview
        for overlay in overlays {
            let next: Bool
            if !overlay.isExpanded || isExternalPointerToolActive {
                next = false
            } else if holds {
                next = true
            } else {
                var interactive = false
                var retention = false
                if let geo = overlay.geometry {
                    let hit = pointerIslandHit(
                        mouse: mouse,
                        geometry: geo,
                        expanded: true,
                        panelSizeOverride: overlay.panelSize
                    )
                    interactive = hit.interactive
                    retention = hit.retention
                }
                var onIsland = interactive || retention
                // 指针在设置窗上：只有真正落在岛面板内才算在岛上；岛实时预览的样张不收点击，一律不算。
                if pointerOverSettings {
                    onIsland = interactive && !isSettingsLivePreview
                }
                next = onIsland || (!staysWithoutPointer && overlay.expandedByPointer)
            }
            guard next != overlay.expandedByPointer else { continue }
            overlay.expandedByPointer = next
            overlay.refreshRoot(
                viewModel: viewModel,
                settings: settings,
                runtime: WidgetRuntime.shared
            )
            AppLog.warn("Island", next ? "本屏展开态：指针驱动" : "本屏回落收缩态", [
                "id": Int(overlay.displayID),
                "reason": reason,
                "panelH": Int(overlay.panelSize.height),
                "notchH": Int(overlay.geometry?.notchHeight ?? 0)
            ])
        }
    }

    private func pollPointer() {
        syncPointerDrivenExpansion(reason: "poll")
        syncPointerInside()
        syncShellRenderHealth()
        guard viewModel.isVisibleOnDisplay else {
            // 隐藏时仍可能占着展开窗框，必须穿透，否则挡下方点击。
            setClickThrough(true, reason: "hidden")
            return
        }
        // 系统遮罩 / 全部屏被铺满：全局藏。仅部分屏全屏时继续轮询未藏的屏。
        let anyOverlayInteractive = overlays.contains { !$0.hidesForFullscreen }
        guard anyOverlayInteractive else {
            setClickThrough(true, reason: "fullscreenHidden")
            return
        }
        guard !overlays.isEmpty else {
            setClickThrough(true, reason: "noOverlays")
            return
        }

        let mouse = NSEvent.mouseLocation

        // 取色 / OCR：整窗强制穿透，且不因悬停展开。
        if isExternalPointerToolActive {
            isPointerOverIsland = false
            pointerFocusDisplayID = nil
            setClickThrough(true, reason: "externalPointerTool")
            return
        }

        // 多屏：优先指针所在屏的岛命中，禁止主屏大面板误吃外接屏悬停。
        let pointerScreenOverlay = overlays.first { $0.screen?.frame.contains(mouse) == true }
        var hits: [(overlay: IslandOverlaySession, hit: IslandPointerHit)] = []
        for overlay in overlays {
            guard !overlay.hidesForFullscreen, let geo = overlay.geometry else { continue }
            let hit = pointerIslandHit(
                mouse: mouse,
                geometry: geo,
                expanded: overlay.isExpanded,
                panelSizeOverride: overlay.panelSize
            )
            if hit.interactive || hit.retention {
                hits.append((overlay, hit))
            }
        }
        let focusedHit =
            hits.first { $0.overlay.displayID == pointerScreenOverlay?.displayID }
            ?? hits.first
        if let focused = focusedHit {
            pointerFocusDisplayID = focused.overlay.displayID
        } else if let screenHit = pointerScreenOverlay {
            pointerFocusDisplayID = screenHit.displayID
        }
        guard let geometry = focusedHit?.overlay.geometry
            ?? overlays.first(where: { $0.displayID == pointerFocusDisplayID })?.geometry
            ?? overlays.first?.geometry
        else {
            setClickThrough(true, reason: "noGeometry")
            return
        }

        // 久坐 / 会议等常驻 tip：禁止停在收起 + 刘海可点区（右翼 +10m / 入会点穿）。
        let noticeSlots = IslandNoticeCenter.shared.slots
        let pointerOverSettings = MenuBarController.shared?.isPointerOverPresentedSettings(mouse) == true
        let focusOverlayExpanded = focusedHit?.overlay.isExpanded ?? false
        if IslandExpandedPanelPolicy.shouldForceStickyNoticeExpand(
            isExpanded: focusOverlayExpanded || anyOverlayExpanded,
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
        // 翼 tip 壳宽 = 内容宽（`IslandNotchWingTipRow` 贴内容排布，Preference 上报），
        // 不再抬回预备双翼宽：抬宽只会露出两片空黑翼。

        // 设置窗与展开岛常在屏幕上方重叠；命中设置窗时必须穿透，否则关闭按钮/输入会被岛吞掉。
        // 例外：指针落在**已展开**的岛面板内 —— 岛画在设置窗之上，点击就该给岛。
        // 否则媒体展开态的播放 / 切歌 / 队列 / 路由钮全部点不到（表现为「展开后按钮点不动」）。
        // 指针移出面板即恢复穿透，设置窗可点区仍由 HitTest→nil 漏点。
        let pointerOnExpandedPanel: Bool = {
            // 设置页「岛实时预览」钉住展开的是假数据样张，点击仍须落到设置窗。
            guard !isSettingsLivePreview else { return false }
            let overlay = focusedHit?.overlay
                ?? overlays.first(where: { $0.displayID == pointerFocusDisplayID })
            guard let overlay, overlay.isExpanded else { return false }
            return pointerIslandHit(
                mouse: mouse,
                geometry: geometry,
                expanded: true,
                panelSizeOverride: overlay.panelSize
            ).interactive
        }()
        isPointerOnExpandedPanel = pointerOnExpandedPanel
        // 用 isSettingsPresented（非仅 session）：开窗同步标记、关窗先清标记，避免竞态假死。
        if IslandExpandedPanelPolicy.shouldPassThroughToSettings(
            pointerOverSettings: pointerOverSettings,
            pointerOnExpandedPanel: pointerOnExpandedPanel
        ) {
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

        // 可点 / 保展开都以焦点屏可视面板为准；几何外扩为 0，离开后靠短延迟防抖。
        let fallbackOverlay = overlays.first(where: { $0.displayID == pointerFocusDisplayID })
            ?? overlays.first
        let hit = focusedHit?.hit ?? pointerIslandHit(
            mouse: mouse,
            geometry: geometry,
            expanded: fallbackOverlay?.isExpanded ?? false,
            panelSizeOverride: fallbackOverlay?.panelSize
        )
        let overInteractive = hit.interactive
        let overRetention = hit.retention
        let fileDrag = Self.isFileDragInProgress()
        // 拖文件松手边沿：未入舱则强收 + 冷却，防止大岛留着 / 回头再开。
        if wasFileDragInProgress, !fileDrag {
            handleShelfFileDragMouseUp(mouse: mouse, geometry: geometry)
        }
        wasFileDragInProgress = fileDrag
        // 货架日常走控制中心底栏，不再依赖已隐藏的库卡开关；磁吸拖放仍可临时上岛。
        let shelfEnabled = true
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
                ControlDeckSettings.shared.clearShelfForcedForIslandDrop(reason: "unpin")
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
            // 设置预览共享：任一屏未展则整批 expand。
            if !overlays.allSatisfy(\.isExpanded) {
                expand(reason: "settingsPreview")
            }
            return
        }

        // 拖文件进入磁吸区 / 投放区：提前展开，松手点落在面板中部，躲开顶边调度中心。
        let focusLocalExpanded = focusedHit?.overlay.isExpanded
            ?? (fallbackOverlay?.isExpanded ?? false)
        if shelfHold {
            collapseWorkItem?.cancel()
            collapseWorkItem = nil
            if !focusLocalExpanded {
                islandExpandedForShelfFileDrag = true
                expand(reason: approach && !overRetention ? "shelfDropApproach" : "shelfDrop")
            } else if IslandExpandedPanelPolicy.isCollapsedSizedWhileExpanded(
                panel: (focusedHit?.overlay.panelSize ?? viewModel.panelSize),
                notch: CGSize(width: geometry.notchWidth, height: geometry.notchHeight),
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

        // 半岛双翼含计时时：计时翼只出操作钮，禁止开媒体大面板（左计时·右音乐 / 左下载·右计时）。
        // media 用 isActive（与 ContentView 双翼条件一致），勿仅靠 isVisiblyShowingCompact——
        // slots 尚未写成 .dual 时会误判，往音乐翼滑开媒体 / 收 morph。
        let focusTrailingDualVisible = IslandExpandedPanelPolicy.isFocusTrailingDualStandby(
            mediaVisible: MediaCompactPresence.isActive,
            downloadActive: DownloadCompactPresence.isActive,
            focusStandby: FocusTimerSession.shared.showsCompactStandby,
            hasNoticePayload: noticeSlots.hasNoticePayload
        )
        let focusWingSide = IslandExpandedPanelPolicy.focusWingSide(from: noticeSlots.resolvedLayout)
            ?? (DownloadCompactPresence.isActive ? .trailing : .leading)
        // 悬停展开态下本屏壳已加宽：命中须用加宽后的面板，否则新露出的按钮落在热区外（点空 / 误开媒体）。
        let hoverOverlay = focusedHit?.overlay ?? fallbackOverlay
        let hoverPanelSize = hoverOverlay?.panelSize ?? viewModel.panelSize
        let compactPanelOnScreen = geometry.panelFrameOnScreen(
            size: hoverPanelSize,
            horizontalOffset: currentPanelHorizontalOffset(
                panel: hoverPanelSize,
                notchWidth: geometry.notchWidth,
                isCapsulePresentation: geometry.isCapsulePresentation,
                hoverWingSide: hoverOverlay?.pointerWingSide
            )
        )
        let overFocusTrailingWing = IslandExpandedPanelPolicy.isPointerOverFocusTrailingWing(
            mouse: mouse,
            notchFrame: geometry.notchFrame,
            panelFrame: compactPanelOnScreen,
            focusTrailingDualVisible: focusTrailingDualVisible,
            focusWingSide: focusWingSide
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
            notchFrame: IslandCapsulePresentation.hoverNotchFrame(for: geometry),
            isFileDrag: false,
            fileDragApproachContainsMouse: false,
            hoverExpandSuppressed: hoverExpandSuppressed
        )
        // 胶囊收起：播放中即可悬停展开（`canOpenExpandedFromPointer`）；勿只认 isVisiblyShowingCompact。
        let mediaCompactForHover = MediaCompactPresence.isActive
            ? MediaCompactPresence.canOpenExpandedFromPointer
            : MediaCompactPresence.isVisiblyShowingCompact
        let localExpanded = focusedHit?.overlay.isExpanded ?? false
        let wantCollapsedHoverExpand = !localExpanded
            && IslandExpandedPanelPolicy.shouldExpandCollapsedForMediaCompact(
                notchHover: notchHoverExpand,
                pointerOverCompactPanel: overInteractive,
                mediaCompactVisible: mediaCompactForHover,
                hoverExpandSuppressed: hoverExpandSuppressed,
                pointerOverFocusTrailingWing: overFocusTrailingWing
            )
        // 展开态跟保展开区；收起态跟可点区（含右专注翼操作钮、专注待命左右缘）。
        let pointerPresent = localExpanded ? overRetention : overInteractive
        // 外接在内置上方：指针进外接后焦点已切走，须收仍展开且指针已不在其保展开区的屏。
        let orphanExpanded = expandedOverlaysMissingPointerRetention(mouse: mouse)

        if pointerPresent {
            let wasPresent = isPointerOverIsland
            isPointerOverIsland = true
            if orphanExpanded.isEmpty {
                collapseWorkItem?.cancel()
                collapseWorkItem = nil
            } else if !keepsExpandedWithoutHoverNow, !dragHold, !shelfHold {
                // 已在排队则勿每帧 reset，否则永远到不了 collapse。
                scheduleCollapseIfNeeded(
                    reason: "orphanWhilePresent",
                    orphans: orphanExpanded
                )
            }
            if localExpanded, orphanExpanded.isEmpty {
                return
            }
            if localExpanded {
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

        if isPointerOverIsland {
            isPointerOverIsland = false
            if keepsExpandedWithoutHoverNow, anyOverlayExpanded {
                // 会议 tip / 专注终局：离开热区也不安排收起，岛保持全岛展开。
                collapseWorkItem?.cancel()
                collapseWorkItem = nil
            } else if localExpanded || anyOverlayExpanded {
                let retentionSize = viewModel.retentionPanelSize(
                    notchWidth: geometry.notchWidth,
                    notchHeight: geometry.notchHeight
                )
                AppLog.warn("Island", "指针离开保展开区，安排收起", [
                    "interactive": overInteractive,
                    "localExpanded": localExpanded,
                    "focusID": pointerFocusDisplayID.map { Int($0) } ?? -1,
                    "orphans": orphanExpanded.map { Int($0.displayID) },
                    "panelW": Int(viewModel.panelSize.width),
                    "panelH": Int(viewModel.panelSize.height),
                    "retentionW": Int(retentionSize.width),
                    "retentionH": Int(retentionSize.height),
                    "notchW": Int(geometry.notchWidth),
                    "notchH": Int(geometry.notchHeight),
                    "page": WidgetRuntime.shared.activeID ?? "nil",
                    "controlDeck": WidgetRuntime.shared.isControlDeckPage
                ])
                scheduleCollapse()
            }
            return
        }

        // 已不在「岛上」标记，但仍有展开屏且指针不在其保展开区（跨屏切走时常见）。
        if !orphanExpanded.isEmpty,
           !keepsExpandedWithoutHoverNow,
           !dragHold,
           !shelfHold
        {
            scheduleCollapseIfNeeded(
                reason: "orphanAway",
                orphans: orphanExpanded
            )
        }
    }

    /// 已有收起任务在排队时不重置计时，避免跨屏孤儿每帧 schedule 导致永远不收。
    private func scheduleCollapseIfNeeded(
        reason: String,
        orphans: [IslandOverlaySession]
    ) {
        if collapseWorkItem != nil { return }
        AppLog.warn("Island", "展开屏已无指针保展开，安排收起", [
            "reason": reason,
            "orphans": orphans.map { Int($0.displayID) },
            "focusID": pointerFocusDisplayID.map { Int($0) } ?? -1
        ])
        scheduleCollapse()
    }

    /// 已展开且指针不在该屏保展开区的浮层（多屏悬停收起目标）。
    private func expandedOverlaysMissingPointerRetention(mouse: NSPoint) -> [IslandOverlaySession] {
        overlays.filter { overlay in
            guard let geo = overlay.geometry else { return false }
            // 展开屏若 overlay.panelSize 仍停在待命矮框，改用 live VM，避免误判孤儿 + 保展开刷屏。
            let panelOverride: CGSize = {
                if overlay.isExpanded,
                   viewModel.panelSize.height > overlay.panelSize.height + 0.5
                {
                    return viewModel.panelSize
                }
                return overlay.panelSize
            }()
            let inRetention = pointerIslandHit(
                mouse: mouse,
                geometry: geo,
                expanded: true,
                panelSizeOverride: panelOverride
            ).retention
            return IslandDisplayPolicy.shouldCollapseExpandedOverlayMissingPointer(
                isExpanded: overlay.isExpanded,
                pointerInRetention: inRetention,
                keepsExpandedWithoutHover: keepsExpandedWithoutHoverNow
            )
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
            let localExpanded = focusedOverlay?.isExpanded
                ?? overlays.first(where: { $0.displayID == pointerFocusDisplayID })?.isExpanded
                ?? false
            if !localExpanded {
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
        ControlDeckSettings.shared.clearShelfForcedForIslandDrop(reason: reason)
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
        let localExpanded = focusedOverlay?.isExpanded
            ?? overlays.first(where: { $0.displayID == pointerFocusDisplayID })?.isExpanded
            ?? anyOverlayExpanded
        let forceCollapse = IslandExpandedPanelPolicy.shouldForceCollapseAfterShelfFileDragMouseUp(
            hadShelfFileDragExpand: hadExpand,
            dropCompletedRecently: dropDone,
            isExpanded: localExpanded,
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
            applyWindowLevel(
                NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.popUpMenuWindow)) + 1),
                orderFront: true
            )
            AppLog.debug("Island", "货架拖入：抬高窗口层级")
        } else if isCaptureOverlayElevated {
            // 采集覆盖层仍在：保持高于遮罩，勿掉回 resting。
            applyWindowLevel(
                NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)) + 1),
                orderFront: false
            )
            AppLog.debug("Island", "货架拖入结束：仍保持采集遮罩抬高层级")
        } else {
            applyWindowLevel(islandRestingLevel, orderFront: false)
            AppLog.debug("Island", "货架拖入：恢复窗口层级")
        }
    }

    private func setCaptureOverlayElevation(_ elevated: Bool) {
        guard isCaptureOverlayElevated != elevated else { return }
        isCaptureOverlayElevated = elevated
        if elevated {
            let level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)) + 1)
            applyWindowLevel(level, orderFront: true)
            AppLog.warn("Island", "采集遮罩：岛窗抬到遮罩之上", [
                "level": level.rawValue
            ])
        } else if isShelfDragElevated {
            applyWindowLevel(
                NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.popUpMenuWindow)) + 1),
                orderFront: false
            )
            AppLog.debug("Island", "采集结束：仍保持货架拖入层级")
        } else {
            applyWindowLevel(islandRestingLevel, orderFront: false)
            AppLog.warn("Island", "采集遮罩：岛窗恢复 resting 层级")
        }
    }

    private func applyWindowLevel(_ level: NSWindow.Level, orderFront: Bool) {
        for overlay in overlays {
            overlay.window.level = level
            if orderFront {
                overlay.window.orderFrontRegardless()
            }
        }
    }

    /// `true` = 整窗点击穿透到下层 App；悬停进入可交互区后再关闭穿透。
    /// 多屏：关穿透时仅焦点屏接收事件，其它屏保持穿透。
    private func setClickThrough(_ enabled: Bool, reason: String) {
        let focusID = pointerFocusDisplayID ?? overlays.first?.displayID
        // 媒体玻璃展开：禁止开穿透。`ignoresMouseEvents=true` 时系统 Liquid Glass
        // 会按「窗上无指针」发灰（移入黑、移出灰）；可点区外仍靠 hitTest→nil 漏点。
        let holdMediaGlass = shouldHoldKeyForMediaGlass
        let wantIgnore = enabled && !holdMediaGlass
        if enabled, holdMediaGlass {
            stabilizeMediaGlassKeyIfNeeded(reason: "clickThroughHold:\(reason)")
        }
        var changed = false
        for overlay in overlays {
            let ignore: Bool
            if wantIgnore {
                ignore = true
            } else {
                ignore = overlay.displayID != focusID
            }
            if overlay.window.ignoresMouseEvents != ignore {
                overlay.window.ignoresMouseEvents = ignore
                changed = true
            }
        }
        guard changed else { return }
        if enabled, holdMediaGlass {
            AppLog.warn("Overlay", "媒体玻璃展开中保持收事件（防玻璃发灰）", [
                "reason": reason,
                "key": window.isKeyWindow
            ])
        }
        // 关穿透：只收鼠标，禁止 activate（会议 tip 贴顶时指针常扫过，一悬停就抢前台）。
        // 开穿透：立刻 resignKey + 降 accessory，否则常驻展开会把键盘粘在 Ridge 上。
        if wantIgnore, IslandFocusPolicy.shouldResignKeyWhenEnablingClickThrough {
            releaseIslandKeyboardFocusIfNeeded(reason: "clickThroughOn:\(reason)")
        } else if !wantIgnore, IslandFocusPolicy.shouldActivateAppWhenDisablingClickThrough {
            ensureIslandInteractionReady(reason: "clickThroughOff:\(reason)")
        } else if !wantIgnore {
            AppLog.debug("Overlay", "关闭穿透但不抢前台", [
                "reason": reason,
                "expanded": viewModel.isExpanded,
                "focus": focusID.map { Int($0) } ?? -1,
                "appActive": NSApp.isActive
            ])
            // 悬停关上穿透时也稳一下媒体玻璃 key（不必等用户点）。
            stabilizeMediaGlassKeyIfNeeded(reason: "clickThroughOff:\(reason)")
        }
        AppLog.debug("Overlay", wantIgnore ? "开启点击穿透" : "关闭点击穿透", [
            "reason": reason,
            "overlays": overlays.count,
            "focus": focusID.map { Int($0) } ?? -1,
            "mediaGlassHold": holdMediaGlass
        ])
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

    /// 曾用于 Liquid Glass 稳色；实心黑底后恒为 false（保留调用点以免大段拆线）。
    private var shouldHoldKeyForMediaGlass: Bool {
        guard MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect else { return false }
        // 形态只有两态（PRODUCT §2.1）：只有指针驱动的展开才画玻璃；程序展开的提示是实心黑，不占 key。
        // `ignoresMouseEvents=true` 时系统 Liquid Glass 按「窗上无指针」发灰，
        // 所以玻璃在屏时必须保持收事件。
        return overlays.contains { $0.isExpanded && $0.expandedByPointer }
    }

    /// 展开成功即钉住 key window：绕开媒体页 guard，只要指针驱动的展开就让对应窗成为 key。
    /// 避免首次要点一下才让玻璃 / 边框进到 hover 态。
    /// 同时在 policy 非 accessory 且无外部指针/设置窗时 activate App——
    /// Liquid Glass 需 App active + window key 才显示正确的玻璃质感。
    private func forceExpandedOverlayToKey(reason: String) {
        // 诊断：展开瞬间的玻璃相关状态全量落日志，用于定位「悬停展开无玻璃、点一下才有」。
        let expandedOverlays = overlays.filter(\.isExpanded)
        AppLog.warn("Overlay", "展开瞬间玻璃诊断", [
            "reason": reason,
            "activeID": WidgetRuntime.shared.activeID ?? "nil",
            "glassEffect": MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect,
            "holdMediaGlass": shouldHoldKeyForMediaGlass,
            "settingsSession": isSettingsSessionActive,
            "externalTool": isExternalPointerToolActive,
            "appActive": NSApp.isActive,
            "policy": NSApp.activationPolicy().rawValue,
            "overlays": expandedOverlays.map {
                "key=\($0.window.isKeyWindow) ignore=\($0.window.ignoresMouseEvents) vis=\($0.window.isVisible) alpha=\($0.window.alphaValue) pointer=\($0.expandedByPointer)"
            }.joined(separator: " | ")
        ])
        if isExternalPointerToolActive { return }
        if MenuBarController.shared?.isPointerOverPresentedSettings() == true { return }
        // makeKeyOnly 不 activate，设置窗开着也安全（不会把设置窗顶到最前）。
        // 之前这里 early-return 导致设置页打开时岛窗拿不到 key → 玻璃发灰，点一下才有。
        for overlay in overlays where overlay.isExpanded && overlay.expandedByPointer {
            IslandInteractionFocus.makeKeyOnly(
                window: overlay.window,
                reason: "expandKey:\(reason)"
            )
        }
        AppLog.debug("Overlay", "展开后钉 key", [
            "reason": reason,
            "expandedOverlays": overlays.filter(\.isExpanded).count,
            "isKey": window.isKeyWindow
        ])
    }

    /// 媒体玻璃稳色（仅 `expandedFrostedUsesSwiftUIGlassEffect` 开启时）；实色黑底直接跳过。
    private func stabilizeMediaGlassKeyIfNeeded(reason: String) {
        guard shouldHoldKeyForMediaGlass else { return }
        if isExternalPointerToolActive { return }
        if MenuBarController.shared?.isPointerOverPresentedSettings() == true { return }
        for overlay in overlays where overlay.isExpanded && overlay.expandedByPointer {
            IslandInteractionFocus.makeKeyOnly(
                window: overlay.window,
                reason: "mediaGlass:\(reason)"
            )
        }
    }

    /// 指针离开可点区 / 收起：交还 key，避免其它 App 点不进输入框。
    private func releaseIslandKeyboardFocusIfNeeded(reason: String) {
        if isSettingsSessionActive { return }
        if MenuBarController.shared?.settingsWindow != nil { return }
        // 媒体玻璃仍在屏：禁止因穿透 resignKey（移出变灰、移入变黑）。
        if shouldHoldKeyForMediaGlass {
            AppLog.warn("Overlay", "媒体玻璃展开中跳过 resignKey", [
                "reason": reason,
                "key": window.isKeyWindow
            ])
            // 再钉一次 key，避免别处已卸焦后穿透路径把它晾成灰。
            stabilizeMediaGlassKeyIfNeeded(reason: "holdThroughResign:\(reason)")
            return
        }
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
        expanded: Bool,
        panelSizeOverride: CGSize? = nil
    ) -> IslandPointerHit {
        let panel = {
            if let override = panelSizeOverride, override.width > 1, override.height > 1 {
                return override
            }
            return viewModel.panelSize
        }()
        // 保展开用「稳定大面板」尺寸，避免 Preference 误缩成刘海后下半截一移就收。
        let notch = CGSize(width: geometry.notchWidth, height: geometry.notchHeight)
        let retentionSize = IslandExpandedPanelPolicy.resolvedRetentionPanelSize(
            panel: panel,
            stable: viewModel.lastStableExpandedPanelSize,
            notch: notch,
            isExpanded: expanded
        )
        // 翼 tip（通知或专注终局）：可点区至少预备双翼宽，避免右翼控件点穿。
        let noticeSlots = IslandNoticeCenter.shared.slots
        let focusCompletedWing = WidgetRuntime.shared.activeID == FocusTimerWidget.manifest.id
            && FocusTimerSession.shared.phase == .completed
        let interactivePanel = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
            current: panel,
            notchWidth: geometry.notchWidth,
            notchHeight: geometry.notchHeight,
            usesNotchWingChrome: noticeSlots.anyUsesNotchWingChrome || focusCompletedWing,
            wingWidth: focusCompletedWing
                ? FocusTimerContentSize.completedWingWidth
                : noticeSlots.wingTipPreparedWingWidth,
            focusCompletedFlush: focusCompletedWing,
            isCapsulePresentation: geometry.isCapsulePresentation
        )
        let panelOffsetX = currentPanelHorizontalOffset(
            panel: interactivePanel,
            notchWidth: geometry.notchWidth,
            isCapsulePresentation: geometry.isCapsulePresentation,
            hoverWingSide: overlayHoverWingSide(for: geometry)
        )
        let retentionOffsetX = currentPanelHorizontalOffset(
            panel: retentionSize,
            notchWidth: geometry.notchWidth,
            isCapsulePresentation: geometry.isCapsulePresentation,
            hoverWingSide: overlayHoverWingSide(for: geometry)
        )
        var pageBody = geometry.panelFrameOnScreen(size: interactivePanel, horizontalOffset: panelOffsetX)
        var retentionBody = geometry.panelFrameOnScreen(size: retentionSize, horizontalOffset: retentionOffsetX)
        // 悬停轮询恒以「若展开」探保展开区；岛未真正展开时尺寸差属正常，不记日志（否则空闲也每秒刷 warn）。
        if retentionSize != panel, expanded, anyOverlayExpanded {
            let now = Date()
            if now.timeIntervalSince(lastRetentionMismatchLogAt) > 0.8 {
                lastRetentionMismatchLogAt = now
                AppLog.warn("Island", "保展开改用稳定面板尺寸", [
                    "panelW": Int(panel.width),
                    "panelH": Int(panel.height),
                    "stableW": Int(retentionSize.width),
                    "stableH": Int(retentionSize.height),
                    "deltaW": Int(retentionSize.width - panel.width),
                    "deltaH": Int(retentionSize.height - panel.height)
                ])
            }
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

        let hoverNotch = IslandCapsulePresentation.hoverNotchFrame(for: geometry)
        let retentionFrame = IslandExpandedPanelPolicy.retentionFrame(
            notchFrame: hoverNotch,
            panelFrame: retentionBody,
            expanded: expanded
        )
        // 收起态可点区须含可见小岛两翼并外扩；过紧时右计时翼 morph 会因穿透误收。
        // 展开态保展开见 retention；可点仍跟面板略外扩。
        // 胶囊空闲：合成热区外扩，避免 alpha=0 时难悬停展开控制台 / 媒体。
        let interactiveFrame: CGRect = {
            if expanded {
                return pageBody
                    .insetBy(dx: -2, dy: -2)
                    .union(IslandExpandedPanelPolicy.hoverExpandFrame(notchFrame: hoverNotch))
            }
            return IslandExpandedPanelPolicy.collapsedInteractiveFrame(
                panelFrame: pageBody,
                notchFrame: hoverNotch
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
            let mouse = NSEvent.mouseLocation
            // 设置窗盖住岛展开区时，不算「还在岛上」（否则设计页永远收不起来）。
            // 例外同轮询：指针就在已展开的面板内（面板画在设置窗之上），不得误收。
            if self.isPointerOverSettingsWindow(mouse), !self.isPointerOnExpandedPanel {
                self.isPointerOverIsland = false
                AppLog.info("Island", "收起前复查：指针在设置窗", ["reason": "hoverEnd"])
                self.collapse(reason: "hoverEnd")
                return
            }
            let orphans = self.expandedOverlaysMissingPointerRetention(mouse: mouse)
            if orphans.isEmpty {
                self.isPointerOverIsland = true
                AppLog.debug("Island", "收起前复查：展开屏均仍有指针，取消收起", [
                    "focusID": self.pointerFocusDisplayID.map { Int($0) } ?? -1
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
                "orphans": orphans.map { Int($0.displayID) },
                "focusID": self.pointerFocusDisplayID.map { Int($0) } ?? -1,
                "panelW": Int(self.viewModel.panelSize.width),
                "panelH": Int(self.viewModel.panelSize.height),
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

    /// 按设置选中屏创建 / 回收浮层，并安装 Hosting。
    private func syncOverlays(reason: String) {
        // 用户点选挂窗时勿再 reconcile 回写 selectedDisplayIDs，否则会连环 sink → 反复建拆浮层。
        if IslandDisplayPolicy.shouldReconcileSelectedDisplays(onRelayoutReason: reason) {
            settings.reconcileSelectedDisplaysWithOnline()
        }
        let targets = IslandDisplayPolicy.resolveTargets(
            selectedIDs: settings.selectedDisplayIDs
        )
        let wanted = Set(targets.map { $0.1.screenID })
        // 回收已不需要的屏。
        for overlay in overlays where !wanted.contains(overlay.displayID) {
            AppLog.warn("Island", "回收浮层", [
                "id": Int(overlay.displayID),
                "reason": reason
            ])
            overlay.tearDown()
        }
        overlays.removeAll { !wanted.contains($0.displayID) }

        let hasCompactResident =
            MediaCompactPresence.isActive
            || FocusTimerSession.shared.showsCompactStandby
            || DownloadCompactPresence.isActive
        let hasNotice = IslandNoticeCenter.shared.slots.hasNoticePayload
        // tip 共享展开：加回的屏应跟已展开兄弟同态，避免勾选后外接还是收起空岛。
        let anySiblingExpanded = overlays.contains(where: \.isExpanded)
        let inheritPanel = overlays.first(where: { $0.isExpanded && $0.panelSize.width > 1 })?.panelSize
            ?? (hasCompactResident || hasNotice ? viewModel.panelSize : nil)

        for (screen, geometry) in targets {
            let id = geometry.screenID
            let session: IslandOverlaySession
            if let existing = overlays.first(where: { $0.displayID == id }) {
                session = existing
                let geometryChanged =
                    session.geometry?.notchWidth != geometry.notchWidth
                    || session.geometry?.notchHeight != geometry.notchHeight
                    || session.geometry?.isCapsulePresentation != geometry.isCapsulePresentation
                    || session.geometry?.topGap != geometry.topGap
                session.screen = screen
                session.geometry = geometry
                // 已有浮层：勾选只改集合时几何通常不变，禁止无意义 refreshRoot 闪一下。
                // 其它 reason（屏参 / 主题等）仍刷新。
                if IslandDisplayPolicy.shouldRefreshExistingOverlayRoot(
                    reason: reason,
                    geometryChanged: geometryChanged
                ) {
                    session.refreshRoot(
                        viewModel: viewModel,
                        settings: settings,
                        runtime: WidgetRuntime.shared
                    )
                }
            } else {
                session = IslandOverlaySession(displayID: id)
                session.wingAlignment.onChange = { [weak self] in
                    self?.updateInteractiveFrame()
                }
                // 胶囊空闲才藏黑条；已有 tip / 待命时首帧必须可见。
                let initialHide = IslandDisplayPolicy.shouldInitiallyHideCapsuleIdle(
                    isCapsule: geometry.isCapsulePresentation,
                    hasNotice: hasNotice,
                    hasCompactResident: hasCompactResident
                )
                session.hidesIdleVisual = initialHide
                if IslandDisplayPolicy.shouldInheritExpandedOnNewOverlay(
                    hasNotice: hasNotice,
                    anySiblingExpanded: anySiblingExpanded
                ) {
                    session.isExpanded = true
                }
                if let inheritPanel, inheritPanel.width > 1, inheritPanel.height > 1 {
                    session.panelSize = inheritPanel
                } else {
                    session.panelSize = geometry.compactSize
                }
                session.screen = screen
                session.geometry = geometry
                let root = IslandContentView(
                    viewModel: viewModel,
                    settings: settings,
                    runtime: WidgetRuntime.shared,
                    overlayUsesCapsule: geometry.isCapsulePresentation,
                    overlayNotchHeight: geometry.notchHeight,
                    overlayNotchWidth: geometry.notchWidth,
                    overlayHidesIdleVisual: initialHide,
                    overlayHidesForFullscreen: false,
                    overlayIsExpanded: session.isExpanded,
                    overlayPanelSize: session.panelSize,
                    overlayWingAlignment: session.wingAlignment
                )
                session.installHosting(
                    rootView: root,
                    onHorizontalPageSwipe: { [weak self] offset in
                        self?.commitPageSwipe(offset: offset, source: "hostingScroll")
                    },
                    panTarget: self,
                    panAction: #selector(handlePagePan(_:))
                )
                session.window.alphaValue = initialHide ? 0 : 1
                overlays.append(session)
                if islandRestingLevelStorage == nil {
                    islandRestingLevelStorage = session.window.level
                }
                AppLog.warn("Island", "新建浮层", [
                    "id": Int(id),
                    "capsule": geometry.isCapsulePresentation,
                    "initialHide": initialHide,
                    "inheritExpanded": session.isExpanded,
                    "topGap": geometry.topGap,
                    "reason": reason,
                    "selected": settings.selectedDisplayIDs.map { Int($0) }
                ])
                session.refreshRoot(
                    viewModel: viewModel,
                    settings: settings,
                    runtime: WidgetRuntime.shared
                )
            }
        }

        // 稳定顺序：主屏优先，其余按 id。
        overlays.sort { a, b in
            let aMain = a.screen == NSScreen.main
            let bMain = b.screen == NSScreen.main
            if aMain != bMain { return aMain && !bMain }
            return a.displayID < b.displayID
        }

        if let focus = pointerFocusDisplayID,
           !overlays.contains(where: { $0.displayID == focus })
        {
            pointerFocusDisplayID = overlays.first?.displayID
        }

        updatePagePanEnabled()
        AppLog.warn("Island", "浮层已同步", [
            "reason": reason,
            "count": overlays.count,
            "ids": overlays.map { Int($0.displayID) },
            "selected": settings.selectedDisplayIDs.map { Int($0) }
        ])
    }

    /// 多页时可横滑翻页（含多个控制台模块页）；单页 / 瞬时通知页关掉，避免抢按钮或滑走提示。
    private func updatePagePanEnabled() {
        let runtime = WidgetRuntime.shared
        let multi = runtime.pageIDs.count > 1 && !runtime.isTransientNoticePage
        for overlay in overlays {
            overlay.pagePanRecognizer?.isEnabled = multi
        }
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
        syncOverlays(reason: reason)
        guard let primary = overlays.first, let geometry = primary.geometry else {
            viewModel.isVisibleOnDisplay = false
            viewModel.usesCapsulePresentation = false
            for overlay in overlays {
                overlay.window.orderOut(nil)
            }
            AppLog.warn("Island", "无可用屏几何，岛窗口已隐藏（可走菜单栏）", [
                "reason": reason,
                "selected": settings.selectedDisplayIDs.count
            ])
            return
        }

        // ViewModel 几何以焦点屏 / 主浮层为准；各窗框与 Content 呈现仍用各自 geometry。
        let focusGeometry = focusedOverlay?.geometry ?? geometry
        viewModel.notchHeight = focusGeometry.notchHeight
        viewModel.notchWidth = focusGeometry.notchWidth
        viewModel.usesCapsulePresentation = focusGeometry.isCapsulePresentation
        viewModel.isVisibleOnDisplay = true
        viewModel.maxExpandedWidth = focusGeometry.maxExpandedWidth
        // 有待命内容时勿用「焦点屏刘海/胶囊」压掉共享 panelSize（外接焦点会把内置音乐岛压窄）。
        let hasCompactResident =
            MediaCompactPresence.isActive
            || FocusTimerSession.shared.showsCompactStandby
            || DownloadCompactPresence.isActive
        if !viewModel.isExpanded, !hasCompactResident {
            viewModel.panelSize = focusGeometry.compactSize
        }
        AppLog.warn("Notch", "对齐岛几何", [
            "reason": reason,
            "overlays": overlays.count,
            "primary": Int(geometry.screenID),
            "capsule": viewModel.usesCapsulePresentation,
            "hasNotch": geometry.hasNotch,
            "topGap": geometry.topGap,
            "notchW": geometry.notchWidth,
            "notchH": geometry.notchHeight,
            "panelW": Int(viewModel.panelSize.width),
            "panelH": Int(viewModel.panelSize.height),
            "expanded": viewModel.isExpanded
        ])
        // 先结算空闲隐藏，再占位 orderFront，杜绝空黑胶囊首帧。
        refreshCapsuleIdleVisual(reason: reason)
        applyWindowFrame(animated: false)
        updateVisibility()
    }

    /// 空闲：无 tip / 无待命内容时藏空黑岛（窗 alpha=0，热区仍在；胶囊与有刘海屏一律）。
    /// 有控制台等常驻页 → 悬停可展开；纯空态悬停不展开（`allowsHoverExpand`）。
    /// 多屏：按本屏 `isExpanded` 结算，勿用全局 OR 把未展开的外接也揭开。
    private func refreshCapsuleIdleVisual(reason: String) {
        let hasCompact =
            MediaCompactPresence.isActive
            || FocusTimerSession.shared.showsCompactStandby
            || DownloadCompactPresence.isActive
        let hasNotice = IslandNoticeCenter.shared.slots.hasNoticePayload
        var anyHide = false
        var changed = false
        var perOverlay: [[String: Any]] = []
        for overlay in overlays {
            let isCapsule = overlay.geometry?.isCapsulePresentation == true
            let topGap = overlay.geometry?.topGap ?? -1
            let expandedForHide = IslandCapsulePresentation.effectiveExpandedForIdleHide(
                isExpanded: overlay.isExpanded,
                hasNotice: hasNotice,
                hasCompactResident: hasCompact,
                pointerOverIsland: isPointerOverIsland && overlay.displayID == pointerFocusDisplayID,
                settingsLivePreview: isSettingsLivePreview
            )
            let hide = IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: isCapsule,
                isExpanded: expandedForHide,
                hasNotice: hasNotice,
                hasCompactResident: hasCompact
            )
            if hide { anyHide = true }
            let before = overlay.hidesIdleVisual
            if before != hide {
                overlay.hidesIdleVisual = hide
                changed = true
                overlay.refreshRoot(
                    viewModel: viewModel,
                    settings: settings,
                    runtime: WidgetRuntime.shared
                )
            }
            perOverlay.append([
                "id": Int(overlay.displayID),
                "capsule": isCapsule,
                "topGap": topGap,
                "localExpanded": overlay.isExpanded,
                "expandedForHide": expandedForHide,
                "hideBefore": before,
                "hide": hide,
                "alpha": overlay.window.alphaValue
            ])
        }
        viewModel.hidesCapsuleIdleVisual = anyHide
        updateVisibility()
        if changed {
            updateInteractiveFrame()
        }
        AppLog.warn("Island", "胶囊空闲可视结算", [
            "reason": reason,
            "changed": changed,
            "anyHide": anyHide,
            "anyExpanded": anyOverlayExpanded,
            "pointer": isPointerOverIsland,
            "settingsPreview": isSettingsLivePreview,
            "notice": hasNotice,
            "compact": hasCompact,
            "media": MediaCompactPresence.isActive,
            "focus": FocusTimerSession.shared.showsCompactStandby,
            "download": DownloadCompactPresence.isActive,
            "overlays": overlays.count,
            "detail": String(describing: perOverlay)
        ])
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
        _ = animated // 窗体尺寸不跟宽度做 AppKit 动画，避免与 SwiftUI 面板抢裁切。
        guard !overlays.isEmpty else { return }
        if let geometry {
            viewModel.maxExpandedWidth = geometry.maxExpandedWidth
        }
        for overlay in overlays {
            guard let geometry = overlay.geometry else { continue }
            let frame = geometry.windowFrameOnScreen()
            overlay.applyWindowFrame(frame)
            if viewModel.isVisibleOnDisplay, !overlay.hidesForFullscreen {
                // 先写 alpha 再 orderFront，避免胶囊空闲黑条在 updateVisibility 前闪一帧。
                overlay.window.alphaValue = overlay.hidesIdleVisual ? 0 : 1
                overlay.window.orderFrontRegardless()
            } else if overlay.hidesForFullscreen {
                overlay.window.alphaValue = 0
                overlay.window.orderOut(nil)
            }
        }
        updateInteractiveFrame()
        AppLog.warn("Island", "窗口占位已更新", [
            "overlays": overlays.count,
            "panelW": Int(viewModel.panelSize.width),
            "panelH": Int(viewModel.panelSize.height),
            "expanded": viewModel.isExpanded,
            "detail": String(describing: overlays.map { o -> [String: Any] in
                [
                    "id": Int(o.displayID),
                    "capsule": o.geometry?.isCapsulePresentation == true,
                    "hide": o.hidesIdleVisual,
                    "alpha": o.window.alphaValue,
                    "w": Int(o.window.frame.width),
                    "h": Int(o.window.frame.height)
                ]
            })
        ])
    }

    /// 可点区按本屏 `isExpanded` / `panelSize` 结算。
    /// `expanded:` 仅兼容旧调用，**禁止**用来把其它屏一刀切成同一展开态。
    private func updateInteractiveFrame(expanded: Bool? = nil) {
        _ = expanded
        let noticeSlots = IslandNoticeCenter.shared.slots
        let focusCompletedWing = WidgetRuntime.shared.activeID == FocusTimerWidget.manifest.id
            && FocusTimerSession.shared.phase == .completed
        for overlay in overlays {
            guard let geometry = overlay.geometry else { continue }
            let windowFrame = overlay.window.frame
            let localExpanded = overlay.isExpanded
            let currentPanel: CGSize = {
                if localExpanded {
                    if overlay.panelSize.width > 1, overlay.panelSize.height > 1 {
                        return overlay.panelSize
                    }
                    if viewModel.panelSize.width > 1, viewModel.panelSize.height > 1 {
                        return viewModel.panelSize
                    }
                } else if overlay.panelSize.width > geometry.compactSize.width + 0.5
                    || overlay.panelSize.height > geometry.compactSize.height + 0.5
                {
                    // 收起待命双翼等：本屏已抬宽的 panelSize，勿退回裸刘海宽。
                    return overlay.panelSize
                }
                return geometry.compactSize
            }()
            // 展开 / 收起 / 待命一律以本屏为准；
            // 翼 tip（通知 / 专注终局）额外抬到预备双翼宽，保证右翼控件落在 HitTest 内。
            let panel = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
                current: currentPanel,
                notchWidth: geometry.notchWidth,
                notchHeight: geometry.notchHeight,
                usesNotchWingChrome: noticeSlots.anyUsesNotchWingChrome || focusCompletedWing,
                wingWidth: focusCompletedWing
                    ? FocusTimerContentSize.completedWingWidth
                    : noticeSlots.wingTipPreparedWingWidth,
                focusCompletedFlush: focusCompletedWing,
                isCapsulePresentation: geometry.isCapsulePresentation
            )
            let offsetX = currentPanelHorizontalOffset(
                panel: panel,
                notchWidth: geometry.notchWidth,
                isCapsulePresentation: geometry.isCapsulePresentation,
                hoverWingSide: overlay.pointerWingSide
            ) + overlay.wingAlignment.horizontalOffset
            let padX = localExpanded ? 0 : IslandExpandedPanelPolicy.collapsedInteractivePadX
            let padY = localExpanded ? 0 : IslandExpandedPanelPolicy.collapsedInteractivePadY
            let interactive = CGRect(
                x: (windowFrame.width - panel.width) / 2 + offsetX - padX,
                y: windowFrame.height - panel.height - padY,
                width: panel.width + padX * 2,
                height: panel.height + padY * 2
            )
            overlay.hitTestView.interactiveFrame = interactive
            overlay.window.interactiveFrameInWindow = interactive
        }
        AppLog.debug("Overlay", "可点区域已更新", [
            "anyExpanded": anyOverlayExpanded,
            "overlays": overlays.count,
            "local": overlays.map { ["id": Int($0.displayID), "exp": $0.isExpanded] as [String: Any] },
            "panelW": Int(viewModel.panelSize.width),
            "panelH": Int(viewModel.panelSize.height)
        ])
    }

    /// 收起态可见待命尺寸（音乐全岛 / 双翼 / 计时 / 裸刘海）。与 ContentView `compactSize` 对齐。
    /// `pointerInside` / `pointerWingSide`：悬停展开态（按钮出现 + 壳加宽）时按同口径镜像。
    static func collapsedStandbyPanelSize(
        for geo: NotchGeometry,
        pointerInside: Bool = false,
        pointerWingSide: IslandFlushWingStyle.Side? = nil
    ) -> CGSize {
        let slots = IslandNoticeCenter.shared.slots
        let height = NotchGeometry.compactPanelHeight(notchHeight: geo.notchHeight)
        let mediaFocusDual = MediaCompactPresence.isActive
            && FocusTimerSession.shared.showsCompactStandby
            && !DownloadCompactPresence.isActive
            && !slots.hasNoticePayload
        let downloadFocusDual = DownloadCompactPresence.isActive
            && FocusTimerSession.shared.showsCompactStandby
            && !MediaCompactPresence.isActive
            && !slots.hasNoticePayload
        let mediaDownloadDual = MediaCompactPresence.isActive
            && DownloadCompactPresence.isActive
            && !slots.hasNoticePayload
        let hoverWings = IslandHoverExpandedMetrics.dualWingWidths(
            base: slots.dualFlushWingWidth,
            layout: slots.resolvedLayout,
            hoverSide: pointerWingSide,
            context: IslandHoverExpandedMetrics.Context.current()
        )
        if case .dual = slots.resolvedLayout {
            return IslandChrome.preparedDualFlushPanelSize(
                notchWidth: geo.notchWidth,
                notchHeight: geo.notchHeight,
                rightIsOrb: slots.usesDualFlushWithRightOrb,
                wingWidth: hoverWings.leading,
                trailingWingWidth: hoverWings.trailing,
                isCapsulePresentation: geo.isCapsulePresentation
            )
        }
        if mediaFocusDual || downloadFocusDual || mediaDownloadDual {
            return IslandChrome.preparedDualFlushPanelSize(
                notchWidth: geo.notchWidth,
                notchHeight: geo.notchHeight,
                rightIsOrb: false,
                wingWidth: hoverWings.leading,
                trailingWingWidth: hoverWings.trailing,
                isCapsulePresentation: geo.isCapsulePresentation
            )
        }
        if FocusTimerSession.shared.showsCompactStandby,
           !MediaCompactPresence.isActive,
           !DownloadCompactPresence.isActive
        {
            let width: CGFloat = {
                if FocusTimerSession.shared.snapshot.isCountUp {
                    return NotchGeometry.focusTimerCountUpStandbyWidth(
                        notchWidth: geo.notchWidth,
                        isCapsulePresentation: geo.isCapsulePresentation
                    )
                }
                return NotchGeometry.focusTimerStandbyWidth(
                    remainingSeconds: FocusTimerSession.shared.snapshot.remainingSeconds,
                    extendStepMinutes: FocusTimerSettings.shared.extendStepMinutes,
                    notchWidth: geo.notchWidth,
                    isCapsulePresentation: geo.isCapsulePresentation
                )
            }()
            return CGSize(width: NotchGeometry.pixelAlign(width), height: height)
        }
        if DownloadCompactPresence.isActive {
            let settings = DownloadCompleteSettings.shared
            let phase = DownloadCompleteSession.shared.pending?.phase ?? .downloading
            return CGSize(
                width: NotchGeometry.pixelAlign(
                    NotchGeometry.downloadStandbyWidth(
                        phase: phase,
                        showsOpenShortcutChip: settings.keyboardShortcutEnabled,
                        shortcutLabel: settings.hotKey.displayString,
                        notchWidth: geo.notchWidth,
                        showsOpenActions: pointerInside,
                        isCapsulePresentation: geo.isCapsulePresentation
                    )
                ),
                height: height
            )
        }
        if MediaCompactPresence.isActive {
            return CGSize(
                width: NotchGeometry.pixelAlign(
                    NotchGeometry.mediaCompactPanelWidth(
                        notchWidth: geo.notchWidth,
                        isCapsulePresentation: geo.isCapsulePresentation
                    )
                ),
                height: height
            )
        }
        return geo.compactSize
    }

    /// 收起后清掉展开大面板残留，避免下一帧保展开 / 可点仍按旧大尺寸。
    private func syncCollapsedPanelSizesAfterCollapse(reason: String) {
        var changed = false
        for overlay in overlays where !overlay.isExpanded {
            guard let geo = overlay.geometry else { continue }
            let size = Self.collapsedStandbyPanelSize(for: geo)
            guard abs(size.width - overlay.panelSize.width) > 0.5
                || abs(size.height - overlay.panelSize.height) > 0.5
            else { continue }
            overlay.panelSize = size
            changed = true
        }
        if !anyOverlayExpanded, let focus = focusedOverlay?.geometry ?? overlays.first?.geometry {
            let size = Self.collapsedStandbyPanelSize(for: focus)
            if abs(size.width - viewModel.panelSize.width) > 0.5
                || abs(size.height - viewModel.panelSize.height) > 0.5
            {
                viewModel.panelSize = IslandPanelSizing.clamp(
                    size,
                    notchWidth: viewModel.notchWidth,
                    notchHeight: viewModel.notchHeight,
                    maxWidth: viewModel.maxExpandedWidth
                )
                changed = true
            }
        }
        if changed {
            AppLog.warn("Island", "收起后已同步待命面板尺寸", [
                "reason": reason,
                "anyExpanded": anyOverlayExpanded,
                "panelW": Int(viewModel.panelSize.width),
                "panelH": Int(viewModel.panelSize.height)
            ])
        }
    }

    /// 收起态双翼 / 仅计时 / 仅音乐：可点区不得窄于可见待命，否则右翼 morph 贴边误收。
    /// 多屏：只抬**未展开**各屏的 panelSize；另一屏悬停展开时仍须保证本屏双翼可点。
    private func ensureCollapsedCompactPanelSizeIfNeeded(geometry: NotchGeometry) {
        let collapsed = overlays.filter { !$0.isExpanded }
        guard !collapsed.isEmpty else { return }

        var changed = false
        for overlay in collapsed {
            guard let geo = overlay.geometry else { continue }
            let size = Self.collapsedStandbyPanelSize(for: geo)
            let needs =
                size.width - overlay.panelSize.width > 0.5
                || size.height - overlay.panelSize.height > 0.5
            guard needs else { continue }
            overlay.panelSize = size
            changed = true
        }
        guard changed else { return }
        AppLog.warn("Island", "收起待命可点区过窄，抬回可见宽", [
            "reason": "collapsedStandbyFloor",
            "collapsed": collapsed.count,
            "anyExpanded": anyOverlayExpanded,
            "focusW": Int(geometry.notchWidth)
        ])
        // 无屏展开时同步 VM，供 Preference / 日志；有屏展开时勿压掉展开尺寸。
        if !anyOverlayExpanded {
            let focusSize = collapsed.first(where: { $0.displayID == geometry.screenID })?.panelSize
                ?? collapsed.first?.panelSize
                ?? viewModel.panelSize
            viewModel.panelSize = IslandPanelSizing.clamp(
                focusSize,
                notchWidth: viewModel.notchWidth,
                notchHeight: viewModel.notchHeight,
                maxWidth: viewModel.maxExpandedWidth
            )
        }
        updateInteractiveFrame()
    }

    /// 「已复制」圆岛：内置贴刘海右侧，外接胶囊居中；双槽非对称左移；其它为 0。
    private func currentPanelHorizontalOffset(
        panel: CGSize,
        notchWidth: CGFloat? = nil,
        isCapsulePresentation: Bool? = nil,
        hoverWingSide: IslandFlushWingStyle.Side? = nil
    ) -> CGFloat {
        let slots = IslandNoticeCenter.shared.slots
        let capsule = isCapsulePresentation ?? viewModel.usesCapsulePresentation
        let notchW = notchWidth ?? viewModel.notchWidth
        let orbActive = slots.anyUsesNotchRightOrbChrome
            || IslandChrome.isNotchRightOrbPanelSize(panel)
        if orbActive {
            if capsule { return 0 }
            return IslandChrome.notchRightOrbCenterOffsetX(notchWidth: notchW)
        }
        if slots.usesDualFlushChrome {
            // 外接单 tip dualFlushSolo 已并成一颗，无水平偏。
            if capsule, case .fullNotice = slots.resolvedLayout {
                return 0
            }
            // 悬停侧加宽后中空仍须对准硬件刘海：左右翼宽按本屏指针所在侧结算。
            let wings = IslandHoverExpandedMetrics.dualWingWidths(
                base: slots.dualFlushWingWidth,
                layout: slots.resolvedLayout,
                hoverSide: hoverWingSide ?? focusedOverlay?.pointerWingSide,
                context: IslandHoverExpandedMetrics.Context.current()
            )
            return IslandChrome.dualFlushHorizontalOffsetX(
                rightIsOrb: slots.usesDualFlushWithRightOrb,
                wingWidth: wings.leading,
                trailingWingWidth: wings.trailing,
                isCapsulePresentation: capsule
            )
        }
        return 0
    }

    private func applyFullscreen(
        coveredDisplayIDs: Set<CGDirectDisplayID>,
        systemOverlay: Bool
    ) {
        // Dock「App」/ Siri 启动台：全部屏让路。绿钮/铺满：只藏被盖住的屏。
        var anyHide = false
        var changed = false
        for overlay in overlays {
            let covered = coveredDisplayIDs.contains(overlay.displayID)
            let hide = IslandFullscreenHidePolicy.shouldHideOverlay(
                displayIsFullscreenCovered: covered,
                systemOverlay: systemOverlay,
                hideInFullscreenSetting: settings.hideInFullscreen
            )
            if hide { anyHide = true }
            guard overlay.hidesForFullscreen != hide else { continue }
            overlay.hidesForFullscreen = hide
            changed = true
            overlay.refreshRoot(
                viewModel: viewModel,
                settings: settings,
                runtime: WidgetRuntime.shared
            )
        }
        // VM 旗标：全部屏都藏时才挡全局路径；部分屏全屏时外接仍可悬停。
        let allHidden = systemOverlay
            || (!overlays.isEmpty && overlays.allSatisfy(\.hidesForFullscreen))
        viewModel.isHiddenForFullscreen = allHidden
        if allHidden {
            collapseWorkItem?.cancel()
            isPointerOverIsland = false
            setClickThrough(true, reason: systemOverlay ? "systemOverlayHide" : "fullscreenHideAll")
            if viewModel.isExpanded {
                viewModel.collapse()
            }
        } else if anyHide, viewModel.isExpanded {
            // 仅部分屏全屏：若指针焦点屏被藏，收起共享展开态，避免外接空大岛。
            let focusHidden = overlays
                .first { $0.displayID == pointerFocusDisplayID }?
                .hidesForFullscreen == true
            if focusHidden, !isPointerOverIsland {
                collapseWorkItem?.cancel()
                viewModel.collapse()
                refreshCapsuleIdleVisual(reason: "fullscreenPartialCollapse")
            }
        }
        AppLog.warn("Overlay", anyHide || systemOverlay ? "遮罩隐藏岛" : "遮罩恢复岛", [
            "covered": coveredDisplayIDs.map { Int($0) },
            "systemOverlay": systemOverlay,
            "setting": settings.hideInFullscreen,
            "anyHide": anyHide,
            "allHidden": allHidden,
            "changed": changed
        ])
        updateVisibility()
    }

    private func updateVisibility() {
        guard viewModel.isVisibleOnDisplay else {
            setClickThrough(true, reason: "orderOut")
            for overlay in overlays {
                overlay.window.orderOut(nil)
            }
            AppLog.warn("Island", "浮层可见性更新", [
                "show": false,
                "reason": "notVisibleOnDisplay",
                "overlays": overlays.count
            ])
            return
        }

        var detail: [[String: Any]] = []
        var anyShown = false
        for overlay in overlays {
            if overlay.hidesForFullscreen {
                overlay.window.alphaValue = 0
                overlay.window.orderOut(nil)
                detail.append([
                    "id": Int(overlay.displayID),
                    "capsule": overlay.geometry?.isCapsulePresentation == true,
                    "fsHide": true,
                    "idleHide": overlay.hidesIdleVisual,
                    "alpha": 0,
                    "visible": false
                ])
                continue
            }
            // 胶囊空闲：窗留着做悬停探测，alpha=0 藏空黑条（按屏独立）。
            let alpha: CGFloat = overlay.hidesIdleVisual ? 0 : 1
            overlay.window.alphaValue = alpha
            overlay.window.orderFrontRegardless()
            anyShown = true
            detail.append([
                "id": Int(overlay.displayID),
                "capsule": overlay.geometry?.isCapsulePresentation == true,
                "fsHide": false,
                "idleHide": overlay.hidesIdleVisual,
                "hide": overlay.hidesIdleVisual,
                "alpha": alpha,
                "visible": overlay.window.isVisible
            ])
        }
        AppLog.warn("Island", "浮层可见性更新", [
            "show": anyShown,
            "allFullscreenHidden": viewModel.isHiddenForFullscreen,
            "expanded": viewModel.isExpanded,
            "detail": String(describing: detail)
        ])
        if anyShown {
            if !isPointerOverIsland {
                setClickThrough(true, reason: "shownIdle")
            }
        } else {
            setClickThrough(true, reason: "orderOutFullscreen")
        }
    }
}
