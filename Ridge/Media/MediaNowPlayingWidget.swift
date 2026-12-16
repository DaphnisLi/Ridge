import AppKit
import Combine
import Foundation
import MediaRemoteAdapter
import SwiftUI

/// 正在播放：播放中以小岛常驻；大面板仅在点按小岛后准入，收起即撤出分页。
@MainActor
final class MediaNowPlayingWidget: IslandWidget {
    static let manifest = WidgetManifest(
        id: "builtin.media",
        displayName: L10n.Media.widgetName,
        summary: L10n.Media.widgetSummary,
        source: .builtin,
        kind: .content,
        defaultGridSize: .twoByOne
    )

    /// 服务层已有清空宽限；此处再留余量，避免空帧穿透后立刻拆页。
    private static let withdrawDebounceNanoseconds: UInt64 = 2_800_000_000

    private let context: WidgetContext
    private let service = NowPlayingService.shared

    var priority: Int = 0
    private(set) var wantsDisplay = false
    private(set) var requestedAt = Date.distantPast
    /// 卡内自带曲目信息，岛顶栏不再重复。
    var title: String { "" }

    private var observers: Set<AnyCancellable> = []
    private let model = MediaNowPlayingModel()
    private var withdrawDebounceTask: Task<Void, Never>?

    init(context: WidgetContext) {
        self.context = context
        service.start()
        service.$snapshot
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.reevaluate(reason: "trackChanged")
            }
            .store(in: &observers)
        reevaluate(reason: "init")
    }

    func makeView() -> AnyView {
        AnyView(
            MediaNowPlayingLiveView(
                model: model,
                onTogglePlay: { [weak self] in self?.service.togglePlayPause() },
                onPrevious: { [weak self] in self?.service.previousTrack() },
                onNext: { [weak self] in self?.service.nextTrack() },
                onSeekFraction: { [weak self] fraction in self?.seek(fraction: fraction) },
                onOpenSource: { [weak self] in self?.service.openSourceApp() }
            )
        )
    }

    func onAppear() {
        context.log("媒体 onAppear")
        service.start()
        reevaluate(reason: "appear")
    }

    func onDisappear() {
        context.log("媒体 onDisappear")
    }

    func refresh() {
        reevaluate(reason: "refresh")
    }

    private func seek(fraction: Double) {
        guard let snap = service.snapshot, snap.duration > 0 else { return }
        service.seek(to: snap.duration * min(max(fraction, 0), 1))
    }

    private func reevaluate(reason: String) {
        let snap = service.snapshot
        let hasTrack = snap?.hasTrack == true
        updateDemand(hasTrack: hasTrack, reason: reason)

        if let snap, hasTrack {
            model.apply(snap)
        } else if !wantsDisplay {
            // 仍在争夺时保留上一帧曲目，勿闪成「暂无正在播放的内容」。
            model.applyEmpty()
        }

        if reason != "trackChanged" {
            context.log("媒体展示状态", fields: [
                "reason": reason,
                "hasTrack": hasTrack,
                "panelOpen": LiveIslandGate.shared.isOpened(Self.manifest.id),
                "playing": snap?.isPlaying ?? false,
                "bundle": snap?.bundleIdentifier ?? "nil"
            ])
        }
    }

    private func updateDemand(hasTrack: Bool, reason: String) {
        if hasTrack {
            withdrawDebounceTask?.cancel()
            withdrawDebounceTask = nil
            // 有曲目只驱动小岛；大面板须点按 `LiveIslandGate.open`，禁止自动 admit / expand。
            let panelOpen = LiveIslandGate.shared.isOpened(Self.manifest.id)
            wantsDisplay = panelOpen
            if panelOpen, requestedAt == .distantPast {
                requestedAt = Date()
            }
            if reason == "init" || reason == "appear" || reason == "refresh" {
                AppLog.info("Media", "有曲目：仅小岛常驻，大面板待点按", [
                    "reason": reason,
                    "panelOpen": panelOpen,
                    "playing": service.snapshot?.isPlaying ?? false
                ])
            }
            return
        }

        scheduleDebouncedWithdraw(reason: reason)
    }

    private func scheduleDebouncedWithdraw(reason: String) {
        withdrawDebounceTask?.cancel()
        withdrawDebounceTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(nanoseconds: Self.withdrawDebounceNanoseconds)
            } catch {
                return
            }
            guard let self, !Task.isCancelled else { return }
            guard self.service.snapshot?.hasTrack != true else {
                AppLog.debug("Media", "撤回已取消：曲目已恢复", ["reason": reason])
                return
            }
            self.wantsDisplay = false
            self.requestedAt = .distantPast
            self.model.applyEmpty()
            LiveIslandGate.shared.close(Self.manifest.id, reason: "mediaWithdraw:\(reason)")
            if IslandController.shared?.isHoveringIsland != true {
                IslandController.shared?.collapse(reason: "mediaWithdraw")
            }
            AppLog.warn("Media", "已撤回媒体展示（防抖后仍无曲目）", ["reason": reason])
        }
    }
}

// MARK: - 播放小岛（收起态）

enum MediaCompactPresence {
    /// 正在播放且媒体组件开启（可与专注并排：左音乐右专注）。
    @MainActor
    static var isActive: Bool {
        WidgetSettings.shared.isEnabled(MediaNowPlayingWidget.manifest.id)
            && NowPlayingService.shared.snapshot?.hasTrack == true
            && NowPlayingService.shared.snapshot?.isPlaying == true
    }

    /// 画面上正露媒体翼（满岛或半岛一侧）。悬停/点按才开大面板。
    /// 非复制 D 满岛覆盖时 layout 无 `.media`；会议+音乐并排时右翼仍算可见。
    @MainActor
    static var isVisiblyShowingCompact: Bool {
        guard isActive else { return false }
        // 展开态正停在专注选时等其它页时，不算播放小岛可见——否则点「正计时」会被 compactHover 抢成媒体。
        if let controller = IslandController.shared,
           controller.viewModel.isExpanded
        {
            let page = WidgetRuntime.shared.activeID
            let onMediaPage = page == LiveIslandGate.mediaID
                || page == MediaNowPlayingWidget.manifest.id
            if !onMediaPage {
                return false
            }
        }
        switch IslandNoticeCenter.shared.slots.resolvedLayout {
        case .fullMedia:
            return true
        case .dual(let left, let right):
            if case .media = left { return true }
            if case .media = right { return true }
            return false
        default:
            return false
        }
    }

    /// 收起态：正在播放即可悬停/点按展开（不卡在 slots 布局竞态）。
    /// 展开态停在其它页时仍要求画面上正露媒体翼，避免抢专注选时。
    /// 半岛场景（dual）：会议/下载 tip 与媒体并排，current 可能非 nil；
    /// 需跳过 current 守卫，但必须校验指针**命中媒体翼所在侧**——hover 会议右翼时禁止媒体抢展开。
    @MainActor
    static var canOpenExpandedFromPointer: Bool {
        guard isActive else { return false }
        if MediaFocusPickingGate.shouldBlockMediaExpand(
            focusPhase: FocusTimerSession.shared.phase,
            activePageID: WidgetRuntime.shared.activeID
        ) {
            return false
        }
        switch IslandNoticeCenter.shared.slots.resolvedLayout {
        case .dual(let left, let right):
            // 半岛：先校验画面上有媒体翼；再校验指针命中媒体翼所在侧。
            guard isVisiblyShowingCompact else { return false }
            // 取当前 hover 的 wingSide
            let hoverSide = IslandController.shared?.currentHoverWingSide
            // media 在哪一侧？
            let mediaSide: IslandFlushWingStyle.Side? = {
                if case .media = left { return .leading }
                if case .media = right { return .trailing }
                return nil
            }()
            guard let mediaSide, hoverSide == mediaSide else { return false }
        default:
            // 非半岛：瞬时通知（D 档）或独占（A 档）时禁止媒体抢位。
            guard IslandNoticeCenter.shared.current == nil else { return false }
        }
        if IslandController.shared?.viewModel.isExpanded == true {
            return isVisiblyShowingCompact
        }
        return true
    }

    /// 准入大面板并展开（悬停小岛 / 点按 / 按住刘海）。
    /// - Returns: 已处理（开了媒体或已在媒体页）；调用方勿再裸 `expand` 以免落到空态。
    @discardableResult
    @MainActor
    static func openExpandedPanel(reason: String) -> Bool {
        // 专注选时展开中：禁止播放悬停/按住抢页（与 isVisiblyShowingCompact 双保险）。
        if MediaFocusPickingGate.shouldBlockMediaExpand(
            focusPhase: FocusTimerSession.shared.phase,
            activePageID: WidgetRuntime.shared.activeID
        ) {
            AppLog.warn("Media", "展开大面板跳过：专注选时中", [
                "reason": reason
            ])
            return false
        }
        guard canOpenExpandedFromPointer else {
            AppLog.debug("Media", "展开大面板跳过：当前不可从指针打开", [
                "reason": reason,
                "active": isActive,
                "visibleCompact": isVisiblyShowingCompact,
                "expanded": IslandController.shared?.viewModel.isExpanded ?? false,
                "notice": IslandNoticeCenter.shared.current?.id ?? ""
            ])
            return false
        }
        guard !LiveIslandGate.shared.isOpened(LiveIslandGate.mediaID) else {
            IslandController.shared?.expand(reason: "mediaAlreadyOpen:\(reason)")
            return true
        }
        AppLog.warn("Media", "播放小岛触发，展开控制面板", [
            "reason": reason,
            "title": String((NowPlayingService.shared.snapshot?.title ?? "").prefix(24)),
            "onboardingDemo": NowPlayingService.shared.isOnboardingDemoActive
        ])
        LiveIslandGate.shared.open(LiveIslandGate.mediaID, reason: reason)
        if NowPlayingService.shared.isOnboardingDemoActive {
            OnboardingIslandMediaDemo.shared.noteUserExpandedIsland(reason: reason)
        }
        return true
    }
}

// MARK: - View model

@MainActor
final class MediaNowPlayingModel: ObservableObject {
    @Published var title: String = L10n.Media.widgetName
    @Published var artist: String = L10n.Media.idleArtist
    @Published var artwork: NSImage?
    @Published var appIcon: NSImage?
    @Published var sourceBundleID: String?
    @Published var isPlaying = false
    @Published var progress: Double = 0
    @Published var elapsedText = "0:00"
    @Published var durationText = "0:00"

    func applyEmpty() {
        title = L10n.Media.widgetName
        artist = L10n.Media.idleArtist
        artwork = nil
        appIcon = nil
        sourceBundleID = nil
        isPlaying = false
        progress = 0
        elapsedText = "0:00"
        durationText = "0:00"
    }

    func apply(_ snap: NowPlayingSnapshot) {
        title = snap.title
        artist = snap.artist.isEmpty ? (snap.applicationName ?? L10n.Media.unknownArtist) : snap.artist
        artwork = snap.artwork
        appIcon = snap.appIcon
        sourceBundleID = snap.bundleIdentifier
        isPlaying = snap.isPlaying
        progress = snap.progress
        elapsedText = Self.formatTime(snap.elapsed)
        // 右侧显示剩余时长（与经典展开 mockup 一致：-m:ss）
        let remaining = max(0, snap.duration - snap.elapsed)
        durationText = remaining > 0 ? "-\(Self.formatTime(remaining))" : "0:00"
    }

    private static func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds.rounded(.down))
        let m = total / 60
        let s = total % 60
        return String(format: "%d:%02d", m, s)
    }
}

private struct MediaNowPlayingLiveView: View {
    @ObservedObject var model: MediaNowPlayingModel
    let onTogglePlay: () -> Void
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onSeekFraction: (Double) -> Void
    let onOpenSource: () -> Void

    var body: some View {
        MediaIslandCardView(
            title: model.title,
            artist: model.artist,
            artwork: model.artwork,
            appIcon: model.appIcon,
            isPlaying: model.isPlaying,
            progress: model.progress,
            elapsedText: model.elapsedText,
            durationText: model.durationText,
            sourceBundleID: model.sourceBundleID,
            onTogglePlay: onTogglePlay,
            onPrevious: onPrevious,
            onNext: onNext,
            onSeek: onSeekFraction,
            onOpenSource: onOpenSource
        )
    }
}
