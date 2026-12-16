import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// 读内容实测尺寸与翼排布左右实测宽（Preference）并回写壳状态。
/// 独立 modifier：根 body 修饰链过长时编译器无法在合理时间内完成类型检查。
private struct IslandMeasurementReader: ViewModifier {
    let panelSize: CGSize
    let onPanelSize: (CGSize) -> Void
    let onPanelSizeChange: () -> Void
    let onWingLeft: (CGFloat) -> Void
    let onWingRight: (CGFloat) -> Void

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(IslandPanelSizeKey.self, perform: onPanelSize)
            .onChange(of: panelSize) { _, _ in onPanelSizeChange() }
            .onPreferenceChange(IslandWingLeftWidthKey.self, perform: onWingLeft)
            .onPreferenceChange(IslandWingRightWidthKey.self, perform: onWingRight)
    }
}

/// 悬停展开态环境（指针是否落在本屏岛壳上 / 双翼哪一侧）+ 变更回调。
/// 独立 modifier：根 body 修饰链过长时编译器无法在合理时间内完成类型检查。
private struct IslandHoverStandbyModifier: ViewModifier {
    let pointerInside: Bool
    let wingSide: IslandFlushWingStyle.Side?
    let onChange: (Bool, IslandFlushWingStyle.Side?) -> Void

    func body(content: Content) -> some View {
        content
            .environment(\.islandPointerInside, pointerInside)
            .environment(\.islandHoverWingSide, wingSide)
            .onChange(of: pointerInside) { _, inside in onChange(inside, wingSide) }
            .onChange(of: wingSide) { _, side in onChange(pointerInside, side) }
    }
}

struct IslandContentView: View {
    @ObservedObject var viewModel: IslandViewModel
    @ObservedObject var settings: IslandSettings
    @ObservedObject var runtime: WidgetRuntime
    /// 本浮层所在屏的呈现（多屏时每窗独立，勿读共享 VM 的 OR）。
    var overlayUsesCapsule: Bool
    var overlayNotchHeight: CGFloat
    var overlayNotchWidth: CGFloat
    var overlayHidesIdleVisual: Bool
    /// 本屏全屏 / 系统遮罩隐藏（多屏时每窗独立）。
    var overlayHidesForFullscreen: Bool = false
    /// 本屏是否展开（控制台悬停按屏独立；共享 tip 时各屏都会为 true）。
    var overlayIsExpanded: Bool = false
    /// 本屏展开是否由指针交互驱动（鼠标在岛上）。程序展开恒为 false → 收缩态实心黑（PRODUCT §2.1）。
    var overlayExpandedByPointer: Bool = false
    /// 本屏面板尺寸（展开时用；收起走 compactSize）。
    var overlayPanelSize: CGSize = .zero
    /// 指针是否落在本屏岛壳上（收缩待命 / 程序展开 tip）→ 展开态：按钮出现 + 壳加宽。
    var overlayPointerInside: Bool = false
    /// 双翼半岛：指针所在侧（该侧加宽出操作按钮）。
    var overlayPointerWingSide: IslandFlushWingStyle.Side? = nil
    /// 本屏翼排布对齐量（壳与可点区同步水平偏移）；仅测试 / 预览可留空。
    var overlayWingAlignment: IslandWingAlignment? = nil
    /// 壳状态旁路上报（目标 / 可见 / 求值时 VM 尺寸 / 是否在动效中），供控制器自检渲染是否跟得上。
    var onShellState: (CGSize, CGSize, CGSize, Bool) -> Void = { _, _, _, _ in }
    @ObservedObject private var controlDeck = ControlDeckSettings.shared
    @ObservedObject private var shelfDropSession = ShelfDropSession.shared
    @ObservedObject private var shelfSettings = ShelfSettings.shared
    @ObservedObject private var focusTimer = FocusTimerSession.shared
    @ObservedObject private var focusTimerSettings = FocusTimerSettings.shared
    @ObservedObject private var nowPlaying = NowPlayingService.shared
    @ObservedObject private var widgetSettings = WidgetSettings.shared
    @ObservedObject private var noticeCenter = IslandNoticeCenter.shared
    @ObservedObject private var downloadSession = DownloadCompleteSession.shared
    @ObservedObject private var downloadSettings = DownloadCompleteSettings.shared
    @ObservedObject private var launchShellMorphGate = IslandLaunchShellMorphGate.shared
    @State private var shelfDropTargeted = false
    /// 媒体列表/设备展开：内容上报的玻璃带高度（不含壳层底 inset）。
    @State private var mediaSheetGlassBand: CGFloat = 0
    /// 展开内容是否仍画在壳内：收起时滞后于 `isExpandedHere`，高度落定后再切待命。
    @State private var contentShowsExpanded = false
    /// 玻璃是否仍画在壳内：与内容态同进同退（收起保活期不提前灭），但只在指针驱动的展开下成立。
    @State private var glassShowsExpanded = false
    @State private var collapseContentHoldTask: Task<Void, Never>?
    /// 可见壳宽高：分轴 `.animation(value:)` 驱动（宽轻过冲 / 高零回弹）。
    @State private var shellWidth: CGFloat = 160
    @State private var shellHeight: CGFloat = 32
    /// 翼排布左 / 右内容实测宽（`IslandNotchWingTipRow` 上报）：壳据此偏移让中空对准刘海。
    @State private var wingLeftWidth: CGFloat = 0
    @State private var wingRightWidth: CGFloat = 0
    /// 最近一次内容实测尺寸：控制器把面板强制写回预备宽后，Preference 不重发，需重放。
    @State private var lastMeasuredPanelSize: CGSize = .zero
    /// 壳尺寸分轴驱动（宽弹簧 / 高贝塞尔），逐帧写入 shellWidth/Height。
    @State private var shellMotion = IslandShellSpringDriver()

    /// 剪贴板日常走底栏；磁吸仅隔空传送可临时上岛（无货架暂存）。
    private var shelfDropEnabled: Bool { true }

    /// 整岛隔空传送舱仅磁吸开时出现。
    private var shelfMagneticStagingActive: Bool {
        shelfDropEnabled
            && shelfSettings.magneticDropCaptureEnabled
            && shelfDropSession.isActive
    }

    /// 播放中常驻小岛（可与专注/下载并排；大面板仅点按/悬停后出现）。
    private var showsMediaCompactStandby: Bool {
        MediaCompactPresence.isActive
    }

    /// 下载常驻（C 类；可与音乐/专注并排右翼，单独全岛）。
    private var showsDownloadCompactStandby: Bool {
        DownloadCompactPresence.isActive
    }

    /// 计时待命须贴刘海：即便 isExpanded 未落，面板尺寸仍走 compact（避免大顶距空壳）。
    private var forcesFocusCompactPanelSize: Bool {
        guard focusTimer.showsCompactStandby else { return false }
        if noticeCenter.slots.primary?.displayLane == .exclusive { return false }
        if noticeCenter.slots.anyKeepsExpandedWithoutHover { return false }
        if MediaCompactPresence.isActive,
           runtime.activeID == LiveIslandGate.mediaID
        {
            return false
        }
        return true
    }

    /// 本屏展开态（多屏勿读 VM 的 OR）。
    private var isExpandedHere: Bool { overlayIsExpanded }

    /// 收起（或强制计时待命）且无 tip：常驻半岛双翼（序见 `resolvedLayout`）。
    private var showsResidentCompactDual: Bool {
        guard (!isExpandedHere || forcesFocusCompactPanelSize),
              !noticeCenter.slots.hasNoticePayload,
              case .dual = noticeCenter.slots.resolvedLayout
        else { return false }
        return true
    }

    /// 兼容壳签名 / 旧调用点：音乐+计时双翼。
    private var showsMediaFocusCompactDual: Bool {
        showsResidentCompactDual
            && showsMediaCompactStandby
            && focusTimer.showsCompactStandby
            && !showsDownloadCompactStandby
    }

    /// 兼容：含下载的双翼（左下载·右音乐或左下载·右计时）。
    private var showsMediaDownloadCompactDual: Bool {
        showsResidentCompactDual && showsDownloadCompactStandby && showsMediaCompactStandby
    }

    /// 兼容：左下载 · 右计时。
    private var showsDownloadFocusCompactDual: Bool {
        showsResidentCompactDual
            && showsDownloadCompactStandby
            && focusTimer.showsCompactStandby
            && !showsMediaCompactStandby
    }

    /// 双槽左右翼宽：指针所在侧加宽露出操作按钮（与 `IslandController` 可点区镜像同源）。
    private var dualFlushWingWidths: (leading: CGFloat, trailing: CGFloat) {
        IslandHoverExpandedMetrics.dualWingWidths(
            base: noticeCenter.slots.dualFlushWingWidth,
            layout: noticeCenter.slots.resolvedLayout,
            hoverSide: overlayPointerWingSide,
            context: IslandHoverExpandedMetrics.Context.current()
        )
    }

    /// 双槽可见宽：必须按本屏胶囊/刘海 + 是否右圆岛结算，禁止共用内置屏 VM 宽。
    private var dualFlushBodySize: CGSize {
        let wings = dualFlushWingWidths
        let dual = IslandChrome.preparedDualFlushPanelSize(
            notchWidth: overlayNotchWidth,
            notchHeight: overlayNotchHeight,
            rightIsOrb: usesDualFlushWithRightOrb,
            wingWidth: wings.leading,
            trailingWingWidth: wings.trailing,
            isCapsulePresentation: overlayUsesCapsule
        )
        return CGSize(
            width: NotchGeometry.pixelAlign(dual.width),
            height: dual.height
        )
    }

    @ViewBuilder
    private var dualFlushFillLayer: some View {
        // 内置：flush 上直角 + underlap 贴进刘海。外接：两颗完整胶囊，中缝小、无 underlap。
        // 翼宽 / 中缝必须与 DualNotchWingRow / dualFlushBodySize 同一套令牌。
        // 黑底坐标系跟 dual body，禁止绑滞后 shellWidth（否则壳从 247 弹到 419 时左右透壁纸）。
        let dual = dualFlushBodySize
        let fillSpanW = IslandChrome.dualFlushFillSpanWidth(dualBodyWidth: dual.width)
        let fillSpanH = IslandChrome.dualFlushFillSpanHeight(
            shellHeight: shellHeight,
            dualBodyHeight: dual.height
        )
        let underlap = overlayUsesCapsule ? 0 : IslandChrome.dualFlushNotchUnderlap
        let wings = dualFlushWingWidths
        let leftFillW = wings.leading + underlap
        let leftOutline: IslandOutlineStyle = overlayUsesCapsule ? .capsule : .flushLeading
        let rightOutline: IslandOutlineStyle = overlayUsesCapsule ? .capsule : .flushTrailing
        let wingRadius = overlayUsesCapsule
            ? IslandCapsulePresentation.cornerRadiusFloor
            : IslandFlushWingStyle.outerBottomRadius
        // 仅 trailing-only 态跳过左翼；当前 RAM 单独走整块翼，不进此分支。
        if !usesDualFlushTrailingOnly {
            IslandOpaqueFillView(
                bottomRadius: wingRadius,
                outlineStyle: leftOutline,
                fill: settings.theme.nsFillColor
            )
            .allowsHitTesting(false)
            .frame(width: leftFillW, height: fillSpanH)
            .frame(
                width: fillSpanW,
                height: fillSpanH,
                alignment: .topLeading
            )
            // 刘海态顶封口：勿整条封（会盖住中空刘海），只封左翼顶。
            if !overlayUsesCapsule {
                IslandTopEdgeSeal(
                    fill: settings.theme.nsFillColor,
                    width: leftFillW,
                    height: fillSpanH
                )
                .frame(
                    width: fillSpanW,
                    height: fillSpanH,
                    alignment: .topLeading
                )
            }
        }
        if !usesDualFlushWithRightOrb {
            // 右翼同宽（悬停侧可加宽）；「已复制」Ø32 自绘圆，勿再铺长方形黑底。
            let rightFillW = wings.trailing + underlap
            IslandOpaqueFillView(
                bottomRadius: wingRadius,
                outlineStyle: rightOutline,
                fill: settings.theme.nsFillColor
            )
            .allowsHitTesting(false)
            .frame(width: rightFillW, height: fillSpanH)
            .frame(
                width: fillSpanW,
                height: fillSpanH,
                alignment: .topTrailing
            )
            if !overlayUsesCapsule {
                IslandTopEdgeSeal(
                    fill: settings.theme.nsFillColor,
                    width: rightFillW,
                    height: fillSpanH
                )
                .frame(
                    width: fillSpanW,
                    height: fillSpanH,
                    alignment: .topTrailing
                )
            }
        }
    }

    /// 壳始终窗内顶心。展开/收起内层也贴顶（禁 .center 顶空缝）；仅待命可居中文案。
    private var shellContentAlignment: Alignment {
        expandAxisActive ? .top : (centersCompactContentInPanel ? .center : .top)
    }

    /// 翼排布左右不等宽：壳须水平偏移 `(右宽 − 左宽) / 2`，让行内中空正对硬件刘海。
    /// 只把行居中在壳里会让宽侧伸进刘海被硬件挡住、窄侧离刘海十几 pt。胶囊态无中空可对，恒 0。
    private var wingNotchAlignmentOffset: CGFloat {
        guard !overlayUsesCapsule, showsWingTipRowContent else { return 0 }
        guard wingLeftWidth > 0.5, wingRightWidth > 0.5 else { return 0 }
        return (wingRightWidth - wingLeftWidth) / 2
    }

    /// 当前内容是否走满岛翼 tip 行（行内带刘海中空）：只有它需要按左右实测宽偏移壳。
    /// 双槽 / 圆岛 / 展开面板各有自己的偏移，实测宽过期后不得再套用（否则会把下一条内容整体带偏）。
    /// 分支判据与 `IslandBody.body` 同源（`contentShowsExpanded` 对应其 `isExpanded`）。
    private var showsWingTipRowContent: Bool {
        if usesNotchRightOrb || usesDualFlushChrome { return false }
        if noticeCenter.slots.anyUsesNotchWingChrome { return true }
        if showsResidentCompactDual { return false }
        if contentShowsExpanded {
            // 展开中仍优先画贴刘海待命的两支（与 IslandBody 前两个分支同判）。
            if bodyPrefersDownloadCompact || bodyPrefersFocusCompact { return true }
            return false
        }
        return showsMediaCompactStandby || showsDownloadCompactStandby || focusTimer.showsCompactStandby
    }

    private var bodyPrefersDownloadCompact: Bool {
        guard showsDownloadCompactStandby, downloadSession.pending != nil else { return false }
        if noticeCenter.slots.primary?.displayLane == .exclusive { return false }
        if noticeCenter.slots.anyKeepsExpandedWithoutHover { return false }
        // 完成态展开大面板驻留：不再画贴刘海待命翼。
        if bodyShowsDownloadCompletedPanel { return false }
        return true
    }

    /// 下载完成 = 展开态大面板（单独全岛且已展开）。
    private var bodyShowsDownloadCompletedPanel: Bool {
        showsDownloadCompactStandby
            && downloadSession.pending?.phase == .completed
            && contentShowsExpanded
            && !noticeCenter.slots.hasNoticePayload
            && noticeCenter.slots.primary?.displayLane != .exclusive
    }

    private var bodyPrefersFocusCompact: Bool {
        guard focusTimer.showsCompactStandby else { return false }
        if noticeCenter.slots.primary?.displayLane == .exclusive { return false }
        if noticeCenter.slots.anyKeepsExpandedWithoutHover { return false }
        if contentShowsExpanded,
           showsMediaCompactStandby,
           runtime.activeID == LiveIslandGate.mediaID
        {
            return false
        }
        return true
    }

    private var shellOutlineShape: IslandOutlineShape {
        IslandOutlineShape(style: outlineStyle, bottomRadius: appliedBottomRadius)
    }

    private var shellStack: some View {
        ZStack(alignment: shellContentAlignment) {
            // AppKit device 色不透明层：比 SwiftUI Color 经透明窗合成更接近刘海漆黑。
            // 圆岛改由内容自绘 SwiftUI 黑底——NSView fill 易盖住 Ø32 内的 SF Symbol。
            // 双槽：左右各自 flush 黑底 + underlap；禁止整条黑底盖住刘海中空或包住右圆岛。
            // 胶囊空闲 / 显式 hide：禁止画黑底（NSView 不跟外层 SwiftUI opacity）。
            if drawsIslandChrome, usesDualFlushChrome {
                dualFlushFillLayer
            } else if drawsIslandChrome, !usesNotchRightOrb {
                // 媒体展开：26+ smoked clear glass；15.2 / 非媒体 = 实心黑。
                MediaIslandPanelGlassFill(
                    panelWidth: shellWidth,
                    panelHeight: shellHeight,
                    bottomRadius: appliedBottomRadius,
                    outlineStyle: outlineStyle,
                    fill: settings.theme.nsFillColor,
                    glassBandHeight: mediaExpandedLiquidGlassActive
                )
            }

            if !drawsIslandChrome {
                Color.clear.frame(width: 1, height: 1)
            } else if contentShowsExpanded, shelfMagneticStagingActive {
                // 磁吸：仅隔空传送一舱；岛壳已画音乐同款玻璃。须自报画布尺寸。
                shelfDropStagingLayer
            } else {
                islandBodyLayer
            }
        }
        // 双 `.frame` 分轴（先高后宽）：同 frame 写宽高会并轨，一轴盖掉另一轴。
        // 壳展开/收起由 animateShell 里的显式 withAnimation 驱动（`.animation(value:)` 在本宿主下不生效）。
        .frame(height: shellHeight, alignment: .top)
        .frame(width: shellWidth, alignment: .top)
        .animation(.easeOut(duration: 0.18), value: shelfDropSession.isActive)
        .modifier(IslandOuterClipModifier(
            enabled: appliesOuterClipShape,
            shape: shellOutlineShape
        ))
        // 整壳 scale 恒 1（含胶囊）；禁 scale 冒充竖向跳动。
        .scaleEffect(
            IslandMotion.shellScale(
                isExpanded: isExpandedHere,
                isCapsule: overlayUsesCapsule
            ),
            anchor: .top
        )
        // 圆岛：先裁圆再右偏，避免 clip 吃掉偏移后的可视区。
        .offset(x: panelHorizontalOffset + wingNotchAlignmentOffset)
        // 磁吸开启时：整岛接收文件 → 隔空传送（无货架暂存）。
        .onDrop(of: [.fileURL], isTargeted: $shelfDropTargeted) { providers in
            guard shelfDropEnabled else { return false }
            if shelfDropSession.isActive {
                AppLog.debug("Shelf", "整岛兜底隔空传送", [
                    "providers": providers.count
                ])
            } else {
                AppLog.info("Shelf", "整岛接收拖入（隔空传送）", [
                    "providers": providers.count,
                    "expanded": isExpandedHere,
                    "page": runtime.activeID ?? "nil"
                ])
            }
            return ShelfDropStagingView.ingestAirDrop(providers: providers)
        }
    }

    private var shelfDropStagingLayer: some View {
        ShelfDropStagingView(highlighted: true, fillsIsland: true)
            .padding(.horizontal, IslandChrome.contentHorizontal)
            .padding(.top, max(28, overlayNotchHeight + 4))
            .padding(.bottom, IslandChrome.contentBottom)
            .frame(width: shelfDropPanelSize.width, height: shelfDropPanelSize.height)
            .reportIslandPanelSize()
            .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    private var islandBodyLayer: some View {
        IslandBody(
            isExpanded: contentShowsExpanded,
            notchHeight: overlayNotchHeight,
            notchWidth: overlayNotchWidth,
            runtime: runtime
        )
        // 按内容固有尺寸布局，再上报给 ViewModel；勿先铺满面板。
        .fixedSize(horizontal: true, vertical: true)
        .reportIslandPanelSize()
        // 展开 / 收起切分支：旧内容瞬时移除，新内容只淡入（禁竖向缩放跳动）。
        // 仅展开时做入场；收起直接显示待命内容，避免壳已收小后出现一段空黑壳。
        // `.id` 让分支切换时重置入场状态；壳宽高仍由外层双 frame 驱动。
        .modifier(
            IslandContentReveal(
                animationSpeed: settings.animationSpeed,
                enabled: isExpandedHere
            )
        )
        .id(contentShowsExpanded)
        // 圆岛 / 双槽：内容压过 AppKit OpaqueFill，避免只见黑底不见图标。
        .zIndex(usesNotchRightOrb || usesDualFlushChrome ? 2 : 0)
    }

    private func logMediaCompactStandbyChange(_ active: Bool) {
        let snapshot = nowPlaying.snapshot
        let title = String((snapshot?.title ?? "").prefix(24))
        AppLog.info("Media", "播放小岛已更新", [
            "active": active,
            "playing": snapshot?.isPlaying ?? false,
            "title": title
        ])
    }

    private func logDownloadCompactStandbyChange(_ active: Bool) {
        let name = downloadSession.pending?.fileName ?? ""
        AppLog.info("Download", "下载小岛已更新", [
            "active": active,
            "name": name
        ])
    }

    private var compactSize: CGSize {
        // 全岛收起 = 刘海 +1pt；半岛双翼走 dualFlushBodySize（不加 1）。
        let height = NotchGeometry.compactPanelHeight(notchHeight: overlayNotchHeight)
        // 音乐 + 计时 / 音乐 + 下载 / 下载 + 计时：贴刘海左右双翼。
        if showsMediaFocusCompactDual || showsMediaDownloadCompactDual || showsDownloadFocusCompactDual {
            return dualFlushBodySize
        }
        // 番茄计时中：收起态加宽；宽度 = 内容贴排（两侧内容 + 刘海侧 2pt + 外边距），内容变则岛宽变。
        // 指针落在岛上 → 展开态：按钮出现，壳随内容加宽。
        if focusTimer.showsCompactStandby {
            let focusW: CGFloat = {
                if focusTimer.snapshot.isCountUp {
                    return NotchGeometry.focusTimerCountUpStandbyWidth(
                        notchWidth: overlayNotchWidth,
                        isCapsulePresentation: overlayUsesCapsule
                    )
                }
                return NotchGeometry.focusTimerStandbyWidth(
                    remainingSeconds: focusTimer.snapshot.remainingSeconds,
                    extendStepMinutes: focusTimerSettings.extendStepMinutes,
                    notchWidth: overlayNotchWidth,
                    isCapsulePresentation: overlayUsesCapsule
                )
            }()
            return CGSize(width: NotchGeometry.pixelAlign(focusW), height: height)
        }
        // 仅音乐：左封面 | 右律动；仅下载：左图标+标签 | 右进度 / 完成（收缩绿勾 · 展开「打开」）。
        if showsDownloadCompactStandby, let item = downloadSession.pending {
            return CGSize(
                width: NotchGeometry.pixelAlign(
                    NotchGeometry.downloadStandbyWidth(
                        phase: item.phase,
                        showsOpenShortcutChip: downloadSettings.keyboardShortcutEnabled,
                        shortcutLabel: downloadSettings.hotKey.displayString,
                        notchWidth: overlayNotchWidth,
                        showsOpenActions: overlayPointerInside,
                        isCapsulePresentation: overlayUsesCapsule
                    )
                ),
                height: height
            )
        }
        if showsMediaCompactStandby {
            return CGSize(
                width: NotchGeometry.pixelAlign(
                    NotchGeometry.mediaCompactPanelWidth(
                        notchWidth: overlayNotchWidth,
                        isCapsulePresentation: overlayUsesCapsule
                    )
                ),
                height: height
            )
        }
        return CGSize(
            width: NotchGeometry.pixelAlign(overlayNotchWidth * NotchGeometry.compactScale),
            height: height
        )
    }

    /// 货架拖入暂存态固定控制台画布（切掉 IslandBody 后无 Preference）。
    private var shelfDropPanelSize: CGSize {
        CGSize(
            width: NotchGeometry.controlDeckPreferredWidth,
            height: NotchGeometry.controlDeckMinHeight
        )
    }

    /// 可见面板尺寸：收起用刘海/待命；展开用 Preference 写入的 VM（内容 hugs）。
    /// 禁止优先死盯 `overlayPanelSize` 快照——refreshRoot 之间 VM 已缩高时黑底会留下大块下边空。
    /// 胶囊态单 tip（翼 tip / RAM 双 flush solo / 专注终局）同样跟实测贴内容：不再套预备宽把内容居中留大边距。
    private var bodySize: CGSize {
        // 正计时/倒计时待命：禁止沿用展开大顶距高度（内容会被顶到刘海下）。
        if forcesFocusCompactPanelSize {
            return compactSize
        }
        // 双槽黑底与 DualNotchWingRow 必须同宽；勿吃内置屏 forcePanelSize / clamp 抬宽。
        if usesDualFlushChrome {
            return dualFlushBodySize
        }
        if isExpandedHere {
            if shelfMagneticStagingActive {
                return shelfDropPanelSize
            }
            // 展开态跟 live VM（IslandBody → reportIslandPanelSize）；本屏快照仅作 Preference 未到时的预备。
            if let measured = IslandPanelSizing.resolvedExpandedBodySize(
                livePanelSize: viewModel.panelSize,
                overlaySnapshot: overlayPanelSize
            ) {
                return measured
            }
            return compactSize
        }
        return compactSize
    }

    /// 收起且无 tip / 无待命：禁止画黑壳（产品：空闲绝不能露出空黑岛，有刘海也不叠假刘海）。
    private var capsuleIdleEmpty: Bool {
        guard !isExpandedHere else { return false }
        if noticeCenter.slots.hasNoticePayload { return false }
        if showsMediaCompactStandby || showsDownloadCompactStandby || focusTimer.showsCompactStandby {
            return false
        }
        return true
    }

    /// 是否绘制岛黑底 / 可见内容（空闲强制否）。
    private var drawsIslandChrome: Bool {
        if overlayHidesIdleVisual || capsuleIdleEmpty { return false }
        return true
    }

    /// 「已复制」等：刘海右侧正圆微岛；外接胶囊四角圆；其余贴顶直角下圆角。
    /// 双槽：左右各自 flush 裁切，外层禁止再用 panel 裁整框。
    private var outlineStyle: IslandOutlineStyle {
        if usesNotchRightOrb { return .circle }
        if overlayUsesCapsule { return .capsule }
        return .panel
    }

    /// 双槽不对外层做 panel clip：左右翼各自 flush；右圆岛禁止被裁成异形。
    /// 若再开 Liquid Glass：稳态勿外层 clip（会拍扁玻璃）。实色黑底可裁。
    /// 收起滞后（壳已收、内容仍展开）必须裁切，否则大面板内容画出缩小后的壳外。
    private var appliesOuterClipShape: Bool {
        if usesDualFlushChrome { return false }
        if !isExpandedHere, contentShowsExpanded { return true }
        if MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect,
           mediaExpandedLiquidGlassActive > 0.5
        {
            return false
        }
        return true
    }

    private var usesNotchRightOrb: Bool {
        runtime.isTransientNoticePage
            && noticeCenter.slots.anyUsesNotchRightOrbChrome
    }

    private var usesDualFlushChrome: Bool {
        if runtime.isTransientNoticePage || runtime.activeID == SystemWidgetID.islandNotice,
           noticeCenter.slots.usesDualFlushChrome
        {
            // 外接：仅真正的左右双 tip（`.dual`）分两颗；单 tip dualFlushSolo 并成居中一颗。
            if overlayUsesCapsule,
               case .fullNotice = noticeCenter.slots.resolvedLayout
            {
                return false
            }
            return true
        }
        // 收起：左音乐/下载 + 右计时/下载，与 tip 双槽同壳。
        return showsMediaFocusCompactDual
            || showsMediaDownloadCompactDual
            || showsDownloadFocusCompactDual
    }

    private var usesDualFlushWithRightOrb: Bool {
        runtime.isTransientNoticePage
            && noticeCenter.slots.usesDualFlushWithRightOrb
    }

    private var usesDualFlushTrailingOnly: Bool {
        runtime.isTransientNoticePage
            && noticeCenter.slots.usesDualFlushTrailingOnly
    }

    private var appliedBottomRadius: CGFloat {
        IslandBottomRadiusPolicy.applied(
            settingsRadius: CGFloat(settings.bottomCornerRadius),
            isNotchRightOrb: usesNotchRightOrb,
            isControlDeckPage: runtime.isControlDeckPage,
            panelWidth: shellWidth,
            panelHeight: shellHeight,
            isCapsulePresentation: overlayUsesCapsule
        )
    }

    /// 展开/收起（含保活）或宽轴弹簧仍在收尾：走分轴驱动，禁 morph/snap 抢插造成「先跳一下」。
    private var expandAxisActive: Bool {
        IslandMotion.expandAnimationEnabled
            && (isExpandedHere || contentShowsExpanded || shellMotion.isAnimating)
    }

    /// 圆岛相对刘海中心右偏；双槽非对称时左移，让加宽的左翼往左伸（与 `IslandController` 可点区一致）。
    private var panelHorizontalOffset: CGFloat {
        if usesNotchRightOrb {
            // 外接胶囊：单 tip 圆岛居中；内置仍贴刘海右侧。
            if overlayUsesCapsule { return 0 }
            return IslandChrome.notchRightOrbCenterOffsetX(notchWidth: overlayNotchWidth)
        }
        if usesDualFlushChrome {
            let wings = dualFlushWingWidths
            return IslandChrome.dualFlushHorizontalOffsetX(
                rightIsOrb: usesDualFlushWithRightOrb,
                wingWidth: wings.leading,
                trailingWingWidth: wings.trailing,
                isCapsulePresentation: overlayUsesCapsule
            )
        }
        return 0
    }

    private var palette: IslandPalette { settings.theme.palette }

    /// 展开态唯一判据（PRODUCT §2.1）：本屏展开由指针交互驱动（鼠标移到岛上）
    /// **且** 面板高度明显高于刘海高。程序展开（瞬时 tip / 常驻提示 / 专注终局 / 设置预览 / 测试台）
    /// 与贴着刘海高的形态一律算收缩态，岛底走实心黑。
    private var wantsExpandedGlass: Bool {
        guard overlayExpandedByPointer else { return false }
        return IslandExpandedPanelPolicy.isExpandedSizedPanelHeight(
            panelHeight: bodySize.height,
            notchHeight: overlayNotchHeight
        )
    }

    /// 展开态整岛玻璃：跟内容态（可滞后于壳收起），避免收起半途玻璃先灭留空黑；
    /// 是否为展开态只看 `wantsExpandedGlass`，**不再按 activeID / Preference 区分**。
    private var mediaExpandedLiquidGlassActive: CGFloat {
        glassShowsExpanded ? 1 : 0
    }

    /// 面板高度接近收起态时内容垂直居中，避免「上贴下空」。跟可见壳高。
    private var centersCompactContentInPanel: Bool {
        let compactH = NotchGeometry.compactPanelHeight(notchHeight: overlayNotchHeight)
        return shellHeight <= compactH + 8
    }

    var body: some View {
        return shellStack
        // 根视图必须撑满浮层窗并顶对齐：壳固定尺寸，宿主只会把它居中，
        // 少了这一层岛会掉到窗口竖向中心（实测离屏顶 176pt）。
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // 窗体贴进刘海：必须忽略安全区，否则内容被顶到刘海下沿，翼/圆岛与刘海之间出现缺口。
        .ignoresSafeArea()
        .environment(\.islandPalette, palette)
        .environment(\.islandNotchHeight, overlayNotchHeight)
        .environment(\.islandNotchWidth, overlayNotchWidth)
        .environment(\.islandUsesCapsulePresentation, overlayUsesCapsule)
        // 待命小岛 / tip 的展开态唯一入口：指针落在本屏岛壳上（按钮出现 + 壳加宽）。
        // 独立 modifier：根 body 修饰链过长时编译器无法在合理时间内完成类型检查。
        .modifier(IslandHoverStandbyModifier(
            pointerInside: overlayPointerInside,
            wingSide: overlayPointerWingSide,
            onChange: handlePointerInsideChange
        ))
        // 展开/收起宽高只绑在上方 shell frame；此处禁再绑 panelSize（会并轨）。
        // 待命形态（双翼等）才走 morph。冷启动约 1.5s 内 morph=nil。
        .animation(shellMorphAnimation, value: shellMorphSignature)
        .animation(shellMorphAnimation, value: runtime.contentEpoch)
        .animation(shellMorphAnimation, value: settings.bottomCornerRadius)
        .animation(shellMorphAnimation, value: settings.theme)
        // 待命出现/消失走 morph；禁止绑每秒 elapsed（会掐右翼 hover）。
        .animation(shellMorphAnimation, value: focusTimer.showsCompactStandby)
        .animation(shellMorphAnimation, value: focusTimerSettings.extendStepMinutes)
        .animation(shellMorphAnimation, value: showsMediaCompactStandby)
        .animation(shellMorphAnimation, value: showsDownloadCompactStandby)
        .animation(shellMorphAnimation, value: downloadSession.pending?.path)
        .opacity(
            overlayHidesForFullscreen
                || viewModel.isHiddenForFullscreen
                || !viewModel.isVisibleOnDisplay
                || !drawsIslandChrome
                ? 0
                : 1
        )
        .modifier(MediaIslandSheetGlassBandReader(
            band: $mediaSheetGlassBand,
            isCapsule: overlayUsesCapsule,
            activeID: runtime.activeID
        ))
        .onAppear {
            logCapsuleShellAppear()
        }
        .onChange(of: drawsIslandChrome) { _, draw in
            logCapsuleDrawChange(draw)
        }
        .onChange(of: shellMorphSignature) { _, next in
            logShellMorphChange(next)
        }
        .onChange(of: isExpandedHere) { _, expanded in
            AppLog.warn("Island", expanded ? "本屏展开撑开" : "本屏收起收回", [
                "capsule": overlayUsesCapsule,
                "morph": shellMorphSignature,
                "panelW": Int(bodySize.width),
                "panelH": Int(bodySize.height),
                "shellW": Int(shellWidth),
                "shellH": Int(shellHeight)
            ])
            syncContentShowsExpanded(logicalExpanded: expanded)
            // 同帧 bodySize 可能已变；显式推一次，避免只靠 onChange(bodySize) 漏跳。
            animateShell(to: bodySize)
        }
        .onChange(of: wantsExpandedGlass) { _, glass in
            // 收起保活期（壳在缩、展开内容仍在）：玻璃跟内容一起滞后，禁止提前灭成黑壳。
            guard contentShowsExpanded, isExpandedHere else { return }
            guard glassShowsExpanded != glass else { return }
            glassShowsExpanded = glass
            AppLog.warn("Island", "展开态玻璃切换", [
                "glass": glass,
                "pointerDriven": overlayExpandedByPointer,
                "panelH": Int(bodySize.height),
                "notchH": Int(overlayNotchHeight)
            ])
        }
        .allowsHitTesting(
            !overlayHidesForFullscreen
                && !viewModel.isHiddenForFullscreen
                && viewModel.isVisibleOnDisplay
        )
        .modifier(IslandMeasurementReader(
            panelSize: viewModel.panelSize,
            onPanelSize: handleMeasuredPanelSize,
            onPanelSizeChange: replayMeasuredPanelSizeIfNeeded,
            onWingLeft: handleWingLeftWidth,
            onWingRight: handleWingRightWidth
        ))
        .onAppear {
            handleShellAppear()
        }
        .onDisappear {
            shellMotion.stop()
        }
        .onChange(of: viewModel.appearance) { _, _ in
            syncCompactPanelSizeIfNeeded()
        }
        .onChange(of: focusTimer.showsCompactStandby) { _, _ in
            syncCompactPanelSizeIfNeeded()
        }
        .onChange(of: focusTimerSettings.extendStepMinutes) { _, minutes in
            handleExtendStepMinutesChange(minutes)
        }
        .onChange(of: showsMediaCompactStandby) { _, active in
            syncCompactPanelSizeIfNeeded()
            logMediaCompactStandbyChange(active)
        }
        .onChange(of: showsDownloadCompactStandby) { _, active in
            syncCompactPanelSizeIfNeeded()
            logDownloadCompactStandbyChange(active)
        }
        .onChange(of: shelfDropTargeted) { _, targeted in
            handleShelfDropTargetedChange(targeted)
        }
        .onChange(of: shelfDropEnabled) { _, enabled in
            handleShelfDropEnabledChange(enabled)
        }
        .onChange(of: shelfSettings.magneticDropCaptureEnabled) { _, enabled in
            handleMagneticDropCaptureChange(enabled)
        }
        .onChange(of: bodySize) { _, size in
            animateShell(to: size)
            logBodySizeChange(size)
        }
    }

    private func logCapsuleShellAppear() {
        guard overlayUsesCapsule else { return }
        AppLog.warn("Island", "胶囊浮层内容 appear", [
            "hideFlag": overlayHidesIdleVisual,
            "idleEmpty": capsuleIdleEmpty,
            "draw": drawsIslandChrome,
            "expanded": isExpandedHere,
            "media": showsMediaCompactStandby,
            "focus": focusTimer.showsCompactStandby,
            "download": showsDownloadCompactStandby,
            "notice": noticeCenter.slots.hasNoticePayload,
            "panelW": Int(bodySize.width),
            "panelH": Int(bodySize.height)
        ])
    }

    private func logCapsuleDrawChange(_ draw: Bool) {
        guard overlayUsesCapsule else { return }
        AppLog.warn("Island", "胶囊绘制开关变化", [
            "draw": draw,
            "hideFlag": overlayHidesIdleVisual,
            "idleEmpty": capsuleIdleEmpty,
            "expanded": isExpandedHere,
            "media": showsMediaCompactStandby,
            "focus": focusTimer.showsCompactStandby,
            "download": showsDownloadCompactStandby,
            "notice": noticeCenter.slots.hasNoticePayload
        ])
    }

    private func logShellMorphChange(_ next: String) {
        AppLog.info("Island", "壳层形态切换", [
            "morph": next,
            "expanded": isExpandedHere,
            "capsule": overlayUsesCapsule,
            "panelW": Int(bodySize.width),
            "panelH": Int(bodySize.height)
        ])
    }

    private func handleMeasuredPanelSize(_ size: CGSize) {
        // 控制器把面板强制写回预备宽后 Preference 不重发，留一份供重放。
        lastMeasuredPanelSize = size
        // 收起待命宽高只认 compactSize（syncCompactPanelSizeIfNeeded）；
        // Preference 若缩窄，窗框会裁掉正计时左侧时分与右侧结束钮。
        guard isExpandedHere else { return }
        guard size.width > 1, size.height > 1 else { return }
        var resolved = size
        // A / 翼 tip：高度锁死音乐收起高，Preference 不得因旧底距叠层把岛抬出刘海。
        let focusCompletedWing =
            runtime.activeID == FocusTimerWidget.manifest.id
            && focusTimer.phase == .completed
        if noticeCenter.slots.anyUsesNotchWingChrome, !focusCompletedWing {
            let prepared = IslandChrome.preparedWingTipPanelSize(
                notchWidth: overlayNotchWidth,
                notchHeight: overlayNotchHeight,
                wingWidth: noticeCenter.slots.wingTipPreparedWingWidth,
                isCapsulePresentation: overlayUsesCapsule
            )
            if resolved.height > prepared.height + 0.5 {
                AppLog.warn("Island", "翼 tip Preference 已按音乐收起高钳制", [
                    "prefH": Int(resolved.height),
                    "capH": Int(prepared.height),
                    "notchH": Int(overlayNotchHeight)
                ])
                resolved = CGSize(width: resolved.width, height: prepared.height)
            }
        }
        // 番茄：高度始终不低于态下限；宽度仅终局抬升（选时等由内容测量，避免右侧虚空）。
        if runtime.activeID == FocusTimerWidget.manifest.id {
            let floor = FocusTimerContentSize.panelSize(
                phase: focusTimer.phase,
                notchHeight: overlayNotchHeight,
                notchWidth: overlayNotchWidth
            )
            let floorWidth = FocusTimerContentSize.shouldFloorWidth(phase: focusTimer.phase)
            // 终局：宽高都不得低于下限（矮框会把备注裁出可点区）。
            let needFloorWidth = floorWidth && resolved.width + 0.5 < floor.width
            let needFloorHeight = resolved.height + 0.5 < floor.height
            if needFloorWidth || needFloorHeight {
                AppLog.warn("Island", "番茄 Preference 已按下限校正", [
                    "prefW": Int(resolved.width),
                    "prefH": Int(resolved.height),
                    "floorW": Int(floor.width),
                    "floorH": Int(floor.height),
                    "floorWidth": floorWidth,
                    "phase": focusTimer.phase.rawValue
                ])
                resolved = CGSize(
                    width: floorWidth ? max(resolved.width, floor.width) : resolved.width,
                    height: max(resolved.height, floor.height)
                )
            }
        }
        // 媒体：Preference 若报到无 chrome 内容高，会在 shrink 窗口压矮面板并裁底栏/角钮。
        if runtime.activeID == MediaNowPlayingWidget.manifest.id
            || runtime.activeID == LiveIslandGate.mediaID
        {
            let floored = MediaExpandedContentSize.resolvedPreferenceSize(
                resolved,
                isCapsule: overlayUsesCapsule,
                notchHeight: overlayNotchHeight
            )
            if floored.height + 0.5 > resolved.height
                || floored.width + 0.5 > resolved.width
            {
                AppLog.warn("Island", "媒体 Preference 已按下限校正", [
                    "prefW": Int(resolved.width),
                    "prefH": Int(resolved.height),
                    "floorW": Int(floored.width),
                    "floorH": Int(floored.height),
                    "capsule": overlayUsesCapsule
                ])
                resolved = floored
            }
            }

            // 通知在排队但通知页尚未换入（当前仍是空页占位）时，实测宽只剩刘海宽：
        // 不得把壳缩回刘海宽——否则内容换入后壳层若停在旧尺寸，会只剩一块刘海、内容被裁掉。
        if noticeCenter.slots.hasNoticePayload,
           runtime.activeID != SystemWidgetID.islandNotice,
           resolved.width <= overlayNotchWidth + 0.5
        {
            AppLog.warn("Island", "通知页未换入：跳过占位实测", [
                "page": runtime.activeID ?? "nil",
                "resolvedW": Int(resolved.width),
                "notchW": Int(overlayNotchWidth)
            ])
            return
        }

        viewModel.applyMeasuredPanelSize(resolved)
            #if DEBUG
            AppLog.warn("IslandGeometry", "内容实测尺寸", [
                "notchW": Int(overlayNotchWidth),
                "capsule": overlayUsesCapsule,
                "activeID": runtime.activeID ?? "nil",
                "notice": noticeCenter.slots.ids.joined(separator: ","),
                "transient": runtime.isTransientNoticePage,
                "dualFlush": noticeCenter.slots.usesDualFlushChrome,
                "prefW": Int(size.width),
                "prefH": Int(size.height),
                "resolvedW": Int(resolved.width),
                "resolvedH": Int(resolved.height)
            ])
            #endif
    }

    private func replayMeasuredPanelSizeIfNeeded() {
        // 仅满岛翼 tip 通知：控制器每次重投都会把面板强制写回预备宽，而内容未变故 Preference 不重发；
        // 实测尺寸仍有效时重放一次，避免壳比内容宽出一圈（外缘 7pt → 13pt）。
        guard isExpandedHere, noticeCenter.slots.anyUsesNotchWingChrome else { return }
        let measured = lastMeasuredPanelSize
        guard measured.width > 1, measured.height > 1 else { return }
        guard abs(measured.width - viewModel.panelSize.width) > 0.5
            || abs(measured.height - viewModel.panelSize.height) > 0.5
        else { return }
        handleMeasuredPanelSize(measured)
    }

    private func publishWingAlignment() {
        overlayWingAlignment?.update(
            wingNotchAlignmentOffset,
            left: wingLeftWidth,
            right: wingRightWidth
        )
    }

    private func handleWingLeftWidth(_ width: CGFloat) {
        wingLeftWidth = width
        publishWingAlignment()
    }

    private func handleWingRightWidth(_ width: CGFloat) {
        wingRightWidth = width
        publishWingAlignment()
    }

    private func handleShellAppear() {
        contentShowsExpanded = isExpandedHere
        shellWidth = bodySize.width
        shellHeight = bodySize.height
        shellMotion.onFrame = { w, h in
            shellWidth = w
            shellHeight = h
            reportShellState(
                target: bodySize,
                current: CGSize(width: w, height: h),
                animating: shellMotion.isAnimating
            )
        }
        shellMotion.snap(width: shellWidth, height: shellHeight)
        reportShellState(target: bodySize, current: bodySize, animating: false)
        syncCompactPanelSizeIfNeeded()
        scheduleLaunchShellMorphUnlock()
    }

    private func handleExtendStepMinutesChange(_ minutes: Int) {
        // 顺延档变更时允许缩宽 / 加宽，否则 panelSize 只升不降会卡在旧宽。
        viewModel.allowPanelShrink(for: 0.6, reason: "focusExtendStep")
        syncCompactPanelSizeIfNeeded()
        AppLog.info("FocusTimer", "待命岛宽随顺延步长刷新", [
            "minutes": minutes,
            "width": Int(compactSize.width)
        ])
    }

    private func handlePointerInsideChange(
        inside: Bool,
        side: IslandFlushWingStyle.Side?
    ) {
        // 展开态收窄回收缩态时必须允许缩宽（否则 tip 壳会卡在加宽后的尺寸）。
        viewModel.allowPanelShrink(for: 1.0, reason: "pointerInside")
        syncCompactPanelSizeIfNeeded()
        AppLog.warn("Island", inside ? "待命展开态：指针落在岛上" : "待命回落收缩态", [
            "capsule": overlayUsesCapsule,
            "wingSide": side.map { $0 == .leading ? "leading" : "trailing" } ?? "none",
            "panelW": Int(compactSize.width),
            "shellW": Int(shellWidth)
        ])
    }

    private func handleShelfDropEnabledChange(_ enabled: Bool) {
        if !enabled, shelfDropTargeted {
            shelfDropTargeted = false
            IslandController.shared?.setShelfDropTargeted(false)
            ShelfDropSession.shared.setActive(false, reason: "shelfDisabled")
        }
    }

    private func handleShelfDropTargetedChange(_ targeted: Bool) {
        let active = targeted && shelfDropEnabled
        IslandController.shared?.setShelfDropTargeted(active)
        if active {
            ControlDeckSettings.shared.focusShelfForDrop()
            // 进入双舱由 IslandController 轮询（须 fileDrag）；此处不再单独 setActive(true)，
            // 避免松手后 isTargeted 残影绕过 fileDrag 检查再闪一次。
        } else if IslandController.shared?.isShelfDragSessionActive != true {
            ShelfDropSession.shared.setActive(false, reason: "dropUntargeted")
        }
    }

    private func handleMagneticDropCaptureChange(_ enabled: Bool) {
        if !enabled {
            ShelfDropSession.shared.setActive(false, reason: "magneticDisabled")
            AppLog.info("Shelf", "磁吸拖放已关闭，退出双舱态")
        }
    }

    private func logBodySizeChange(_ size: CGSize) {
        AppLog.debug("Island", "岛尺寸已更新", [
            "expanded": isExpandedHere,
            "combo": runtime.isComboPage,
            "w": size.width,
            "h": size.height,
            "shellW": Int(shellWidth),
            "shellH": Int(shellHeight),
            "radius": appliedBottomRadius,
            "theme": settings.theme.rawValue
        ])
        #if DEBUG
        // 宽度校准量测：壳层分配宽 / 刘海 / 胶囊态 / 当前载荷一起落盘。
        AppLog.warn("IslandGeometry", "岛尺寸已更新", [
            "notchW": Int(overlayNotchWidth),
            "notchH": Int(overlayNotchHeight),
            "capsule": overlayUsesCapsule,
            "expanded": isExpandedHere,
            "activeID": runtime.activeID ?? "nil",
            "notice": noticeCenter.slots.ids.joined(separator: ","),
            "bodyW": Int(size.width),
            "bodyH": Int(size.height),
            "preparedWing": Int(noticeCenter.slots.wingTipPreparedWingWidth),
            "dualWing": Int(noticeCenter.slots.dualFlushWingWidth),
            "offsetX": Int(panelHorizontalOffset)
        ])
        #endif
    }

    /// 展开轴：逐帧驱动——宽用阻尼振子（水平回弹/抖动），高用零回弹贝塞尔。
    /// 两条 withAnimation 同帧会并轨，所以壳尺寸改由 IslandShellSpringDriver 逐帧写入。
    /// 待命：瞬时写入。宽轴弹簧收尾中禁止 snap（否则收缩态先跳一下再扩缩）。
    private func animateShell(to size: CGSize) {
        let fromW = shellWidth
        let fromH = shellHeight
        let dw = abs(size.width - fromW)
        let dh = abs(size.height - fromH)
        guard dw > 0.5 || dh > 0.5 else { return }

        // 收起草稿：内容已切回待命，但壳还比目标高——仍要逐帧收，不能瞬拍。
        let shrinking = size.height < shellHeight - 0.5
        let springRunning = shellMotion.isAnimating
        if expandAxisActive || shrinking || springRunning {
            let collapsing = !isExpandedHere
            let duration = collapsing
                ? IslandMotion.collapseDurationAt1x
                : IslandMotion.expandDurationAt1x
            shellMotion.animate(
                fromWidth: fromW,
                fromHeight: fromH,
                toWidth: size.width,
                toHeight: size.height,
                duration: duration
            )
            AppLog.warn("Island", "壳尺寸动效", [
                "expand": isExpandedHere,
                "holdContent": contentShowsExpanded,
                "springRunning": springRunning,
                "fromW": Int(fromW),
                "fromH": Int(fromH),
                "toW": Int(size.width),
                "toH": Int(size.height),
                "widthSpring": "stiffness 100 / damping 11.0",
                "heightCurve": "0.40,0,0.20,1",
                "heightAxis": "clampNoBounce",
                "ms": Int(duration * 1000)
            ])
            // 半岛：黑底跟 dual body，不跟滞后 shell；壳从音乐全岛弹开时左右不得透壁纸。
            if usesDualFlushChrome, fromW + 24 < size.width {
                AppLog.warn("Island", "双翼黑底按 dual body 铺开（壳宽滞后）", [
                    "shellW": Int(fromW),
                    "dualW": Int(size.width),
                    "fillSpan": Int(IslandChrome.dualFlushFillSpanWidth(dualBodyWidth: size.width))
                ])
            }
            reportShellState(target: size, current: CGSize(width: fromW, height: fromH), animating: true)
            return
        }

        AppLog.debug("Island", "壳尺寸瞬时落位", [
            "w": Int(size.width),
            "h": Int(size.height)
        ])
        shellMotion.snap(width: size.width, height: size.height)
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            shellWidth = size.width
            shellHeight = size.height
        }
        reportShellState(target: size, current: size, animating: false)
    }

    /// 旁路上报壳状态（不依赖 SwiftUI 失效传播）：控制器据此发现「壳停在旧尺寸 / body 不再重算」。
    private func reportShellState(target: CGSize, current: CGSize, animating: Bool) {
        onShellState(target, current, viewModel.panelSize, animating)
    }

    /// 收起（含番茄待命）时用几何尺寸；展开交给内容 Preference。
    /// 多屏：本屏收起不得改写共享 VM——它屏媒体/控制台展开时会被压回刘海高。
    private func syncCompactPanelSizeIfNeeded() {
        // 收起保活窗口内：壳还在缩、展开内容仍要按大面板布局。
        // 此时若把 VM 面板尺寸压回 compact，展开卡会先塌成 32pt → 壳内只剩一段纯黑。
        guard !contentShowsExpanded else { return }
        guard IslandDisplayPolicy.shouldWriteCompactSizeToSharedViewModel(
            overlayIsExpanded: isExpandedHere,
            anySharedExpanded: viewModel.isExpanded
        ) else { return }
        let next = compactSize
        guard abs(next.width - viewModel.panelSize.width) > 0.5
            || abs(next.height - viewModel.panelSize.height) > 0.5
        else { return }
        viewModel.panelSize = next
    }

    private var expandWidthAnimation: Animation? {
        IslandMotion.expandWidthAnimation(
            animationSpeed: settings.animationSpeed,
            isCapsule: overlayUsesCapsule
        )
    }

    private var expandHeightAnimation: Animation? {
        IslandMotion.expandHeightAnimation(animationSpeed: settings.animationSpeed)
    }

    private var morphSpring: Animation {
        IslandMotion.morphSpring(animationSpeed: settings.animationSpeed)
    }

    /// 展开/收起保活期禁 morph；冷启动抑制期内 nil。
    private var shellMorphAnimation: Animation? {
        if expandAxisActive { return nil }
        guard launchShellMorphGate.allowsMorph else { return nil }
        return morphSpring
    }

    private func scheduleLaunchShellMorphUnlock() {
        launchShellMorphGate.scheduleUnlockIfNeeded()
    }

    /// 展开当帧切内容；收起保活 620ms 再切待命，并钉死 compact 消顶缝。
    private func syncContentShowsExpanded(logicalExpanded: Bool) {
        collapseContentHoldTask?.cancel()
        collapseContentHoldTask = nil
        if logicalExpanded {
            contentShowsExpanded = true
            // 玻璃当帧定态：程序展开（指针不在岛上）恒实心黑。
            glassShowsExpanded = wantsExpandedGlass
            AppLog.info("Island", "展开内容瞬时切换（分轴）", [
                "glass": glassShowsExpanded,
                "pointerDriven": overlayExpandedByPointer
            ])
            return
        }
        let holdNs = IslandMotion.collapseContentHoldNanoseconds(
            animationSpeed: settings.animationSpeed
        )
        if holdNs == 0 {
            contentShowsExpanded = false
            glassShowsExpanded = false
            AppLog.info("Island", "收起内容瞬时切换（无壳动画）")
            return
        }
        AppLog.info("Island", "收起内容滞后至竖向落定", [
            "holdMs": Int(holdNs / 1_000_000)
        ])
        collapseContentHoldTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: holdNs)
            guard !Task.isCancelled else { return }
            guard !isExpandedHere else { return }
            contentShowsExpanded = false
            glassShowsExpanded = false
            // 内容已切回待命：允许把共享面板尺寸压回 compact。
            syncCompactPanelSizeIfNeeded()
            // 不再硬拍壳尺寸：宽度弹簧可能还在收尾抖动，拍回去会把抖动截断。
            AppLog.info("Island", "收起内容已切回待命", [
                "shellW": Int(shellWidth),
                "shellH": Int(shellHeight)
            ])
        }
    }

    /// 胶囊态单 tip（并成一颗）：morph 签名用；壳宽跟实测贴内容。
    private var isCapsuleSoloTip: Bool {
        guard overlayUsesCapsule else { return false }
        if runtime.isTransientNoticePage { return true }
        return runtime.activeID == FocusTimerWidget.manifest.id && focusTimer.phase == .completed
    }

    /// 壳层形态签名：变化时走 morph 弹簧（生长/合并），勿与每秒计时绑在一起。
    private var shellMorphSignature: String {
        if usesNotchRightOrb { return "orb" }
        if usesDualFlushChrome {
            return usesDualFlushWithRightOrb ? "dualOrb" : "dual"
        }
        if isCapsuleSoloTip { return "soloTip" }
        if isExpandedHere { return "expanded" }
        if showsMediaFocusCompactDual || showsMediaDownloadCompactDual || showsDownloadFocusCompactDual {
            return "compactDual"
        }
        if showsMediaCompactStandby { return "media" }
        if showsDownloadCompactStandby { return "download" }
        if focusTimer.showsCompactStandby { return "focus" }
        return "compact"
    }
}

private struct IslandBody: View {
    let isExpanded: Bool
    let notchHeight: CGFloat
    let notchWidth: CGFloat
    @ObservedObject var runtime: WidgetRuntime
    @ObservedObject private var focusTimer = FocusTimerSession.shared
    @ObservedObject private var focusTimerSettings = FocusTimerSettings.shared
    @ObservedObject private var nowPlaying = NowPlayingService.shared
    @ObservedObject private var widgetSettings = WidgetSettings.shared
    @ObservedObject private var noticeCenter = IslandNoticeCenter.shared
    @ObservedObject private var downloadSession = DownloadCompleteSession.shared
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    /// 双翼半岛：指针所在侧（该侧加宽出操作按钮）。
    @Environment(\.islandHoverWingSide) private var hoverWingSide

    /// 专注终局：贴刘海双翼 tip（顶距 0），勿走展开页大顶空。
    private var usesFocusCompletedWingTip: Bool {
        runtime.activeID == FocusTimerWidget.manifest.id
            && focusTimer.phase == .completed
    }

    private var usesNotchWingTip: Bool {
        // 会议等通知翼 tip，或专注终局翼 tip；音乐/专注+短 C 走 dualFlush。
        usesFocusCompletedWingTip
            || (isNoticePageActive
                && noticeCenter.slots.anyUsesNotchWingChrome)
    }

    private var usesDualFlushTip: Bool {
        isNoticePageActive
            && noticeCenter.slots.usesDualFlushChrome
    }

    private var usesShortBelowNotchTip: Bool {
        isNoticePageActive
            && (noticeCenter.current?.usesShortBelowNotchChrome == true) // 遗留短 tip；双槽暂无此态
    }

    private var usesNotchRightOrbTip: Bool {
        isNoticePageActive
            && noticeCenter.slots.anyUsesNotchRightOrbChrome
    }

    /// 当前页是否为通知页（瞬时或常驻）：通知 tip 的壳面（翼 tip / 双槽 / 圆岛）判据。
    /// 常驻提示（会议等）同样走 `system.islandNotice`，但 `isTransientNoticePage` 为假，须一并识别，
    /// 否则会退回展开 chrome（顶 / 底 inset）把半岛撑成 77pt 高。
    private var isNoticePageActive: Bool {
        runtime.isTransientNoticePage || runtime.activeID == SystemWidgetID.islandNotice
    }

    private var hidesPageDots: Bool {
        // 瞬时通知不参与翻页点；媒体展开 / 番茄终局单行也不画角点（避免顶空）。
        usesNotchWingTip || usesDualFlushTip || usesShortBelowNotchTip || usesNotchRightOrbTip
            || runtime.isTransientNoticePage
            || runtime.activeID == LiveIslandGate.mediaID
            || (runtime.activeID == FocusTimerWidget.manifest.id
                && focusTimer.phase == .completed)
    }

    private var showsMediaCompactStandby: Bool {
        MediaCompactPresence.isActive
    }

    private var showsDownloadCompactStandby: Bool {
        DownloadCompactPresence.isActive
    }

    /// 收起且无 tip：常驻半岛双翼（左右由 `resolvedLayout` 决定）。
    private var showsResidentCompactDual: Bool {
        guard !noticeCenter.slots.hasNoticePayload,
              case .dual = noticeCenter.slots.resolvedLayout
        else { return false }
        return true
    }

    private var showsMediaFocusCompactDual: Bool {
        showsResidentCompactDual
            && showsMediaCompactStandby
            && focusTimer.showsCompactStandby
            && !showsDownloadCompactStandby
    }

    private var showsMediaDownloadCompactDual: Bool {
        showsResidentCompactDual && showsDownloadCompactStandby && showsMediaCompactStandby
    }

    private var showsDownloadFocusCompactDual: Bool {
        showsResidentCompactDual
            && showsDownloadCompactStandby
            && focusTimer.showsCompactStandby
            && !showsMediaCompactStandby
    }

    /// 收起态内容框高：略小于岛高；与黑底同栈居中后上下各留约 2pt。
    private var compactContentHeight: CGFloat {
        max(0, NotchGeometry.compactPanelHeight(notchHeight: notchHeight) - 4)
    }

    /// 下载常驻必须画「打开」：即便 isExpanded 尚未收完，也优先于 WidgetHost（否则打开钮不在树上）。
    private var prefersDownloadCompactOverExpanded: Bool {
        guard showsDownloadCompactStandby, downloadSession.pending != nil else { return false }
        // 独占 tip / 会议 sticky 仍走展开通知页（会议左 · 下载右由通知页 dual 画）。
        if noticeCenter.slots.primary?.displayLane == .exclusive { return false }
        if noticeCenter.slots.anyKeepsExpandedWithoutHover { return false }
        // 完成态展开大面板（单独全岛）：直接画面板，不画待命翼。
        if showsDownloadCompletedPanel, isExpanded { return false }
        return true
    }

    /// 下载完成 = 展开态大面板：单独全岛、已展开、无其它 tip 覆盖。
    private var showsDownloadCompletedPanel: Bool {
        showsDownloadCompactStandby
            && downloadSession.pending?.phase == .completed
            && !noticeCenter.slots.hasNoticePayload
            && noticeCenter.slots.primary?.displayLane != .exclusive
    }

    /// 计时 / 加时 / 正计时：即便 isExpanded 未收完，也优先画贴刘海待命，禁止 WidgetHost+大顶距把内容顶到刘海下。
    /// 音乐大面板展开时让位（左翼开媒体合法）。
    private var prefersFocusCompactOverExpanded: Bool {
        guard focusTimer.showsCompactStandby else { return false }
        if noticeCenter.slots.primary?.displayLane == .exclusive { return false }
        if noticeCenter.slots.anyKeepsExpandedWithoutHover { return false }
        if isExpanded,
           showsMediaCompactStandby,
           runtime.activeID == LiveIslandGate.mediaID
        {
            return false
        }
        return true
    }

    /// 内容分支签名：切换时禁透明度交叉淡入（壳尺寸仍可走外层弹簧）。
    private var contentBranchSignature: String {
        if showsDownloadCompletedPanel, isExpanded { return "downloadCompletedPanel" }
        if prefersDownloadCompactOverExpanded { return "downloadCompact" }
        if prefersFocusCompactOverExpanded { return "focusCompact" }
        if isExpanded { return "expanded:\(runtime.activeID ?? "nil")" }
        if showsMediaCompactStandby { return "mediaCompact" }
        if showsDownloadCompactStandby { return "downloadCompactIdle" }
        return "empty"
    }

    var body: some View {
        Group {
            if showsDownloadCompletedPanel, isExpanded, let item = downloadSession.pending {
                downloadCompletedPanelBody(item: item)
            } else if prefersDownloadCompactOverExpanded, let item = downloadSession.pending {
                downloadCompactBody(item: item)
            } else if prefersFocusCompactOverExpanded {
                focusCompactStandbyBody()
            } else if isExpanded {
                VStack(spacing: 0) {
                    // 可选顶栏标题（在统一顶距之下）；会议 / 媒体 / 番茄 title 为空，不占行。
                    if showsShellTitle {
                        Text(runtime.activeTitle)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.title)
                            .lineLimit(1)
                            .padding(.horizontal, contentHorizontalInset)
                            .padding(.bottom, 4)
                    }

                    WidgetHostView(runtime: runtime)
                        .padding(.horizontal, contentHorizontalInset)
                }
                .padding(.top, contentTopInset)
                .padding(.bottom, contentBottomInset)
                // 角点用 overlay，避免 Spacer 把 fixedSize 撑成无限宽。
                .overlay(alignment: .top) {
                    if !hidesPageDots {
                        IslandPageCornerDots(runtime: runtime)
                            .padding(.top, max(6, notchHeight * 0.22))
                            .allowsHitTesting(false)
                    }
                }
            } else if isNoticePageActive {
                // 通知页（meetingLead + media 的 dual flush 等半岛场景）：
                // 由 IslandNoticeWidget 通过 WidgetHostView 处理，禁止 showsMediaCompactStandby
                // 路径画一份全岛 MediaCompactStandbyView 盖在右翼 meeting 上。
                // 与 isExpanded 分支保持同一水平边距（翼 tip 7pt；dualFlush / 圆岛为 0），
                // 否则两分支实测宽差 14pt（充裕/警戒态会退到本分支、内容贴死壳边缘）。
                WidgetHostView(runtime: runtime)
                    .padding(.horizontal, contentHorizontalInset)
                    .fixedSize(horizontal: true, vertical: true)
            } else if showsMediaCompactStandby, let snap = nowPlaying.snapshot {
                let remaining = max(0, snap.duration - snap.elapsed)
                let durationText: String = {
                    guard remaining > 0 else { return "0:00" }
                    let m = Int(remaining) / 60
                    let s = Int(remaining) % 60
                    return String(format: "-%d:%02d", m, s)
                }()
                MediaCompactStandbyView(
                    title: snap.title,
                    artwork: snap.artwork,
                    elapsedText: MediaCompactStandbyView.formatElapsed(snap.elapsed),
                    isPlaying: snap.isPlaying,
                    progress: snap.progress,
                    durationText: durationText,
                    onTogglePlay: { NowPlayingService.shared.togglePlayPause() }
                )
                // 内容贴内容排布（行内已留刘海侧 2pt），外缘统一 `contentHorizontal`；壳宽同口径公式。
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .frame(height: compactContentHeight)
                // 悬停展开由 IslandController；点按保留给辅助功能。
                .contentShape(Rectangle())
                .onTapGesture {
                    MediaCompactPresence.openExpandedPanel(reason: "compactTap")
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint(L10n.Media.previewStageExpanded)
            } else if showsDownloadCompactStandby, let item = downloadSession.pending {
                downloadCompactBody(item: item)
            } else {
                Color.clear
                    .frame(width: 1, height: 1)
            }
        }
        // PRODUCT：展开/收起只缓动壳外形；内容分支瞬时替换，禁叠影幻影。
        .animation(nil, value: contentBranchSignature)
        .transaction { transaction in
            if transaction.animation != nil {
                // 外层 expand/morph 弹簧会灌进 if/else，强制本层内容切换无动画。
                transaction.animation = nil
            }
        }
    }

    /// 下载完成展开态大面板：走通知面板 chrome（顶距 / 底距 / 左右边距同瞬时通知）。
    @ViewBuilder
    private func downloadCompletedPanelBody(item: DownloadCompleteItem) -> some View {
        let insets = IslandChrome.insets(for: .notice, notchHeight: notchHeight)
        DownloadCompletedExpandedView(item: item)
            .padding(.top, insets.top)
            .padding(.horizontal, insets.horizontal)
            .padding(.bottom, insets.bottom)
    }

    /// 贴刘海计时待命（含双翼）；供 `prefersFocusCompactOverExpanded` 使用，不依赖 isExpanded。
    @ViewBuilder
    private func focusCompactStandbyBody() -> some View {
        if showsResidentCompactDual,
           case .dual(let left, let right) = noticeCenter.slots.resolvedLayout
        {
            residentDualNotchRow(left: left, right: right)
        } else {
            FocusTimerStandbyView(
                snapshot: focusTimer.snapshot,
                extendStepMinutes: focusTimerSettings.extendStepMinutes,
                onExtend: { FocusTimerSession.shared.extend() },
                onFinishEarly: { FocusTimerSession.shared.finishEarly() },
                onTogglePause: { FocusTimerSession.shared.toggleCountUpPause() }
            )
            // 内容贴内容排布（行内已留刘海侧 2pt），外缘统一 `contentHorizontal`；壳宽同口径公式。
            .padding(.horizontal, IslandChrome.contentHorizontal)
            .frame(height: compactContentHeight)
        }
    }

    /// 常驻半岛双翼：左右完全跟 `resolvedLayout`（会议>下载>计时>音乐>已复制取前二）。
    @ViewBuilder
    private func residentDualNotchRow(
        left: IslandNoticeLayoutSide,
        right: IslandNoticeLayoutSide
    ) -> some View {
        let wings = IslandHoverExpandedMetrics.dualWingWidths(
            base: noticeCenter.slots.dualFlushWingWidth,
            layout: noticeCenter.slots.resolvedLayout,
            hoverSide: hoverWingSide,
            context: IslandHoverExpandedMetrics.Context.current()
        )
        IslandDualNotchWingRow(
            wingWidth: wings.leading,
            trailingWingWidth: wings.trailing
        ) {
            residentDualSideView(left, flushSide: .leading)
        } right: {
            residentDualSideView(right, flushSide: .trailing)
        }
    }

    @ViewBuilder
    private func residentDualSideView(
        _ side: IslandNoticeLayoutSide,
        flushSide: IslandFlushWingStyle.Side
    ) -> some View {
        switch side {
        case .notice:
            Color.clear
        case .focus:
            FocusTimerStandbyView(
                snapshot: focusTimer.snapshot,
                flushSide: flushSide,
                bareWingContent: true,
                extendStepMinutes: focusTimerSettings.extendStepMinutes,
                onExtend: { FocusTimerSession.shared.extend() },
                onFinishEarly: { FocusTimerSession.shared.finishEarly() },
                onTogglePause: { FocusTimerSession.shared.toggleCountUpPause() }
            )
        case .media:
            if let snap = nowPlaying.snapshot {
                let remaining = max(0, snap.duration - snap.elapsed)
                let durationText: String = {
                    guard remaining > 0 else { return "0:00" }
                    let m = Int(remaining) / 60
                    let s = Int(remaining) % 60
                    return String(format: "-%d:%02d", m, s)
                }()
                MediaCompactStandbyView(
                    title: snap.title,
                    artwork: snap.artwork,
                    elapsedText: MediaCompactStandbyView.formatElapsed(snap.elapsed),
                    isPlaying: snap.isPlaying,
                    progress: snap.progress,
                    durationText: durationText,
                    flushSide: flushSide,
                    bareWingContent: true,
                    onTogglePlay: { NowPlayingService.shared.togglePlayPause() }
                )
                .contentShape(Rectangle())
                .onTapGesture {
                    MediaCompactPresence.openExpandedPanel(reason: "compactTap")
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint(L10n.Media.previewStageExpanded)
            }
        case .download:
            if let item = downloadSession.pending {
                DownloadCompactStandbyView(
                    item: item,
                    flushSide: flushSide,
                    bareWingContent: true
                )
            }
        }
    }

    @ViewBuilder
    private func downloadCompactBody(item: DownloadCompleteItem) -> some View {
        if showsResidentCompactDual,
           case .dual(let left, let right) = noticeCenter.slots.resolvedLayout
        {
            residentDualNotchRow(left: left, right: right)
        } else {
            // 仅下载：全岛；内容贴内容排布（行内已留刘海侧 2pt），外缘统一 `contentHorizontal`。
            DownloadCompactStandbyView(item: item)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .frame(height: NotchGeometry.compactPanelHeight(notchHeight: notchHeight), alignment: .center)
        }
    }

    /// 壳层标题行：控制台 / 空态不显示；内容组件 `title` 为空则不显示。
    private var showsShellTitle: Bool {
        !runtime.isTransientNoticePage
            && !runtime.isControlDeckPage
            && !runtime.isShowingEmpty
            && !runtime.activeTitle.isEmpty
    }

    private var chromeSurface: IslandChrome.Surface {
        if usesNotchRightOrbTip { return .notchRightOrb }
        if usesDualFlushTip { return .dualFlush }
        if usesNotchWingTip { return .notchWingTip }
        if usesShortBelowNotchTip { return .shortBelowNotchTip }
        if runtime.isTransientNoticePage { return .notice }
        return .expanded
    }

    private var chromeInsets: IslandChrome.Insets {
        IslandChrome.insets(for: chromeSurface, notchHeight: notchHeight)
    }

    /// 胶囊展开：对称大边距；刘海态仍走原 chrome / 媒体贴顶特例。
    private var usesCapsuleExpandedInsets: Bool {
        usesCapsulePresentation
            && IslandCapsulePresentation.usesExpandedContentInsets(surface: chromeSurface)
    }

    private var contentHorizontalInset: CGFloat {
        if usesCapsuleExpandedInsets {
            return IslandCapsulePresentation.expandedContentInset
        }
        return chromeInsets.horizontal
    }

    private var contentTopInset: CGFloat {
        if usesCapsuleExpandedInsets {
            return IslandCapsulePresentation.expandedContentInset
        }
        // 媒体展开：内容顶 = 刘海下沿，歌名顶挨着；禁 notchHeight+6，也禁贴屏顶的 2pt。
        if chromeSurface == .expanded,
           MediaExpandedContentSize.usesMediaChromeInsets(activeID: runtime.activeID)
        {
            return MediaExpandedContentSize.topInset(notchHeight: notchHeight)
        }
        return chromeInsets.top
    }

    private var contentBottomInset: CGFloat {
        // 翼 tip / 专注终局：高贴齐刘海（=音乐收起），禁止 compactTipBottom 把底边顶出刘海。
        if usesNotchWingTip { return 0 }
        if usesCapsuleExpandedInsets {
            return IslandCapsulePresentation.expandedContentInset
        }
        // 媒体展开：专用收紧底距（小于通用 contentBottom）；勿改 Locked 壳层底距。
        if chromeSurface == .expanded,
           MediaExpandedContentSize.usesMediaChromeInsets(activeID: runtime.activeID)
        {
            return MediaExpandedContentSize.bottomInset
        }
        return chromeInsets.bottom
    }
}

/// 壳尺寸分轴动画驱动器：
/// - 宽：阻尼振子 → **仅水平**回弹/抖动
/// - 高：零过冲贝塞尔 + 起止夹紧 → **竖向禁止**回弹/跳动
/// 逐帧写入 @State；宽度抖动可在高轴落定后继续。
/// `isAnimating` 为 true 时调用方不得 snap / 不得开待命 morph（防收缩态先跳一下）。
final class IslandShellSpringDriver {
    var onFrame: ((CGFloat, CGFloat) -> Void)?

    private var timer: Timer?
    private var startTime: TimeInterval = 0
    private var duration: Double = IslandMotion.expandDurationAt1x

    private var fromW: CGFloat = 0
    private var toW: CGFloat = 0
    private var velW: CGFloat = 0

    private var fromH: CGFloat = 0
    private var toH: CGFloat = 0

    private var lastW: CGFloat = 0
    private var lastH: CGFloat = 0

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// 宽轴弹簧或高轴贝塞尔仍在跑。
    var isAnimating: Bool { timer != nil }

    func animate(
        fromWidth: CGFloat,
        fromHeight: CGFloat,
        toWidth: CGFloat,
        toHeight: CGFloat,
        duration: Double
    ) {
        let t = now
        if timer != nil {
            // 打断进行中的动画：从当前插值位置/速度接着走，避免跳变。
            let (x, v) = widthPositionVelocity(at: t)
            fromW = x
            velW = v
            lastW = x
            let progress = min(1, max(0, (t - startTime) / max(self.duration, 0.001)))
            lastH = Self.clampedHeight(from: fromH, to: toH, progress: progress)
            fromH = lastH
        } else {
            fromW = fromWidth
            fromH = fromHeight
            velW = 0
            lastW = fromWidth
            lastH = fromHeight
        }
        toW = toWidth
        toH = toHeight
        self.duration = duration
        startTime = t
        startTimerIfNeeded()
    }

    /// 瞬时落位（待命尺寸切换）：停止驱动并保留给定尺寸。
    func snap(width: CGFloat, height: CGFloat) {
        stop()
        fromW = width
        fromH = height
        toW = width
        toH = height
        velW = 0
        lastW = width
        lastH = height
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func startTimerIfNeeded() {
        guard timer == nil else { return }
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tick()
            }
        }
        t.tolerance = 0.002
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        let t = now
        let (x, v) = widthPositionVelocity(at: t)
        let progress = min(1, max(0, (t - startTime) / max(duration, 0.001)))
        // 高轴落定后钉死 toH，宽度可继续抖；竖向绝不跟弹簧走。
        let h = progress >= 1
            ? toH
            : Self.clampedHeight(from: fromH, to: toH, progress: progress)

        lastW = x
        lastH = h
        onFrame?(x, h)

        let widthSettled = abs(x - toW) < 0.4 && abs(v) < 6
        if progress >= 1, widthSettled {
            onFrame?(toW, toH)
            lastW = toW
            lastH = toH
            stop()
        }
    }

    /// 高轴插值：贝塞尔进度后再夹进 [min,max](from,to)，杜绝任何过冲。
    private static func clampedHeight(from: CGFloat, to: CGFloat, progress: Double) -> CGFloat {
        let eased = bezierY(progress)
        let raw = from + (to - from) * eased
        let lo = min(from, to)
        let hi = max(from, to)
        return min(max(raw, lo), hi)
    }

    /// 阻尼振子解析解：x(t) = target + e^{-αt}(A cos ωd t + B sin ωd t)
    private func widthPositionVelocity(at t: TimeInterval) -> (CGFloat, CGFloat) {
        let dt = max(0, t - startTime)
        let alpha = IslandMotion.expandSpringDamping / (2 * IslandMotion.expandSpringMass)
        let omega0 = (IslandMotion.expandSpringStiffness / IslandMotion.expandSpringMass).squareRoot()
        let omegaD = max(0.001, (omega0 * omega0 - alpha * alpha).squareRoot())
        let a = Double(fromW - toW)
        let b = (Double(velW) + alpha * a) / omegaD
        let decay = exp(-alpha * dt)
        let c = cos(omegaD * dt)
        let s = sin(omegaD * dt)
        let x = Double(toW) + decay * (a * c + b * s)
        let v = decay * ((-alpha * a + b * omegaD) * c + (-alpha * b - a * omegaD) * s)
        return (CGFloat(x), CGFloat(v))
    }

    private static func bezierY(_ x: Double) -> CGFloat {
        let x1 = IslandMotion.expandHeightCurveX1
        let x2 = IslandMotion.expandHeightCurveX2
        let y1 = IslandMotion.expandHeightCurveY1
        let y2 = IslandMotion.expandHeightCurveY2
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }
        var s = x
        for _ in 0..<10 {
            let cx = bezier(s, x1, x2) - x
            if abs(cx) < 1e-6 { break }
            let d = bezierDerivative(s, x1, x2)
            if abs(d) < 1e-6 { break }
            s = min(max(s - cx / d, 0), 1)
        }
        return CGFloat(bezier(s, y1, y2))
    }

    private static func bezier(_ t: Double, _ p1: Double, _ p2: Double) -> Double {
        let mt = 1 - t
        return 3 * mt * mt * t * p1 + 3 * mt * t * t * p2 + t * t * t
    }

    private static func bezierDerivative(_ t: Double, _ p1: Double, _ p2: Double) -> Double {
        let mt = 1 - t
        return 3 * mt * mt * p1 + 6 * mt * t * (p2 - p1) + 3 * t * t * (1 - p2)
    }
}

/// 内容分支入场：新内容**只淡入**（竖向缩放恒 1，禁跳动）。
/// 仅展开分支启用；收起时待命内容直出，避免壳已收小后出现一段空的纯黑壳。
private struct IslandContentReveal: ViewModifier {
    let animationSpeed: Double
    let enabled: Bool
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(enabled ? (shown ? 1 : 0) : 1)
            .scaleEffect(
                enabled ? (shown ? 1 : IslandMotion.contentRevealScale) : 1,
                anchor: .top
            )
            .onAppear {
                guard enabled else {
                    shown = true
                    return
                }
                withAnimation(IslandMotion.contentReveal(animationSpeed: animationSpeed)) {
                    shown = true
                }
            }
    }
}

/// 外层 clip / hit 形状；双槽右圆岛时关闭，避免 panel 裁切把 Ø32「已复制」改形。
private struct IslandOuterClipModifier: ViewModifier {
    var enabled: Bool
    var shape: IslandOutlineShape

    func body(content: Content) -> some View {
        if enabled {
            content
                .clipShape(shape)
                .contentShape(shape)
        } else {
            content
        }
    }
}
