import AppKit
import SwiftUI

/// 媒体展开面板下限：展开瞬间先写入，避免可点区仍停在小岛高度导致底栏按钮点空。
enum MediaExpandedContentSize {
    /// 展开内容宽（不含壳层 inset）；略收窄，避免展开态过宽。
    static let contentWidth: CGFloat = 280
    /// 有刘海展开：翼行 + 歌名作者 + 进度 + 底栏角钮（不含壳层顶/底距）。
    /// 须贴近真实内容高：偏高会在顶对齐后面板底下留空黑，像「底边距被改大」。
    static let minContentHeight: CGFloat = 146
    /// 胶囊态展开：大封面旁文案 + 进度 + 底栏角钮（不含壳层对称 inset）。
    static let capsuleMinContentHeight: CGFloat = 154
    /// 有刘海展开：相对顶边的可见空隙（略离开刘海；勿回 0 贴顶，也勿用整段 `expandedTopInset`）。
    static let topInset: CGFloat = 4

    /// 点开列表/设备时相对无 sheet 面板多出来的高度（按可见行数；默认按上限 3 行）。
    static func sheetPanelExtraHeight(visibleRows: Int = MediaExpandedMetrics.sheetMaxVisibleRows) -> CGFloat {
        MediaExpandedMetrics.stackSpacing
            + MediaExpandedMetrics.sheetContentHeight(visibleRows: visibleRows)
    }

    /// 兼容旧调用：按三行上限。
    static var sheetPanelExtraHeight: CGFloat {
        sheetPanelExtraHeight(visibleRows: MediaExpandedMetrics.sheetMaxVisibleRows)
    }

    /// 面板下限须与真机壳层 inset 一致：胶囊用对称 `expandedContentInset`，刘海用 topInset + contentBottom。
    /// 若胶囊仍按刘海 4+7 算高度，底栏运输键/角钮会被圆弧裁掉。
    static func panelSize(isCapsule: Bool = false) -> CGSize {
        let contentH = isCapsule ? capsuleMinContentHeight : minContentHeight
        if isCapsule {
            let inset = IslandCapsulePresentation.expandedContentInset
            return CGSize(
                width: contentWidth + inset * 2,
                height: inset + contentH + inset
            )
        }
        return CGSize(
            width: contentWidth + IslandChrome.horizontalInsetTotal,
            height: topInset + contentH + IslandChrome.contentBottom
        )
    }

    /// 内嵌列表/设备展开时的面板目标高：按可见行数抬高，避免设备少时底下留空。
    static func panelSizeWithSheet(
        isCapsule: Bool = false,
        visibleRows: Int = MediaExpandedMetrics.sheetMaxVisibleRows
    ) -> CGSize {
        let base = panelSize(isCapsule: isCapsule)
        return CGSize(
            width: base.width,
            height: base.height + sheetPanelExtraHeight(visibleRows: visibleRows)
        )
    }

    /// Preference 上报尺寸不得低于媒体下限（防无 chrome 内容高压矮面板）。
    static func resolvedPreferenceSize(_ measured: CGSize, isCapsule: Bool) -> CGSize {
        let floor = panelSize(isCapsule: isCapsule)
        return CGSize(
            width: max(measured.width, floor.width),
            height: max(measured.height, floor.height)
        )
    }

    /// 媒体页展开应写入的面板：不低于媒体下限；若仍带着控制台等它页大尺寸则**缩回**下限。
    /// 禁止 `max(current, floor)` 单独抬高——否则 `lastStable`/保展开热区残留 660×300，移出小岛仍像大感应区。
    static func resolvedExpandPanelSize(
        current: CGSize,
        isCapsule: Bool = false,
        otherPageWidthSlop: CGFloat = 80,
        otherPageHeightSlop: CGFloat = 40
    ) -> CGSize {
        let floor = panelSize(isCapsule: isCapsule)
        if current.width > floor.width + otherPageWidthSlop
            || current.height > floor.height + otherPageHeightSlop
        {
            return floor
        }
        return CGSize(
            width: max(current.width, floor.width),
            height: max(current.height, floor.height)
        )
    }
}

/// 设置预览边距：收起贴真岛；展开顶距用「可见」inset（预览无刘海盲区，勿照搬真岛顶 0）。
enum MediaPreviewChrome {
    /// 收起态左右内边距（与真岛 `padding(.horizontal, 10)` 相同）。
    static let compactHorizontal: CGFloat = 10
    /// 收起态内容框高（预览用参考刘海高）；真机由 IslandContentView 按实时刘海算。
    static var compactContentHeight: CGFloat {
        max(0, NotchGeometry.compactPanelHeight(notchHeight: NotchGeometry.compactIslandHeight) - 4)
    }
    /// 展开态预览顶距：无硬件遮挡，留一小段可见空隙；禁止用 0（顶贴黑边），也禁止照搬含盲区的 `expandedTopInset`。
    static var expandedTop: CGFloat {
        IslandChrome.previewExpandedVisibleTopInset()
    }
    static var expandedBottom: CGFloat { IslandChrome.contentBottom }
    static var expandedHorizontal: CGFloat { IslandChrome.contentHorizontal }
}

/// 媒体岛卡：设置预览与岛上真机共用。
/// 律动 / 进度一律跟封面主色；刘海与胶囊仅歌名·歌手位置不同（刘海在顶行下，胶囊在封面旁）。
struct MediaIslandCardView: View {
    let title: String
    let artist: String
    let artwork: NSImage?
    let appIcon: NSImage?
    let isPlaying: Bool
    let progress: Double
    let elapsedText: String
    let durationText: String
    /// 当前 Now Playing 宿主；用于判断能否读播放列表。
    var sourceBundleID: String? = nil
    var onTogglePlay: (() -> Void)?
    var onPrevious: (() -> Void)?
    var onNext: (() -> Void)?
    var onSeek: ((Double) -> Void)?
    /// 设置预览关动画，避免库卡/详情 TimelineView 30fps 拖垮设置窗。
    var animatedEqualizer: Bool = true
    /// 设置预览无真刘海时的占位宽。
    var previewNotchWidth: CGFloat = 110
    var previewNotchHeight: CGFloat = 32

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    @ObservedObject private var soundSession = SoundSession.shared

    @State private var isDragging = false
    @State private var dragProgress: Double = 0
    /// 点击后立刻翻转，不等 MediaRemote 回写（否则暂停图标会顿一下）。
    @State private var optimisticPlaying: Bool? = nil
    @State private var expandedSheet: ExpandedSheet = .none
    @State private var queueItems: [MediaQueueItem] = []
    @State private var queueLoading = false

    private enum ExpandedSheet {
        case none
        case queue
        case devices
    }

    private var canShowQueueButton: Bool {
        MediaQueueProvider.canProvideQueue(bundleIdentifier: sourceBundleID)
    }

    private var shownProgress: Double {
        isDragging ? dragProgress : min(max(progress, 0), 1)
    }

    private var shownPlaying: Bool {
        optimisticPlaying ?? isPlaying
    }

    private var notchWidth: CGFloat {
        envNotchWidth > 40 ? envNotchWidth : previewNotchWidth
    }

    private var notchHeight: CGFloat {
        envNotchHeight > 10 ? envNotchHeight : previewNotchHeight
    }

    /// 有刘海封面边长贴合刘海高度，避免翼行高于刘海。
    private var notchArtworkSide: CGFloat {
        min(32, max(26, notchHeight - 4))
    }

    /// 封面主色：律动/进度共用；切歌封面未到时沿用上一首（粘性）。
    private var artworkAccent: NSColor { MediaArtworkAccent.stickyColor(from: artwork) }
    private var artworkAccentColor: Color { Color(nsColor: artworkAccent) }
    private var artworkAccentSoft: Color {
        Color(nsColor: MediaArtworkAccent.softProgressColor(from: artworkAccent))
    }

    /// 切歌换色令牌：配合 `.animation(nil, value:)`，禁止从旧封面色插值过渡。
    private var artworkAccentToken: Int {
        MediaArtworkAccent.token(for: artworkAccent)
    }

    private var progressFill: LinearGradient {
        LinearGradient(
            colors: [artworkAccentSoft, artworkAccentColor],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    var body: some View {
        Group {
            if usesCapsulePresentation {
                capsuleBody
            } else {
                notchBody
            }
        }
        .frame(width: MediaExpandedContentSize.contentWidth)
        // 整卡在屏即整岛 Liquid Glass（仅音乐展开态；与列表是否打开无关）。
        .background(
            Color.clear.preference(
                key: MediaIslandSheetGlassBandKey.self,
                value: MediaExpandedMetrics.expandedPanelGlassActive
            )
        )
        // 禁止在此 reportIslandPanelSize：上报的是无 chrome 内容高，会在 allowPanelShrink
        // 窗口内把面板压矮，IslandBody 仍加 inset → 底栏/角钮被圆弧裁掉。
        .onAppear {
            soundSession.start()
            AppLog.debug("Media", "媒体展开卡已显示", [
                "capsule": usesCapsulePresentation,
                "queueButton": canShowQueueButton,
                "bundle": sourceBundleID ?? "nil"
            ])
        }
        .onChange(of: isPlaying) { _, newValue in
            if optimisticPlaying == nil { return }
            optimisticPlaying = nil
            _ = newValue
        }
        .onChange(of: sourceBundleID) { _, _ in
            if !canShowQueueButton, expandedSheet == .queue {
                expandedSheet = .none
                queueItems = []
                queueLoading = false
                DispatchQueue.main.async {
                    IslandController.shared?.collapseMediaExpandedSheetPanel(
                        reason: "mediaQueueUnsupported"
                    )
                }
                AppLog.info("Media", "播放源不支持列表，已收起列表面板", [
                    "bundle": sourceBundleID ?? "nil"
                ])
            }
        }
        .onChange(of: soundSession.outputDevices.count) { _, _ in
            syncDevicesSheetHeight(reason: "mediaDevicesCount")
        }
        .onAppear {
            if MediaRouteDebugMock.enabled, expandedSheet == .devices {
                syncDevicesSheetHeight(reason: "mediaRouteMockAppear")
            }
        }
    }

    /// 有刘海：顶行封面 / 中空 / 律动，歌名·歌手在下一行；进度与律动跟封面色。
    private var notchBody: some View {
        VStack(alignment: .leading, spacing: MediaExpandedMetrics.stackSpacing) {
            HStack(alignment: .center, spacing: 0) {
                artworkView(side: notchArtworkSide)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Color.clear
                    .frame(width: min(notchWidth, MediaExpandedContentSize.contentWidth * 0.55))
                MediaAudioEqualizerView(
                    isPlaying: shownPlaying,
                    tint: artworkAccentColor,
                    animated: animatedEqualizer
                )
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityHidden(true)
                .id(artworkAccentToken)
                .transaction { $0.animation = nil }
            }
            .frame(height: max(notchArtworkSide, 28))

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.system(size: MediaExpandedMetrics.titleFontSize, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(artist.isEmpty ? " " : artist)
                    .font(.system(size: MediaExpandedMetrics.artistFontSize, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.55))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            progressBar(fill: progressFill, glow: artworkAccentColor)
                .id(artworkAccentToken)
                .transaction { $0.animation = nil }
            transportCluster()

            if expandedSheet != .none {
                expandedSheetPanel
                    // 只用透明度：slide 会把底栏一起顶晃。
                    .transition(.opacity)
            }
        }
    }

    /// 胶囊：封面旁歌名·歌手，右侧律动；进度与律动跟封面色（与刘海仅文案位置不同）。
    private var capsuleBody: some View {
        VStack(alignment: .leading, spacing: MediaExpandedMetrics.stackSpacing) {
            HStack(alignment: .center, spacing: MediaExpandedMetrics.metaSpacing) {
                artworkView(side: MediaExpandedMetrics.artworkSide)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: MediaExpandedMetrics.titleFontSize, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text(artist.isEmpty ? " " : artist)
                        .font(.system(size: MediaExpandedMetrics.artistFontSize, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                MediaAudioEqualizerView(
                    isPlaying: shownPlaying,
                    tint: artworkAccentColor,
                    animated: animatedEqualizer
                )
                .accessibilityHidden(true)
                .id(artworkAccentToken)
                .transaction { $0.animation = nil }
            }

            progressBar(fill: progressFill, glow: artworkAccentColor)
                .id(artworkAccentToken)
                .transaction { $0.animation = nil }
            transportCluster()

            if expandedSheet != .none {
                expandedSheetPanel
                    .transition(.opacity)
            }
        }
    }

    /// 路由列表数据：调试 mock 开着时用假设备（验收高度）。
    private var routeDevices: [SoundOutputDevice] {
        MediaRouteDebugMock.enabled ? MediaRouteDebugMock.devices : soundSession.outputDevices
    }

    /// 设备列表可见行数（空态按 1；上限 3）。
    private var devicesSheetVisibleRows: Int {
        let count = routeDevices.count
        if count <= 0 { return 1 }
        return min(count, MediaExpandedMetrics.sheetMaxVisibleRows)
    }

    private var expandedSheetPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 细短分隔线；禁止全宽粗线 + 灰底（会像「白线下灰带」）。
            Rectangle()
                .fill(Color.white.opacity(MediaExpandedMetrics.sheetHairlineOpacity))
                .frame(height: MediaExpandedMetrics.sheetHairlineHeight)
                .padding(.horizontal, MediaExpandedMetrics.sheetHairlineHorizontalInset)
                .padding(.bottom, MediaExpandedMetrics.sheetHairlineBottomPadding)

            switch expandedSheet {
            case .queue:
                queueSheetContent
            case .devices:
                devicesSheetContent
            case .none:
                EmptyView()
            }
        }
        // 高度跟内容走；设备少时禁止再 minHeight 撑出底下空白。
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(.horizontal, 2)
        .padding(.bottom, 2)
        // 玻璃由岛壳整岛 `.glassEffect` 绘制；此处禁止再叠一层。
        .allowsHitTesting(true)
    }

    @ViewBuilder
    private var queueSheetContent: some View {
        if queueLoading {
            Text(L10n.Media.queueEmpty)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.45))
                .padding(.vertical, 8)
        } else if queueItems.isEmpty {
            Text(L10n.Media.queueEmpty)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.45))
                .padding(.vertical, 8)
        } else {
            let visible = min(queueItems.count, MediaExpandedMetrics.sheetMaxVisibleRows)
            let listH = MediaExpandedMetrics.sheetListHeight(visibleRows: max(visible, 1))
            // 浮层 NSPanel 上系统 ScrollView 经常滚不动；与控制台同用手动滚轮区。
            AlwaysVisibleScrollView(viewportFill: nil, usesCompositingGroup: false) {
                LazyVStack(alignment: .leading, spacing: MediaExpandedMetrics.sheetRowSpacing) {
                    ForEach(queueItems) { item in
                        Button {
                            MediaQueueProvider.playQueueItem(
                                index: item.index,
                                bundleIdentifier: sourceBundleID
                            )
                        } label: {
                            HStack(spacing: 10) {
                                Text(item.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text(item.artist)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.45))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 12)
                            .frame(height: MediaExpandedMetrics.sheetRowHeight)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(
                                    cornerRadius: MediaExpandedMetrics.sheetRowCornerRadius,
                                    style: .continuous
                                )
                                .fill(Color.white.opacity(MediaExpandedMetrics.sheetRowFillOpacity))
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: listH)
        }
    }

    @ViewBuilder
    private var devicesSheetContent: some View {
        let devices = routeDevices
        if devices.isEmpty {
            Text(L10n.Media.routeEmpty)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.45))
                .frame(
                    maxWidth: .infinity,
                    minHeight: MediaExpandedMetrics.sheetEmptyContentHeight,
                    alignment: .leading
                )
        } else {
            let listH = MediaExpandedMetrics.sheetListHeight(
                visibleRows: min(devices.count, MediaExpandedMetrics.sheetMaxVisibleRows)
            )
            // 浮层上系统 ScrollView 滚不动；手动滚轮监视（无滚动条）。
            AlwaysVisibleScrollView(viewportFill: nil, usesCompositingGroup: false) {
                LazyVStack(alignment: .leading, spacing: MediaExpandedMetrics.sheetRowSpacing) {
                    ForEach(devices) { device in
                        Button {
                            if MediaRouteDebugMock.enabled {
                                AppLog.debug("Media", "路由 mock 中，跳过真实切换", [
                                    "uid": device.uid
                                ])
                                return
                            }
                            soundSession.selectOutput(uid: device.uid)
                            AppLog.info("Media", "切换输出设备", [
                                "uid": device.uid,
                                "capsule": usesCapsulePresentation
                            ])
                        } label: {
                            deviceRouteRow(device)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: listH)
        }
    }

    private func syncDevicesSheetHeight(reason: String) {
        guard expandedSheet == .devices else { return }
        let count = routeDevices.count
        let rows = count <= 0 ? 1 : min(count, MediaExpandedMetrics.sheetMaxVisibleRows)
        IslandController.shared?.expandMediaExpandedSheetPanel(
            reason: "\(reason):\(count)",
            visibleRows: rows
        )
        AppLog.debug("Media", "输出设备数变化，已同步内嵌高度", [
            "count": count,
            "rows": rows,
            "mock": MediaRouteDebugMock.enabled
        ])
    }

    private func deviceRouteRow(_ device: SoundOutputDevice) -> some View {
        HStack(spacing: 10) {
            Image(systemName: device.routeSymbolName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.92))
                .frame(width: 22, height: 22)
            Text(device.name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 4)
            ZStack {
                Circle()
                    .strokeBorder(Color.white.opacity(device.isDefault ? 0 : 0.28), lineWidth: 1.5)
                    .background(
                        Circle().fill(device.isDefault ? Color.white : Color.clear)
                    )
                if device.isDefault {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                }
            }
            .frame(width: 18, height: 18)
        }
        .padding(.horizontal, 12)
        .frame(height: MediaExpandedMetrics.sheetRowHeight)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(
                cornerRadius: MediaExpandedMetrics.sheetRowCornerRadius,
                style: .continuous
            )
            .fill(Color.white.opacity(MediaExpandedMetrics.sheetRowFillOpacity))
        )
        .contentShape(Rectangle())
    }

    /// 底栏：左列表（可读时）/ 中运输键 / 右输出设备。刘海与胶囊共用。
    private func transportCluster() -> some View {
        HStack(spacing: 0) {
            if canShowQueueButton {
                cornerChromeButton(
                    symbol: "list.bullet",
                    highlighted: expandedSheet == .queue,
                    label: L10n.Media.queueA11y,
                    action: { toggleExpandedSheet(.queue) }
                )
                Spacer(minLength: 0)
            } else {
                Color.clear.frame(
                    width: MediaExpandedMetrics.cornerControlDiameter,
                    height: MediaExpandedMetrics.cornerControlDiameter
                )
                Spacer(minLength: 0)
            }
            HStack(spacing: MediaExpandedMetrics.transportClusterSpacing) {
                transportButton(
                    symbol: "backward.fill",
                    diameter: MediaExpandedMetrics.skipDiameter,
                    pointSize: MediaExpandedMetrics.skipIconPointSize,
                    foreground: .white.withAlphaComponent(MediaExpandedMetrics.secondaryControlAlpha),
                    background: .clear,
                    label: L10n.Media.previousA11y,
                    action: onPrevious
                )
                transportButton(
                    symbol: shownPlaying ? "pause.fill" : "play.fill",
                    diameter: MediaExpandedMetrics.transportDiameter,
                    pointSize: MediaExpandedMetrics.transportIconPointSize,
                    foreground: .white,
                    background: .clear,
                    label: shownPlaying ? L10n.Media.pauseA11y : L10n.Media.playA11y,
                    action: {
                        optimisticPlaying = !shownPlaying
                        AppLog.info("Media", "播放按钮乐观翻转", ["nextPlaying": optimisticPlaying ?? false])
                        onTogglePlay?()
                    }
                )
                transportButton(
                    symbol: "forward.fill",
                    diameter: MediaExpandedMetrics.skipDiameter,
                    pointSize: MediaExpandedMetrics.skipIconPointSize,
                    foreground: .white.withAlphaComponent(MediaExpandedMetrics.secondaryControlAlpha),
                    background: .clear,
                    label: L10n.Media.nextA11y,
                    action: onNext
                )
            }
            Spacer(minLength: 0)
            cornerChromeButton(
                symbol: "airplayaudio",
                highlighted: expandedSheet == .devices,
                showsFill: false,
                label: L10n.Media.routeA11y,
                action: { toggleExpandedSheet(.devices) }
            )
        }
        .frame(height: max(
            MediaExpandedMetrics.transportDiameter,
            MediaExpandedMetrics.cornerControlDiameter
        ))
        .zIndex(2)
    }

    /// 角钮：列表仍用圆角方半透底；设备路由钮无底色，仅图标（固定 AirPlay）。
    private func cornerChromeButton(
        symbol: String,
        highlighted: Bool,
        showsFill: Bool = true,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        let side = MediaExpandedMetrics.cornerControlDiameter
        return ZStack {
            if showsFill {
                RoundedRectangle(
                    cornerRadius: MediaExpandedMetrics.cornerControlCornerRadius,
                    style: .continuous
                )
                .fill(Color.white.opacity(
                    highlighted
                        ? MediaExpandedMetrics.routeButtonFillOpacity
                        : MediaExpandedMetrics.routeButtonFillOpacity * 0.45
                ))
                .frame(width: side, height: side)
            }
            transportButton(
                symbol: symbol,
                diameter: side,
                pointSize: MediaExpandedMetrics.cornerIconPointSize,
                foreground: .white.withAlphaComponent(
                    highlighted ? 0.92 : MediaExpandedMetrics.secondaryControlAlpha
                ),
                background: .clear,
                label: label,
                action: action
            )
        }
        .frame(width: side, height: side)
        .contentShape(
            RoundedRectangle(
                cornerRadius: MediaExpandedMetrics.cornerControlCornerRadius,
                style: .continuous
            )
        )
    }

    private func toggleExpandedSheet(_ sheet: ExpandedSheet) {
        if expandedSheet == sheet {
            withAnimation(.easeOut(duration: 0.22)) {
                expandedSheet = .none
            }
            queueItems = []
            queueLoading = false
            AppLog.info("Media", "收起媒体内嵌面板", [
                "sheet": "\(sheet)",
                "capsule": usesCapsulePresentation
            ])
            // 先缩面板再等内容淡出结束，避免底栏随高度回弹晃一下。
            IslandController.shared?.collapseMediaExpandedSheetPanel(
                reason: "mediaSheetDismiss:\(sheet)"
            )
            return
        }
        // 先抬到含 sheet 的面板高，再淡入内容；禁止 slide + Preference 抢帧。
        // 设备：按当前台数（上限 3）抬高，避免底下空白。
        let openRows: Int = {
            switch sheet {
            case .devices:
                return devicesSheetVisibleRows
            case .queue, .none:
                return MediaExpandedMetrics.sheetMaxVisibleRows
            }
        }()
        IslandController.shared?.expandMediaExpandedSheetPanel(
            reason: "mediaSheetOpen:\(sheet)",
            visibleRows: openRows
        )
        withAnimation(.easeOut(duration: 0.22)) {
            expandedSheet = sheet
        }
        AppLog.info("Media", "展开媒体内嵌面板", [
            "sheet": "\(sheet)",
            "bundle": sourceBundleID ?? "nil",
            "rows": openRows,
            "capsule": usesCapsulePresentation
        ])
        if sheet == .queue {
            queueLoading = true
            queueItems = []
            Task { @MainActor in
                let items = await MediaQueueProvider.fetchQueue(bundleIdentifier: sourceBundleID)
                guard expandedSheet == .queue else { return }
                queueItems = items
                queueLoading = false
                let rows = items.isEmpty
                    ? 1
                    : min(items.count, MediaExpandedMetrics.sheetMaxVisibleRows)
                IslandController.shared?.expandMediaExpandedSheetPanel(
                    reason: "mediaQueueLoaded",
                    visibleRows: rows
                )
                AppLog.debug("Media", "播放列表已载入", ["count": items.count, "rows": rows])
            }
        } else if sheet == .devices {
            soundSession.start()
        }
    }

    @ViewBuilder
    private func transportButton(
        symbol: String,
        diameter: CGFloat,
        pointSize: CGFloat,
        foreground: NSColor,
        background: NSColor,
        label: String,
        action: (() -> Void)?
    ) -> some View {
        let isSolid = background.alphaComponent > 0.05
        ZStack {
            // 白底正圆交给 SwiftUI，避免 NSView 被拉扁后 cornerRadius 看起来像椭圆。
            if isSolid {
                Circle()
                    .fill(Color(nsColor: background))
                    .frame(width: diameter, height: diameter)
            }
            MediaTransportAppKitButton(
                symbolName: symbol,
                pointSize: pointSize,
                diameter: diameter,
                foreground: foreground,
                background: .clear,
                accessibilityLabel: label,
                action: { action?() }
            )
            .frame(width: diameter, height: diameter)
        }
        .frame(width: diameter, height: diameter)
        .aspectRatio(1, contentMode: .fit)
        .clipShape(Circle())
        .contentShape(Circle())
    }

    private func artworkView(side: CGFloat) -> some View {
        let corner = max(6, side * 0.22)
        let badge = max(11, side * 0.36)
        return ZStack(alignment: .bottomTrailing) {
            ZStack {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(Color.white.opacity(0.10))
                if let artwork {
                    Image(nsImage: artwork)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: side, height: side)
                        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: side * 0.36, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.75))
                }
            }
            .frame(width: side, height: side)
            .shadow(color: .black.opacity(0.40), radius: 4, y: 1)

            if let appIcon {
                Image(nsImage: appIcon)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: badge, height: badge)
                    .padding(1)
                    .background(
                        RoundedRectangle(cornerRadius: badge * 0.28, style: .continuous)
                            .fill(Color.black.opacity(0.78))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: badge * 0.28, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: badge * 0.28, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.5)
                    )
                    .offset(x: 2, y: 2)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: side, height: side)
    }

    private func progressBar(fill: LinearGradient, glow: Color) -> some View {
        let trackH = MediaExpandedMetrics.progressTrackHeight
        let thumb = MediaExpandedMetrics.progressThumb
        return VStack(spacing: 4) {
            GeometryReader { geo in
                let width = max(geo.size.width, 1)
                let thumbX = width * shownProgress
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.20))
                        .frame(height: trackH)

                    Capsule()
                        .fill(fill)
                        .frame(width: max(thumbX, shownProgress > 0 ? trackH : 0), height: trackH)
                        .shadow(color: glow.opacity(0.40), radius: 3, y: 0)

                    Circle()
                        .fill(Color.white)
                        .frame(width: thumb, height: thumb)
                        .shadow(color: glow.opacity(0.65), radius: 4)
                        .shadow(color: Color.white.opacity(0.50), radius: 1.5)
                        .overlay(
                            Circle()
                                .fill(glow)
                                .frame(width: 3, height: 3)
                        )
                        .offset(x: thumbX - thumb / 2)
                        .opacity(shownProgress > 0.01 || isDragging ? 1 : 0)
                }
                .frame(maxHeight: .infinity, alignment: .center)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            isDragging = true
                            dragProgress = min(max(value.location.x / width, 0), 1)
                        }
                        .onEnded { value in
                            let p = min(max(value.location.x / width, 0), 1)
                            dragProgress = p
                            isDragging = false
                            onSeek?(p)
                        }
                )
            }
            .frame(height: 12)

            HStack {
                Text(elapsedText)
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.45))
                Spacer(minLength: 0)
                Text(durationText)
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.45))
            }
        }
    }

    /// 设置页 / 库卡样张（律动条默认静止，防设置窗卡顿）。
    static func previewSample(animatedEqualizer: Bool = false) -> MediaIslandCardView {
        MediaIslandCardView(
            title: L10n.Media.previewSampleTitle,
            artist: L10n.Media.previewSampleArtist,
            artwork: previewArtwork,
            appIcon: NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Music")
                .map { NSWorkspace.shared.icon(forFile: $0.path) },
            isPlaying: true,
            progress: 0.68,
            elapsedText: "2:59",
            durationText: "-1:28",
            animatedEqualizer: animatedEqualizer
        )
    }

    /// 播放小岛 / 展开面板样张共用假封面（只生成一次）。
    static let previewArtwork: NSImage = makePreviewArtwork()

    /// 假封面：珊瑚渐变 + 音符，避免样张左侧空白。
    private static func makePreviewArtwork() -> NSImage {
        let size = NSSize(width: 128, height: 128)
        let image = NSImage(size: size)
        image.lockFocus()
        defer { image.unlockFocus() }

        let rect = NSRect(origin: .zero, size: size)
        NSGradient(colors: [
            NSColor(calibratedRed: 1.0, green: 0.42, blue: 0.29, alpha: 1),
            NSColor(calibratedRed: 0.55, green: 0.10, blue: 0.38, alpha: 1),
            NSColor(calibratedRed: 0.18, green: 0.06, blue: 0.28, alpha: 1)
        ])?.draw(in: rect, angle: -48)

        if let symbol = NSImage(systemSymbolName: "music.note", accessibilityDescription: nil)?
            .withSymbolConfiguration(
                NSImage.SymbolConfiguration(pointSize: 46, weight: .semibold)
                    .applying(NSImage.SymbolConfiguration(paletteColors: [.white.withAlphaComponent(0.92)]))
            ) {
            let noteSize = NSSize(width: 52, height: 52)
            let noteRect = NSRect(
                x: (size.width - noteSize.width) / 2,
                y: (size.height - noteSize.height) / 2 - 2,
                width: noteSize.width,
                height: noteSize.height
            )
            symbol.draw(in: noteRect, from: .zero, operation: .sourceOver, fraction: 1)
        }
        return image
    }
}

// MARK: - AppKit 播放控件（岛上首击可靠）

/// 暂停 / 切歌：`NSButton` + 按下缩放闪白；避免 `NSHostingView` 吞掉 SwiftUI 首击。
private struct MediaTransportAppKitButton: NSViewRepresentable {
    let symbolName: String
    let pointSize: CGFloat
    let diameter: CGFloat
    let foreground: NSColor
    let background: NSColor
    let accessibilityLabel: String
    let action: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(action: action) }

    func makeNSView(context: Context) -> MediaTransportNSButton {
        let button = MediaTransportNSButton(diameter: diameter)
        button.target = context.coordinator
        button.action = #selector(Coordinator.tap(_:))
        context.coordinator.button = button
        button.apply(
            symbolName: symbolName,
            pointSize: pointSize,
            foreground: foreground,
            background: background,
            accessibilityLabel: accessibilityLabel
        )
        return button
    }

    func updateNSView(_ button: MediaTransportNSButton, context: Context) {
        context.coordinator.action = action
        context.coordinator.button = button
        button.apply(
            symbolName: symbolName,
            pointSize: pointSize,
            foreground: foreground,
            background: background,
            accessibilityLabel: accessibilityLabel
        )
    }

    final class Coordinator: NSObject {
        var action: () -> Void
        weak var button: MediaTransportNSButton?
        init(action: @escaping () -> Void) { self.action = action }

        @objc func tap(_ sender: Any?) {
            AppLog.info("Media", "AppKit 播放控件已点击")
            button?.playTapFeedback()
            action()
        }
    }
}

private final class MediaTransportNSButton: NSButton {
    private let diameter: CGFloat
    private var baseBackground = NSColor.clear
    private var currentSymbol = ""
    private var currentForegroundToken: Int = 0
    private var isPressing = false

    init(diameter: CGFloat) {
        self.diameter = diameter
        super.init(frame: NSRect(x: 0, y: 0, width: diameter, height: diameter))
        isBordered = false
        setButtonType(.momentaryChange)
        focusRingType = .none
        wantsLayer = true
        layer?.masksToBounds = true
        imagePosition = .imageOnly
        // 自绘正中图标，禁止再缩放，否则 pause 易偏心。
        imageScaling = .scaleNone
        (cell as? NSButtonCell)?.highlightsBy = []
        (cell as? NSButtonCell)?.showsStateBy = []
        setContentHuggingPriority(.required, for: .horizontal)
        setContentHuggingPriority(.required, for: .vertical)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .vertical)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var intrinsicContentSize: NSSize {
        NSSize(width: diameter, height: diameter)
    }

    override func layout() {
        super.layout()
        // 锁正方形；白底圆由 SwiftUI Circle 提供，这里不再改 anchor（改锚易显椭圆）。
        if abs(bounds.width - diameter) > 0.5 || abs(bounds.height - diameter) > 0.5 {
            setFrameSize(NSSize(width: diameter, height: diameter))
        }
        layer?.cornerRadius = 0
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        bounds.contains(point) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        setPressed(true)
        super.mouseDown(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        setPressed(false)
        super.mouseUp(with: event)
    }

    override func mouseExited(with event: NSEvent) {
        setPressed(false)
        super.mouseExited(with: event)
    }

    /// 点击回弹：仅透明度，禁止闪白底 / scale（路由钮点开会叠岛高动画，易显晃）。
    func playTapFeedback() {
        setPressed(true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) { [weak self] in
            self?.setPressed(false)
        }
    }

    private func setPressed(_ pressed: Bool) {
        guard isPressing != pressed else { return }
        isPressing = pressed
        // 只用透明度，不用 layer scale / 白底闪（scale + 非正方 bounds 会显成椭圆；白底像抖动）。
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = pressed ? 0.05 : 0.12
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            animator().alphaValue = pressed ? 0.62 : 1.0
        }
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    func apply(
        symbolName: String,
        pointSize: CGFloat,
        foreground: NSColor,
        background: NSColor,
        accessibilityLabel: String
    ) {
        baseBackground = background
        let fgToken = MediaArtworkAccent.token(for: foreground)
        // 符号或前景变化才换图；高亮改 alpha 也要刷新，但不能每帧打断按下态。
        if currentSymbol != symbolName || currentForegroundToken != fgToken {
            currentSymbol = symbolName
            currentForegroundToken = fgToken
            image = Self.makeCenteredIcon(
                symbolName: symbolName,
                canvas: diameter,
                pointSize: pointSize,
                foreground: foreground
            )
        }
        contentTintColor = nil
        layer?.masksToBounds = true
        layer?.cornerRadius = 0
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.transform = CATransform3DIdentity
        if !isPressing {
            alphaValue = 1
        }
        layer?.shadowOpacity = 0
        toolTip = accessibilityLabel
        setAccessibilityLabel(accessibilityLabel)
    }

    /// 在 diameter×diameter 画布上几何居中画播放控件图标。
    private static func makeCenteredIcon(
        symbolName: String,
        canvas: CGFloat,
        pointSize: CGFloat,
        foreground: NSColor
    ) -> NSImage {
        let size = NSSize(width: canvas, height: canvas)
        return NSImage(size: size, flipped: false) { rect in
            foreground.setFill()
            switch symbolName {
            case "pause.fill":
                // 紧凑双杠（Apple Music 风格）：杠细、间距窄，避免「猪鼻子」。
                let barW = canvas * 0.11
                let barH = canvas * 0.36
                let gap = canvas * 0.065
                let totalW = barW * 2 + gap
                let x0 = rect.midX - totalW / 2
                let y0 = rect.midY - barH / 2
                let radius = min(barW / 2, 1.6)
                NSBezierPath(
                    roundedRect: NSRect(x: x0, y: y0, width: barW, height: barH),
                    xRadius: radius,
                    yRadius: radius
                ).fill()
                NSBezierPath(
                    roundedRect: NSRect(x: x0 + barW + gap, y: y0, width: barW, height: barH),
                    xRadius: radius,
                    yRadius: radius
                ).fill()
            case "play.fill":
                // 三角略右移光学中心（尖端朝右时视觉偏左）。
                let w = canvas * 0.30
                let h = canvas * 0.36
                let ox = rect.midX - w / 2 + canvas * 0.03
                let oy = rect.midY - h / 2
                let path = NSBezierPath()
                path.move(to: NSPoint(x: ox, y: oy))
                path.line(to: NSPoint(x: ox, y: oy + h))
                path.line(to: NSPoint(x: ox + w, y: oy + h / 2))
                path.close()
                path.fill()
            case "backward.fill", "forward.fill", "list.bullet", "airplayaudio",
                 "hifispeaker.fill", "laptopcomputer", "headphones":
                let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .semibold)
                    .applying(NSImage.SymbolConfiguration(paletteColors: [foreground]))
                if let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
                    .withSymbolConfiguration(config) {
                    let side = min(canvas * 0.52, pointSize * 1.35)
                    let iconRect = NSRect(
                        x: rect.midX - side / 2,
                        y: rect.midY - side / 2,
                        width: side,
                        height: side
                    )
                    symbol.draw(
                        in: iconRect,
                        from: .zero,
                        operation: .sourceOver,
                        fraction: 1,
                        respectFlipped: true,
                        hints: [.interpolation: NSNumber(value: NSImageInterpolation.high.rawValue)]
                    )
                }
            default:
                break
            }
            return true
        }
    }
}

// MARK: - Audio equalizer

/// 右侧音乐律动条：播放时持续跳动，暂停时静止；设置样张可关 `animated`。
private struct MediaAudioEqualizerView: View {
    let isPlaying: Bool
    let tint: Color
    var animated: Bool = true

    private let barCount = 5
    /// 各柱相位周期（秒），错开形成律动感。
    private let periods: [Double] = [0.70, 0.45, 0.90, 0.55, 0.80]
    private let minHeights: [CGFloat] = [7, 12, 5, 16, 9]
    private let maxHeights: [CGFloat] = [13, 20, 11, 22, 16]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !isPlaying || !animated)) { context in
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(0..<barCount, id: \.self) { index in
                    Capsule()
                        .fill(tint)
                        .frame(width: 3, height: height(for: index, at: context.date))
                }
            }
            .frame(width: 27, height: 22, alignment: .bottom)
        }
    }

    private func height(for index: Int, at date: Date) -> CGFloat {
        if !animated {
            return (minHeights[index] + maxHeights[index]) * 0.5
        }
        guard isPlaying else { return minHeights[index] }
        let t = date.timeIntervalSinceReferenceDate
        let phase = sin(t * (.pi * 2 / periods[index]) + Double(index) * 1.1)
        let normalized = (phase + 1) * 0.5
        return minHeights[index] + (maxHeights[index] - minHeights[index]) * normalized
    }
}
