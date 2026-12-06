import AppKit
import SwiftUI

/// 媒体展开面板下限：展开瞬间先写入，避免可点区仍停在小岛高度导致底栏按钮点空。
enum MediaExpandedContentSize {
    /// 展开内容宽（不含壳层 inset）；相对过宽版向中间收。
    static let contentWidth: CGFloat = 300
    /// 媒体展开专用底距（PRODUCT §5.2.1：2；小于通用 `IslandChrome.contentBottom`）；禁改 Locked 壳层底距来「收底」。
    static let bottomInset: CGFloat = 2
    /// 无实测刘海时的顶距回退（≈常见 notchHeight）。
    static let fallbackNotchHeight: CGFloat = 32

    /// 有刘海：封面底与歌手底齐平后封面高出文案上探；歌名顶 = 刘海下沿 + `notchTitleTopGap`。
    /// 禁 `notchHeight+6`，也禁把歌名贴死刘海。
    static func topInset(notchHeight: CGFloat) -> CGFloat {
        let h = notchHeight > 10 ? notchHeight : fallbackNotchHeight
        let overhang = max(
            0,
            MediaExpandedMetrics.artworkSide - MediaExpandedMetrics.titleArtistBlockHeight
        )
        return max(0, h - overhang + MediaExpandedMetrics.notchTitleTopGap)
    }

    /// 由令牌算出的实高：封面 + stack + 进度命中 + 进度↔钮 + 运输行。
    /// 面板内容下限必须用它——禁另写偏高常量，否则顶对齐后底下空黑，像「底边距被改大」。
    static var idealContentHeight: CGFloat {
        MediaExpandedMetrics.artworkSide
            + MediaExpandedMetrics.stackSpacing
            + MediaExpandedMetrics.progressHitHeight
            + MediaExpandedMetrics.progressToTransportSpacing
            + max(
                MediaExpandedMetrics.transportDiameter,
                MediaExpandedMetrics.cornerControlDiameter
            )
    }

    /// 有刘海展开内容高下限：始终等于 `idealContentHeight`。
    static var minContentHeight: CGFloat { idealContentHeight }
    /// 胶囊内容下限与刘海同高（壳层对称 inset 另算）。
    static var capsuleMinContentHeight: CGFloat { idealContentHeight }

    /// 媒体展开走专用顶/底距。`LiveIslandGate.mediaID` 现与 `builtin.media` 同值，两路都认。
    static func usesMediaChromeInsets(activeID: String?) -> Bool {
        activeID == MediaNowPlayingWidget.manifest.id || activeID == LiveIslandGate.mediaID
    }

    /// 兼容旧名。
    static func usesTightTopInset(activeID: String?) -> Bool {
        usesMediaChromeInsets(activeID: activeID)
    }

    /// 点开列表/设备时相对无 sheet 面板多出来的高度（按可见行数；默认按上限 3 行）。
    static func sheetPanelExtraHeight(visibleRows: Int = MediaExpandedMetrics.sheetMaxVisibleRows) -> CGFloat {
        MediaExpandedMetrics.stackSpacing
            + MediaExpandedMetrics.sheetContentHeight(visibleRows: visibleRows)
    }

    /// 兼容旧调用：按三行上限。
    static var sheetPanelExtraHeight: CGFloat {
        sheetPanelExtraHeight(visibleRows: MediaExpandedMetrics.sheetMaxVisibleRows)
    }

    /// 面板下限须与真机壳层 inset 一致：胶囊用对称 `expandedContentInset`，刘海用 topInset(notch)+bottomInset。
    static func panelSize(
        isCapsule: Bool = false,
        notchHeight: CGFloat = MediaExpandedContentSize.fallbackNotchHeight
    ) -> CGSize {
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
            height: topInset(notchHeight: notchHeight) + contentH + bottomInset
        )
    }

    /// 内嵌列表/设备展开时的面板目标高：按可见行数抬高，避免设备少时底下留空。
    static func panelSizeWithSheet(
        isCapsule: Bool = false,
        visibleRows: Int = MediaExpandedMetrics.sheetMaxVisibleRows,
        notchHeight: CGFloat = MediaExpandedContentSize.fallbackNotchHeight
    ) -> CGSize {
        let base = panelSize(isCapsule: isCapsule, notchHeight: notchHeight)
        return CGSize(
            width: base.width,
            height: base.height + sheetPanelExtraHeight(visibleRows: visibleRows)
        )
    }

    /// Preference 上报尺寸不得低于媒体下限（防无 chrome 内容高压矮面板）。
    static func resolvedPreferenceSize(
        _ measured: CGSize,
        isCapsule: Bool,
        notchHeight: CGFloat = MediaExpandedContentSize.fallbackNotchHeight
    ) -> CGSize {
        let floor = panelSize(isCapsule: isCapsule, notchHeight: notchHeight)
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
        notchHeight: CGFloat = MediaExpandedContentSize.fallbackNotchHeight,
        otherPageWidthSlop: CGFloat = 80,
        otherPageHeightSlop: CGFloat = 40
    ) -> CGSize {
        let floor = panelSize(isCapsule: isCapsule, notchHeight: notchHeight)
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
    /// 与真机媒体底距一致（小于通用 contentBottom）。
    static var expandedBottom: CGFloat { MediaExpandedContentSize.bottomInset }
    static var expandedHorizontal: CGFloat { IslandChrome.contentHorizontal }
}

/// 媒体岛卡：设置预览与岛上真机共用。
/// 刘海：封面与律动分列刘海左右，歌名/歌手在封面右侧；胶囊：同行左封面右文案。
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
    /// 点封面打开当前播放源宿主 App；设置预览不传。
    var onOpenSource: (() -> Void)?
    /// 设置预览关动画，避免库卡/详情 TimelineView 30fps 拖垮设置窗。
    var animatedEqualizer: Bool = true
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

    /// 律动调色板：封面占比最高至多 3 色。
    private var equalizerPalette: [NSColor] {
        MediaArtworkAccent.stickyPalette(from: artwork)
    }

    /// 切歌换色令牌：配合 `.animation(nil, value:)`，禁止从旧封面色插值过渡。
    private var artworkAccentToken: Int {
        MediaArtworkAccent.paletteToken(for: equalizerPalette)
    }

    var body: some View {
        // 禁止用 GlassEffectContainer 包运输键：spacing>0 会把底栏钮粘成一块。
        Group {
            if usesCapsulePresentation {
                capsuleBody
            } else {
                notchBody
            }
        }
        .frame(width: MediaExpandedContentSize.contentWidth)
        // 整卡在屏即整岛黑磨砂（仅音乐展开态；与列表是否打开无关）。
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

    /// 刘海：封面底与歌手底齐平（封面上探）；歌名/歌手紧贴；歌名顶距刘海一小缝；律动右翼居中。
    private var notchBody: some View {
        VStack(alignment: .leading, spacing: MediaExpandedMetrics.stackSpacing) {
            HStack(alignment: .bottom, spacing: MediaExpandedMetrics.notchSideGap) {
                artworkView(side: MediaExpandedMetrics.artworkSide)

                ZStack(alignment: .bottomLeading) {
                    // 与封面同高：律动在右翼相对封面垂直居中。
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)
                        MediaRhythmEqualizerBars(
                            isPlaying: shownPlaying,
                            colors: equalizerPalette,
                            animated: animatedEqualizer,
                            style: .expanded
                        )
                        .id(artworkAccentToken)
                        .transaction { $0.animation = nil }
                    }
                    .frame(
                        maxWidth: .infinity,
                        minHeight: MediaExpandedMetrics.artworkSide,
                        maxHeight: MediaExpandedMetrics.artworkSide,
                        alignment: .center
                    )

                    // 歌名/歌手紧贴、底对齐封面；右侧让出律动。
                    titleArtistStack
                        .padding(
                            .trailing,
                            MediaRhythmEqualizerMetrics.expandedFrameWidth + 6
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity)
                .frame(height: MediaExpandedMetrics.artworkSide, alignment: .bottom)
            }

            progressAndTransport

            if expandedSheet != .none {
                expandedSheetPanel
                    // 只用透明度：slide 会把底栏一起顶晃。
                    .transition(.opacity)
            }
        }
    }

    /// 胶囊：左封面 · 右歌名/歌手紧贴且底齐封面 · 最右律动。
    private var capsuleBody: some View {
        VStack(alignment: .leading, spacing: MediaExpandedMetrics.stackSpacing) {
            HStack(alignment: .bottom, spacing: MediaExpandedMetrics.metaSpacing) {
                artworkView(side: MediaExpandedMetrics.artworkSide)
                titleArtistStack
                    .frame(maxWidth: .infinity, alignment: .leading)

                MediaRhythmEqualizerBars(
                    isPlaying: shownPlaying,
                    colors: equalizerPalette,
                    animated: animatedEqualizer,
                    style: .expanded
                )
                .id(artworkAccentToken)
                .transaction { $0.animation = nil }
                .frame(height: MediaExpandedMetrics.artworkSide, alignment: .center)
            }

            progressAndTransport

            if expandedSheet != .none {
                expandedSheetPanel
                    .transition(.opacity)
            }
        }
    }

    /// 歌名与歌手紧贴（spacing 0）；展不开横向滚动（PRODUCT §2.3）；禁 Spacer 拉开。
    /// 两行高须合计 `titleArtistBlockHeight`（16+14），勿抬开封面齐底。
    private var titleArtistStack: some View {
        VStack(alignment: .leading, spacing: MediaExpandedMetrics.titleArtistSpacing) {
            GeometryReader { geo in
                IslandCompactTitleMarquee(
                    text: title,
                    visibleWidth: geo.size.width,
                    fontSize: MediaExpandedMetrics.titleFontSize,
                    fontWeight: .semibold,
                    foreground: .white,
                    logTag: "Media"
                )
            }
            .frame(height: 16)
            GeometryReader { geo in
                IslandCompactTitleMarquee(
                    text: artist.isEmpty ? " " : artist,
                    visibleWidth: geo.size.width,
                    fontSize: MediaExpandedMetrics.artistFontSize,
                    fontWeight: .medium,
                    foreground: Color.white.opacity(0.55),
                    logTag: "Media"
                )
            }
            .frame(height: 14)
        }
    }

    private var progressAndTransport: some View {
        VStack(alignment: .leading, spacing: MediaExpandedMetrics.progressToTransportSpacing) {
            progressBar()
            transportCluster()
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
                    foreground: .white,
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
                    foreground: .white,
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

    /// 角钮：列表仍用圆角方半透底；设备路由钮无底色，仅图标。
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
                foreground: .white,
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
        .contentShape(Circle())
    }

    @ViewBuilder
    private func artworkView(side: CGFloat) -> some View {
        let corner = max(6, side * MediaExpandedMetrics.artworkCornerRatio)
        let badge = max(11, side * 0.36)
        let content = ZStack(alignment: .bottomTrailing) {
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
        .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous))

        // 整块封面可点（含角标空白）；设置预览不传 onOpenSource。
        if let onOpenSource {
            Button(action: onOpenSource) {
                content
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.Media.openSourceA11y)
        } else {
            content
        }
    }

    /// 灰胶囊进度：时间与轨同一行；无封面色、无拇指（对照系统媒体岛）。
    private func progressBar() -> some View {
        let trackH = MediaExpandedMetrics.progressTrackHeight
        return HStack(spacing: MediaExpandedMetrics.progressTimeSpacing) {
            Text(elapsedText)
                .font(.system(size: 10, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white.opacity(0.45))
                .fixedSize()

            GeometryReader { geo in
                let width = max(geo.size.width, 1)
                let fillW = width * shownProgress
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(MediaExpandedMetrics.progressTrackFillOpacity))
                        .frame(height: trackH)
                    Capsule()
                        .fill(Color.white.opacity(MediaExpandedMetrics.progressValueFillOpacity))
                        .frame(
                            width: max(fillW, shownProgress > 0 ? trackH : 0),
                            height: trackH
                        )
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
            .frame(height: MediaExpandedMetrics.progressHitHeight)

            Text(durationText)
                .font(.system(size: 10, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white.opacity(0.45))
                .fixedSize()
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

/// 暂停 / 切歌：`NSButton` + 按下缩放回弹；播放/暂停换图交叉淡入。
/// 避免 `NSHostingView` 吞掉 SwiftUI 首击。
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
            accessibilityLabel: accessibilityLabel,
            animated: false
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
            accessibilityLabel: accessibilityLabel,
            animated: true
        )
    }

    final class Coordinator: NSObject {
        var action: () -> Void
        weak var button: MediaTransportNSButton?
        init(action: @escaping () -> Void) { self.action = action }

        @objc func tap(_ sender: Any?) {
            AppLog.info("Media", "AppKit 播放控件已点击", [
                "symbol": button?.currentSymbolName ?? ""
            ])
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
    private var isMorphing = false

    /// 供日志读取当前符号。
    var currentSymbolName: String { currentSymbol }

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

    /// 点击回弹：缩进 → 过冲 → 回正（切歌 / 播放共用）。
    func playTapFeedback() {
        setPressed(true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            self?.setPressed(false)
        }
    }

    private func prepareLayerAnchor() {
        wantsLayer = true
        guard let layer else { return }
        let mid = CGPoint(x: bounds.midX, y: bounds.midY)
        layer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        layer.position = mid
    }

    private func setPressed(_ pressed: Bool) {
        guard isPressing != pressed else { return }
        isPressing = pressed
        prepareLayerAnchor()
        let pressIn = MediaExpandedMetrics.transportPressInDuration
        let pressOut = MediaExpandedMetrics.transportPressOutDuration
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = pressed ? pressIn : pressOut
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            animator().alphaValue = pressed
                ? MediaExpandedMetrics.transportPressAlpha
                : 1.0
        }
        if pressed {
            CATransaction.begin()
            CATransaction.setAnimationDuration(pressIn)
            CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
            let s = MediaExpandedMetrics.transportPressScale
            layer?.transform = CATransform3DMakeScale(s, s, 1)
            CATransaction.commit()
        } else if !isMorphing {
            // 抬起：先过冲再回 1.0，点击后有一截弹感。
            let overshoot = MediaExpandedMetrics.transportPressOvershootScale
            let overshootDur = MediaExpandedMetrics.transportPressOvershootDuration
            CATransaction.begin()
            CATransaction.setAnimationDuration(pressOut * 0.55)
            CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeOut))
            CATransaction.setCompletionBlock { [weak self] in
                guard let self, !self.isPressing, !self.isMorphing else { return }
                CATransaction.begin()
                CATransaction.setAnimationDuration(overshootDur)
                CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))
                self.layer?.transform = CATransform3DIdentity
                CATransaction.commit()
            }
            layer?.transform = CATransform3DMakeScale(overshoot, overshoot, 1)
            CATransaction.commit()
        }
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    func apply(
        symbolName: String,
        pointSize: CGFloat,
        foreground: NSColor,
        background: NSColor,
        accessibilityLabel: String,
        animated: Bool
    ) {
        baseBackground = background
        let fgToken = MediaArtworkAccent.token(for: foreground)
        let symbolChanged = currentSymbol != symbolName
        let fgChanged = currentForegroundToken != fgToken
        if symbolChanged || fgChanged {
            let newImage = Self.makeCenteredIcon(
                symbolName: symbolName,
                canvas: diameter,
                pointSize: pointSize,
                foreground: foreground
            )
            let shouldMorph = animated
                && symbolChanged
                && Self.isPlayPauseTransition(from: currentSymbol, to: symbolName)
            if shouldMorph {
                morphIcon(to: newImage, symbolName: symbolName, foregroundToken: fgToken)
            } else {
                currentSymbol = symbolName
                currentForegroundToken = fgToken
                image = newImage
            }
        }
        contentTintColor = nil
        layer?.masksToBounds = true
        layer?.cornerRadius = 0
        layer?.backgroundColor = NSColor.clear.cgColor
        // 按下 / 换图动画中勿重置 transform / alpha，避免 updateNSView 掐掉回弹。
        if !isPressing, !isMorphing {
            layer?.transform = CATransform3DIdentity
            alphaValue = 1
        }
        layer?.shadowOpacity = 0
        toolTip = accessibilityLabel
        setAccessibilityLabel(accessibilityLabel)
    }

    private static func isPlayPauseTransition(from: String, to: String) -> Bool {
        let pair: Set<String> = ["play.fill", "pause.fill"]
        return pair.contains(from) && pair.contains(to) && from != to
    }

    /// 播放 ↔ 暂停：交叉淡入 + 轻微缩放弹回。
    private func morphIcon(to newImage: NSImage, symbolName: String, foregroundToken: Int) {
        prepareLayerAnchor()
        isMorphing = true
        let duration = MediaExpandedMetrics.transportIconMorphDuration
        let morphScale = MediaExpandedMetrics.transportIconMorphScale

        let fade = CATransition()
        fade.type = .fade
        fade.duration = duration
        fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer?.add(fade, forKey: "mediaTransportIconMorph")

        currentSymbol = symbolName
        currentForegroundToken = foregroundToken
        image = newImage

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.transform = CATransform3DMakeScale(morphScale, morphScale, 1)
        CATransaction.commit()

        CATransaction.begin()
        CATransaction.setAnimationDuration(duration)
        CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))
        CATransaction.setCompletionBlock { [weak self] in
            guard let self else { return }
            self.isMorphing = false
            if !self.isPressing {
                self.layer?.transform = CATransform3DIdentity
                self.alphaValue = 1
            }
            AppLog.debug("Media", "播放/暂停图标切换动画结束", ["symbol": symbolName])
        }
        layer?.transform = CATransform3DIdentity
        CATransaction.commit()
        AppLog.info("Media", "播放/暂停图标切换动画", [
            "symbol": symbolName,
            "duration": duration
        ])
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
                let barW = canvas * MediaExpandedMetrics.transportPauseBarWidthRatio
                let barH = canvas * MediaExpandedMetrics.transportPauseBarHeightRatio
                let gap = canvas * MediaExpandedMetrics.transportPauseGapRatio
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
                let w = canvas * MediaExpandedMetrics.transportPlayWidthRatio
                let h = canvas * MediaExpandedMetrics.transportPlayHeightRatio
                let ox = rect.midX - w / 2 + canvas * MediaExpandedMetrics.transportPlayOpticalOffsetRatio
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

