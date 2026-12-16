import AppKit
import Combine
import Foundation
import SwiftUI

/// 灵动岛通用瞬时通知：不进小组件库，不可左右滑动。
/// 默认约 3 秒后自动撤回；指针在岛上时不收，离开后再收。
/// 注意：`refresh` 不得再调 `requestDisplay`，否则会与 `applyPage` 形成重入栈溢出。
@MainActor
final class IslandNoticeWidget: IslandWidget {
    /// 默认停留时长走设置页「灵动岛提示时间」，故用 nonisolated 计算属性（默认参数在非隔离上下文求值）。
    nonisolated private static var defaultDisplayNanoseconds: UInt64 {
        IslandNoticeAutoDismissPolicy.standardNanoseconds
    }
    private static let hoverPollNanoseconds = IslandNoticeAutoDismissPolicy.pollNanoseconds

    static let manifest = WidgetManifest(
        id: SystemWidgetID.islandNotice,
        displayName: L10n.IslandNotice.widgetName,
        summary: L10n.IslandNotice.widgetSummary,
        source: .builtin,
        kind: .systemTransient,
        supportsPinning: false,
        defaultGridSize: .twoByOne
    )

    private let context: WidgetContext
    private let noticeCenter = IslandNoticeCenter.shared

    var priority: Int = 0
    private(set) var wantsDisplay = false
    private(set) var requestedAt = Date.distantPast
    var title: String { "" }

    private var observers: Set<AnyCancellable> = []
    private var dismissTasks: [String: Task<Void, Never>] = [:]
    private var presenting: IslandNoticePayload?
    /// 设置会话挡住 tip 展开时轮询，关闭后再 expand。
    private var settingsUnblockTask: Task<Void, Never>?

    init(context: WidgetContext) {
        self.context = context
        noticeCenter.$slots
            .receive(on: RunLoop.main)
            .sink { [weak self] slots in
                self?.handleSlots(slots)
            }
            .store(in: &observers)
        handleSlots(noticeCenter.slots)
        context.log("瞬时通知小组件已创建")
    }

    func makeView() -> AnyView {
        // 直接观察中枢：替换提示时不必再 requestDisplay 才能换皮。
        AnyView(IslandNoticeCardView())
    }

    func onAppear() {
        context.log("瞬时通知 onAppear", fields: [
            "hasNotice": presenting != nil,
            "source": presenting?.sourceTag ?? "",
            "dual": noticeCenter.slots.isDual
        ])
    }

    func onDisappear() {
        context.log("瞬时通知 onDisappear")
    }

    /// 仅同步文案；展示争夺只由 `IslandNoticeCenter` 驱动。
    func refresh() {
        presenting = noticeCenter.current
        if noticeCenter.slots.isEmpty, wantsDisplay {
            hide()
        }
    }

    private func handleSlots(_ slots: IslandNoticeSlots) {
        // 清掉已离槽的自动收起任务。
        for id in dismissTasks.keys where !slots.contains(id: id) {
            dismissTasks[id]?.cancel()
            dismissTasks[id] = nil
        }

        // 仅专注满岛：走收起待命翼，不上通知页。
        guard slots.hasNoticePayload else {
            presenting = nil
            if wantsDisplay {
                hide()
            }
            return
        }

        let lead = slots.current!
        presenting = lead
        showThenExpand(payload: lead)

        for payload in [slots.primary, slots.secondary].compactMap({ $0 }) {
            if let nanos = payload.autoDismissNanoseconds {
                if dismissTasks[payload.id] == nil {
                    scheduleAutoDismiss(
                        for: payload.id,
                        nanoseconds: nanos,
                        holdWhileHovering: payload.holdsWhileHovering,
                        expandsDuringSettingsSession: payload.expandsDuringSettingsSession
                    )
                }
            } else {
                AppLog.debug("IslandNotice", "通知保持展示，直至用户操作", [
                    "id": payload.id,
                    "source": payload.sourceTag,
                    "lane": payload.displayLane.rawValue
                ])
            }
        }
    }

    /// 到达时长后撤回；可选：悬停时延后（剪贴板短提示不延后）。
    /// 仅「设置页挡住且未展开」的 tip 延后计时；瞬时 tip 设置中仍展开，按 3s 正常收。
    private func scheduleAutoDismiss(
        for noticeID: String,
        nanoseconds: UInt64,
        holdWhileHovering: Bool,
        expandsDuringSettingsSession: Bool
    ) {
        dismissTasks[noticeID]?.cancel()
        dismissTasks[noticeID] = Task { @MainActor [weak self] in
            guard let self else { return }
            // 会议等被设置挡住、尚未上岛：不计时。瞬时 tip 已上岛则立刻开计时。
            while !Task.isCancelled,
                  IslandNoticeAutoDismissPolicy.shouldWaitForSettingsUnblock(
                    expandsDuringSettingsSession: expandsDuringSettingsSession,
                    settingsBlocksExpand: IslandController.shared?.blocksProgrammaticNoticeExpand == true
                  )
            {
                AppLog.debug("IslandNotice", "设置页挡住展开，延后自动收起计时", ["id": noticeID])
                try? await Task.sleep(nanoseconds: Self.hoverPollNanoseconds)
            }
            guard !Task.isCancelled else { return }
            guard self.noticeCenter.slots.contains(id: noticeID) else { return }

            try? await Task.sleep(nanoseconds: nanoseconds)
            guard !Task.isCancelled else { return }
            guard self.noticeCenter.slots.contains(id: noticeID) else { return }

            while !Task.isCancelled,
                  IslandNoticeAutoDismissPolicy.shouldWaitForHoverEnd(
                    holdWhileHovering: holdWhileHovering,
                    isHovering: IslandController.shared?.isHoveringIsland == true
                  )
            {
                AppLog.debug("IslandNotice", "指针在岛上，延后自动收起", ["id": noticeID])
                try? await Task.sleep(nanoseconds: Self.hoverPollNanoseconds)
            }
            guard !Task.isCancelled else { return }
            guard self.noticeCenter.slots.contains(id: noticeID) else { return }

            self.finishDismiss(
                noticeID: noticeID,
                reason: "auto",
                displayedNanoseconds: nanoseconds
            )
        }
    }

    private func finishDismiss(
        noticeID: String,
        reason: String,
        displayedNanoseconds: UInt64 = IslandNoticeWidget.defaultDisplayNanoseconds
    ) {
        guard noticeCenter.slots.contains(id: noticeID) else {
            AppLog.warn("IslandNotice", "收起跳过：槽内已无此通知", [
                "old": noticeID,
                "primary": noticeCenter.slots.primary?.id ?? "",
                "secondary": noticeCenter.slots.secondary?.id ?? ""
            ])
            return
        }
        // 一律按 tip id 撤槽。
        noticeCenter.dismiss(id: noticeID)
        dismissTasks[noticeID]?.cancel()
        dismissTasks[noticeID] = nil
        // 双槽时只撤一条，另一条仍在则保持上岛。
        if noticeCenter.slots.isEmpty {
            hide()
        } else {
            presenting = noticeCenter.current
        }
        AppLog.warn("IslandNotice", "瞬时通知已收起", [
            "id": noticeID,
            "reason": reason,
            "ms": Int(displayedNanoseconds / 1_000_000),
            "remainPrimary": noticeCenter.slots.primary?.id ?? "",
            "remainSecondary": noticeCenter.slots.secondary?.id ?? ""
        ])
    }

    /// 先 requestDisplay 切到通知页，再 expand，避免先展开货架/控制台。
    private func showThenExpand(payload: IslandNoticePayload) {
        let alreadyShowing = wantsDisplay
        if !wantsDisplay {
            wantsDisplay = true
            requestedAt = Date()
        }
        Task { @MainActor [weak self] in
            guard let self, self.wantsDisplay else { return }
            // 仅小组件设计 sticky 挡无自动收 tip；其它设置页走正式程序 expand。
            // 约 3s 瞬时 tip（RAM 等）：设计 sticky 中也立刻 expand，与悬停无关。
            if IslandController.shared?.blocksProgrammaticNoticeExpand == true,
               !payload.expandsDuringSettingsSession
            {
                AppLog.warn("IslandNotice", "设计 sticky 中，通知仅入槽不展开，待离开设计页后再展示", [
                    "id": payload.id,
                    "source": payload.sourceTag
                ])
                self.context.requestDisplay()
                self.ensureExpandAfterSettingsUnblock()
                return
            }
            if IslandController.shared?.blocksProgrammaticNoticeExpand == true {
                AppLog.warn("IslandNotice", "设置会话中仍展开瞬时 tip", [
                    "id": payload.id,
                    "source": payload.sourceTag
                ])
            }
            // 与会议一致：延后一拍避开 applyPage 同步重入；但 expand 必须在切页之后。
            // 替换（尤其上一短条→「已复制」）依赖 expand 内 allowPanelShrink，否则尺寸卡死看不见。
            self.context.requestDisplay()
            // 半岛（dual）：会议/D档 tip 与音乐/下载/计时常驻并排时，默认保持收起态，
            // 等鼠标移入才触发展开。只有单独 tip（fullNotice）才自动 expand。
            let slots = IslandNoticeCenter.shared.slots
            let resolved = slots.resolvedLayout
            if case .dual = resolved {
                AppLog.warn("IslandNotice", "半岛场景：跳过自动展开，保持收起态", [
                    "layout": String(describing: resolved),
                    "id": payload.id,
                    "source": payload.sourceTag
                ])
                return
            }
            AppLog.warn("IslandNotice", "非半岛，执行程序 expand", [
                "layout": String(describing: resolved),
                "id": payload.id,
                "source": payload.sourceTag
            ])
            IslandController.shared?.expand(
                reason: alreadyShowing ? "islandNoticeReplace" : "islandNotice"
            )
            AppLog.warn("IslandNotice", alreadyShowing ? "瞬时通知已替换" : "瞬时通知已上岛", [
                "id": payload.id,
                "source": payload.sourceTag,
                "replaced": alreadyShowing
            ])
        }
    }

    /// 设置会话结束后，把仍在槽内的瞬时通知真正展开到岛上。
    private func ensureExpandAfterSettingsUnblock() {
        guard settingsUnblockTask == nil else { return }
        settingsUnblockTask = Task { @MainActor [weak self] in
            defer { self?.settingsUnblockTask = nil }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: Self.hoverPollNanoseconds)
                guard let self else { return }
                if IslandController.shared?.blocksProgrammaticNoticeExpand == true {
                    continue
                }
                guard self.wantsDisplay, let lead = self.noticeCenter.current else { return }
                AppLog.warn("IslandNotice", "设置已关闭，补展开被挡住的瞬时通知", [
                    "id": lead.id,
                    "source": lead.sourceTag
                ])
                self.showThenExpand(payload: lead)
                return
            }
        }
    }

    private func hide() {
        wantsDisplay = false
        settingsUnblockTask?.cancel()
        settingsUnblockTask = nil
        for (_, task) in dismissTasks {
            task.cancel()
        }
        dismissTasks.removeAll()
        // 通知是程序主动 expand 的；指针不在岛上时悬停轮询不会 scheduleCollapse
        //（over 与 isPointerOverIsland 同为 false），必须显式收岛，否则会闪一下空态/其它页。
        let hovering = IslandController.shared?.isHoveringIsland == true
        // 非悬停：先收岛再撤页，避免 pageIDs / transient 回调时仍 expanded 露出空黑胶囊。
        if !hovering {
            IslandController.shared?.collapse(reason: "islandNoticeEnd")
            AppLog.warn("IslandNotice", "通知结束先收岛再撤页", ["hovering": false])
        }
        context.withdrawDisplay()
        // allowsHoverExpand 在「仍是瞬时通知页 / current 未清」时也会 true；
        // 若照单保展开，免打扰后悬停会留下空双翼岛。仅通知真正撤干净且仍有面板/实况才保。
        let noticeGone = IslandNoticeEndCollapsePolicy.isNoticeFullyGone(
            current: IslandNoticeCenter.shared.current,
            isTransientNoticePage: WidgetRuntime.shared.isTransientNoticePage
        )
        let keepExpanded = IslandNoticeEndCollapsePolicy.shouldKeepExpandedAfterNoticeEnd(
            hovering: hovering,
            noticeFullyGone: noticeGone,
            allowsHoverExpand: WidgetRuntime.shared.allowsHoverExpand
        )
        if !keepExpanded {
            if hovering {
                IslandController.shared?.collapse(reason: "islandNoticeEnd")
            }
            AppLog.warn("IslandNotice", "通知结束已收起灵动岛", [
                "hovering": hovering,
                "noticeGone": noticeGone,
                "allowHover": WidgetRuntime.shared.allowsHoverExpand,
                "transientPage": WidgetRuntime.shared.isTransientNoticePage
            ])
        } else {
            // tip 曾 force 成刘海高；悬停保展开时立刻抬回媒体/控制台等大面板，避免「移一半像收成小岛」。
            IslandController.shared?.restoreExpandedContentAfterNoticeEnd(reason: "islandNoticeEnd")
            AppLog.warn("IslandNotice", "通知结束但面板仍在且悬停，保持展开并恢复尺寸", [
                "allowHover": WidgetRuntime.shared.allowsHoverExpand,
                "page": WidgetRuntime.shared.activeID ?? "nil"
            ])
        }
    }
}

// MARK: - View

private struct IslandNoticeCardView: View {
    @ObservedObject private var noticeCenter = IslandNoticeCenter.shared
    @ObservedObject private var focusTimer = FocusTimerSession.shared
    @ObservedObject private var focusTimerSettings = FocusTimerSettings.shared
    @ObservedObject private var downloadSession = DownloadCompleteSession.shared
    /// 双翼半岛：指针所在侧（该侧加宽出操作按钮）。
    @Environment(\.islandHoverWingSide) private var hoverWingSide

    var body: some View {
        switch noticeCenter.slots.resolvedLayout {
        case .empty, .fullFocus, .fullMedia, .fullDownload:
            // 仅专注 / 仅音乐 / 仅下载：收起翼由 IslandBody 画，不上通知页内容。
            Color.clear.frame(width: 1, height: 1)
        case .fullNotice(let payload):
            noticeBody(payload, compact: false)
        case .dual(let left, let right):
            // 贴刘海：左翼 | 刘海空隙 | 右翼；高=刘海。已复制仍用 Ø32，勿再包黑框。
            let rightOrb = noticeCenter.slots.usesDualFlushWithRightOrb
            let wings = IslandHoverExpandedMetrics.dualWingWidths(
                base: noticeCenter.slots.dualFlushWingWidth,
                layout: noticeCenter.slots.resolvedLayout,
                hoverSide: hoverWingSide,
                context: IslandHoverExpandedMetrics.Context.current()
            )
            IslandDualNotchWingRow(
                rightIsOrb: rightOrb,
                wingWidth: wings.leading,
                trailingWingWidth: wings.trailing
            ) {
                sideView(left, flushSide: .leading)
            } right: {
                sideView(right, flushSide: .trailing)
            }
        }
    }

    @ViewBuilder
    private func sideView(
        _ side: IslandNoticeLayoutSide,
        flushSide: IslandFlushWingStyle.Side
    ) -> some View {
        switch side {
        case .notice(let payload):
            // 真岛双槽：一律 bare（壳层黑底），对齐音乐左翼标准。
            noticeBody(payload, flushSide: flushSide, bareWingContent: true)
        case .focus:
            FocusTimerStandbyView(
                snapshot: focusTimer.snapshot,
                flushSide: flushSide,
                bareWingContent: true
            )
        case .media:
            if let snap = NowPlayingService.shared.snapshot {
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
            }
        case .download:
            if let item = DownloadCompleteSession.shared.pending {
                DownloadCompactStandbyView(
                    item: item,
                    flushSide: flushSide,
                    bareWingContent: true
                )
            }
        }
    }

    @ViewBuilder
    private func noticeBody(
        _ payload: IslandNoticePayload,
        compact: Bool = false,
        flushSide: IslandFlushWingStyle.Side? = nil,
        bareWingContent: Bool = false
    ) -> some View {
        switch payload {
        case .ramPressure(let notice):
            RAMPressureNoticeCard(
                notice: notice,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .peripheralLowBattery(let notice):
            PeripheralBatteryNoticeCard(
                notice: notice,
                style: .low,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .peripheralFullCharge(let notice):
            PeripheralBatteryNoticeCard(
                notice: notice,
                style: .full,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .peripheralConnected(let notice):
            PeripheralBatteryNoticeCard(
                notice: notice,
                style: .connect,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .macBatteryCharging(let notice),
             .macBatteryLow(let notice),
             .macBatteryFull(let notice),
             .macBatteryUnplugged(let notice):
            MacBatteryNoticeCard(
                notice: notice,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .networkWifiConnected(let notice),
             .networkWiredConnected(let notice),
             .networkVPNConnected(let notice),
             .networkWifiDisconnected(let notice),
             .networkVPNDisconnected(let notice):
            NetworkLinkNoticeCard(
                notice: notice,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .systemFocusOn(let notice), .systemFocusOff(let notice):
            SystemFocusNoticeCard(
                notice: notice,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .clipboardCaptureHint(let id, let text, let symbol):
            if LockedInvariants.CopiedNotice.isCopiedTipID(id) {
                // 单独 / 双槽右侧一律现有 Ø32 圆岛；双槽时不要外包 Spacer 黑翼。
                ClipboardCopiedIslandView(detail: text, animationToken: id)
            } else {
                ClipboardCaptureHintNoticeCard(text: text, symbol: symbol)
            }
        case .colorPickTip:
            ColorPickTipIslandView()
        case .ocrSelectTip:
            OCRSelectTipIslandView()
        case .screenCaptureTip:
            ScreenCaptureTipIslandView(kind: .screenshot, compact: compact)
        case .screenRecordTip:
            ScreenCaptureTipIslandView(kind: .screenRecord, compact: compact)
        case .aiUsageAlert(_, let providerName, let remainingPercent, let stage, let resetsAt):
            AIUsageIslandCardView(
                providerName: providerName,
                remainingPercent: remainingPercent,
                stage: stage,
                resetsAt: resetsAt,
                errorMessage: nil,
                compact: compact,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .moveReminder(let notice):
            MoveReminderNoticeCard(
                notice: notice,
                compact: compact,
                flushSide: flushSide,
                bareWingContent: bareWingContent
            )
        case .meetingLead:
            MeetingLeadNoticeCard(flushSide: flushSide, bareWingContent: bareWingContent)
        }
    }
}

/// 会前提示卡：矮胶囊；入会后由会话撤提示。
private struct MeetingLeadNoticeCard: View {
    @ObservedObject private var lead = MeetingLeadSession.shared
    var flushSide: IslandFlushWingStyle.Side? = nil
    var bareWingContent: Bool = false

    var body: some View {
        if let snap = lead.snapshot {
            MeetingIslandCardView(
                title: snap.title,
                secondsToStart: snap.secondsToStart,
                showJoin: snap.showJoin,
                showAuth: snap.showAuth,
                startDate: snap.startDate,
                flushSide: flushSide,
                bareWingContent: bareWingContent,
                onJoin: { MeetingLeadSession.shared.joinFromNotice() },
                onRequestAuth: { MeetingLeadSession.shared.requestAuthFromNotice() }
            )
        } else {
            // 无快照却仍占 tip 槽 → 空黑假刘海；立刻撤掉。
            Color.clear
                .frame(width: 1, height: 1)
                .onAppear {
                    dismissOrphanMeetingNotice()
                }
                .onChange(of: lead.snapshot?.meetingID) { _, newID in
                    if newID == nil {
                        dismissOrphanMeetingNotice()
                    }
                }
        }
    }

    private func dismissOrphanMeetingNotice() {
        let center = IslandNoticeCenter.shared
        let ids = [center.slots.primary?.id, center.slots.secondary?.id].compactMap { $0 }
        for id in ids where id.hasPrefix("meeting.lead.") {
            AppLog.warn("Meeting", "会前提示无快照仍占槽，已撤空黑壳", ["id": id])
            center.dismiss(id: id)
        }
    }
}

private struct ClipboardCaptureHintNoticeCard: View {
    let text: String
    var symbol: String = "eyedropper"

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
            Text(text)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: 420, alignment: .leading)
    }
}

/// 外设图标动画：
/// - **苹果官方设备**（AirPods / Magic Mouse / Magic Keyboard 等）：绕垂直轴水平缓慢旋转 360°，一直转。
/// - **第三方品牌**：静止，无动画。
private struct PeripheralDeviceAnimation: ViewModifier {
    let isAppleDevice: Bool
    /// 一圈的时长（秒）。
    var period: Double = 4
    @State private var rotation: Double = 0

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(
                .degrees(rotation),
                axis: (x: 0, y: 1, z: 0),
                perspective: 0.3
            )
            .animation(
                isAppleDevice
                    ? .linear(duration: period).repeatForever(autoreverses: false)
                    : nil,
                value: rotation
            )
            .onAppear {
                guard isAppleDevice else { return }
                rotation = 360
            }
            .onChange(of: isAppleDevice) { _, nowApple in
                rotation = nowApple ? 360 : 0
            }
    }
}

/// 外设低电 / 满电 / 接入（PRODUCT §5.8）：
/// - **接入 = 展开态大面板**：左大图标 · 中粗体白设备名 + 灰状态 · 右大电量环（环内数字）。
/// - **低电 / 满电 = 收缩态翼 tip**：左翼仅小图标、右翼仅小状态环（无名称、无数字）。
/// - 双槽（与常驻并排）一律走收缩半翼。
/// 约 3s 自动收，可点进电量实况；根视图禁止外圈 padding；名称旁不展示 detail / 0x 代码。
struct PeripheralBatteryNoticeCard: View {
    enum Style {
        case low
        case full
        case connect
    }

    let notice: BatteryPeripheralNotice
    let style: Style
    var compact: Bool = false
    var flushSide: IslandFlushWingStyle.Side? = nil
    /// 真岛双槽：只画内容，不套黑胶囊（壳层已铺 flush 黑底）。
    var bareWingContent: Bool = false
    var previewNotchWidth: CGFloat = 110

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    @Environment(\.islandLibraryRowWidth) private var libraryRowWidth

    private var notchWidth: CGFloat {
        compact ? previewNotchWidth : max(envNotchWidth, 110)
    }

    private var barHeight: CGFloat {
        if flushSide != nil { return IslandFlushWingStyle.height }
        if compact { return 30 }
        return max(envNotchHeight, 32)
    }

    /// 真岛满岛翼宽；须与 `IslandChrome.preparedPeripheralWingWidth` 同值（自动化锁）。
    static let liveWingWidth: CGFloat = IslandChrome.preparedPeripheralWingWidth

    /// 库卡 compact 翼宽：按固定行宽自适应缩小，避免两翼+中缝溢出；默认 90。
    private var wingWidth: CGFloat {
        guard compact else { return Self.liveWingWidth }
        if let row = libraryRowWidth {
            return max(50, (row - IslandChrome.capsuleWingTipCenterGap) / 2)
        }
        return 90
    }

    private var centerClearWidth: CGFloat {
        IslandChrome.wingTipCenterClearWidth(
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    private var displayName: String {
        Self.cleanedDeviceName(notice.deviceName)
    }

    private var accessibilityStatus: String {
        switch style {
        case .low:
            return L10n.Battery.tipLowAccessibility(notice.percent ?? 0)
        case .full:
            return L10n.Battery.tipFullAccessibility(notice.percent ?? 100)
        case .connect:
            if let pct = notice.percent {
                return "\(L10n.PeripheralTip.connectBadge)，\(L10n.Battery.tipPercentBadge(pct))"
            }
            return L10n.PeripheralTip.connectBadge
        }
    }

    /// 设置 / 图鉴样张。`flushSide` 非 nil 时只出半岛自身半翼（带黑胶囊），不叠满岛边距。
    static func previewSample(
        style: Style,
        threshold: Int = 15,
        compact: Bool = true,
        flushSide: IslandFlushWingStyle.Side? = nil,
        includeChrome: Bool = true
    ) -> some View {
        let notice: BatteryPeripheralNotice
        switch style {
        case .low:
            notice = BatteryPeripheralNotice(
                id: "preview.low",
                deviceID: "preview.mouse",
                deviceName: L10n.Battery.tipSampleMouse,
                kind: .mouse,
                percent: 12,
                threshold: threshold,
                detail: L10n.Battery.lowNoticeDetail(12, threshold)
            )
        case .full:
            notice = BatteryPeripheralNotice(
                id: "preview.full",
                deviceID: "preview.keyboard",
                deviceName: L10n.Battery.tipSampleKeyboard,
                kind: .keyboard,
                percent: 100,
                threshold: 100,
                detail: L10n.Battery.fullNoticeDetail
            )
        case .connect:
            notice = BatteryPeripheralNotice(
                id: "preview.connect",
                deviceID: "preview.headphones",
                deviceName: L10n.PeripheralTip.tipSampleHeadphones,
                kind: .headphones,
                percent: 86,
                threshold: 0,
                detail: L10n.PeripheralTip.connectNoticeDetail
            )
        }
        let card = PeripheralBatteryNoticeCard(
            notice: notice,
            style: style,
            compact: compact,
            flushSide: flushSide
        )
        if flushSide != nil {
            return AnyView(card)
        }
        guard includeChrome else { return AnyView(card) }
        // 接入单独上岛 = 展开态大面板：按通知面板边距包壳，不走贴刘海 tip 底距。
        if style == .connect, !compact {
            let insets = IslandChrome.insets(for: .notice, notchHeight: 32)
            return AnyView(
                card
                    .padding(.top, insets.top)
                    .padding(.horizontal, insets.horizontal)
                    .padding(.bottom, insets.bottom)
            )
        }
        return AnyView(
            card
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: SettingsIslandPreviewWidth.tipDetailMinHeight)
        )
    }

    var body: some View {
        Group {
            if let flushSide {
                flushCapsule(side: flushSide)
            } else if showsExpandedPanel {
                expandedPanelBody
            } else {
                fullWingBody
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { openBatteryLive(reason: "\(style)NoticeTap") }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(displayName)，\(accessibilityStatus)")
    }

    /// 接入单独满岛才走展开态大面板；库卡 / 图鉴样张（`compact`）与双槽仍走收缩翼。
    private var showsExpandedPanel: Bool {
        style == .connect && flushSide == nil && !compact
    }

    /// 展开态大面板：左大图标 · 中设备名 + 状态 · 右大电量环（环内数字）。
    private var expandedPanelBody: some View {
        HStack(spacing: 14) {
            deviceIcon(size: 30, side: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(displayName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                Text(L10n.PeripheralTip.connectBadge)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .lineLimit(1)
            }

            Spacer(minLength: 16)

            PeripheralBatteryStatusGlyph(
                style: style,
                percent: notice.percent,
                size: 46,
                showsPercentLabel: true
            )
        }
        .frame(minWidth: IslandChrome.expandedNoticeMinContentWidth)
        .frame(height: IslandChrome.expandedNoticeContentHeight)
    }

    /// 收缩态翼 tip：左翼仅小图标、右翼仅小状态环，各自在翼内居中。
    private var fullWingBody: some View {
        IslandNotchWingTipRow(
            centerClearWidth: centerClearWidth,
            height: barHeight
        ) {
            deviceIcon(size: compact ? 14 : 16, side: compact ? 18 : 20)
                .frame(width: wingWidth, alignment: .center)
        } right: {
            PeripheralBatteryStatusGlyph(
                style: style,
                percent: rightWingPercent,
                size: 18
            )
            .frame(width: wingWidth, alignment: .center)
        }
    }

    /// 半岛：左簇设备图标 · 右侧状态环（与满岛收缩态同款，不显示数字）。
    private func flushCapsule(side: IslandFlushWingStyle.Side) -> some View {
        let pct = notice.percent ?? (style == .full ? 100 : nil)
        let row = HStack(spacing: 0) {
            // 半岛左侧设备图标一律白；色只留给右侧电量环。
            deviceIcon(size: 15, side: 18)
            Spacer(minLength: IslandFlushWingStyle.bareContentSpacerMin)
            PeripheralBatteryStatusGlyph(
                style: style,
                percent: pct,
                size: 16
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        if bareWingContent {
            return AnyView(row.islandBareFlushWingContent(side: side))
        }
        return AnyView(IslandFlushWingCapsule(side: side) { row })
    }

    /// 设备图标：按种类 + 名称选苹果设备符号；苹果官方设备入场后水平缓慢旋转，第三方静止。
    private func deviceIcon(size: CGFloat, side: CGFloat) -> some View {
        let symbolName = Self.deviceSymbol(kind: notice.kind, name: notice.deviceName)
        return Image(systemName: symbolName)
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(Color.white.opacity(0.95))
            .frame(width: side, height: side, alignment: .center)
            .modifier(PeripheralDeviceAnimation(
                isAppleDevice: Self.isAppleDeviceSymbol(symbolName)
            ))
    }

    /// 判断一个 deviceSymbol 返回值是否是苹果官方设备专属符号（用于决定是否启用旋转动画）。
    static func isAppleDeviceSymbol(_ symbol: String) -> Bool {
        switch symbol {
        case "airpodsmax", "airpodspro", "airpods.gen3",
             "magicmouse", "keyboard.fill", "applewatch", "iphone", "ipad",
             "touchpad.and.arrow.down",
             "beats.headphones", "beats.powerbeatspro":
            return true
        default:
            return false
        }
    }

    /// 苹果设备符号（按种类 + 名称细分；无对应符号时退回通用图标）。
    static func deviceSymbol(kind: BatteryDeviceKind, name: String) -> String {
        let lower = name.lowercased()
        switch kind {
        case .headphones, .headset:
            if lower.contains("max") { return "airpodsmax" }
            if lower.contains("powerbeats") { return "beats.powerbeatspro" }
            if lower.contains("beats") { return "beats.headphones" }
            if lower.contains("pro") { return "airpodspro" }
            if lower.contains("airpods") { return "airpods.gen3" }
            return "headphones"
        case .mouse:
            if lower.contains("magic") || name.contains("妙控") { return "magicmouse" }
            return "computermouse"
        case .keyboard:
            if lower.contains("magic") || name.contains("妙控") { return "keyboard.fill" }
            return "keyboard"
        case .trackpad:
            return "touchpad.and.arrow.down"
        case .gamepad:
            return "gamecontroller"
        case .phone:
            return "iphone"
        case .tablet:
            return "ipad"
        case .watch:
            return "applewatch"
        case .other:
            return "battery.100"
        }
    }

    /// 满电默认 100；低电用通知值；接入仅在读得到时显示。
    private var rightWingPercent: Int? {
        switch style {
        case .full:
            return notice.percent ?? 100
        case .low:
            return notice.percent
        case .connect:
            return notice.percent
        }
    }

    private func openBatteryLive(reason: String) {
        AppLog.info("IslandNotice", "电量提示改开控制中心", [
            "reason": reason,
            "device": notice.deviceID,
            "style": "\(style)"
        ])
        IslandNoticeCenter.shared.dismiss(id: notice.id)
        ControlCenterPanelController.shared.present(from: nil)
    }

    /// 去掉名称尾部 `0x…` / `(0x…)` 一类产品代码。
    static func cleanedDeviceName(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let regex = try? NSRegularExpression(
            pattern: #"\s*\(?0[xX][0-9A-Fa-f]+\)?\s*$"#
        ) else { return trimmed }
        let range = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
        return regex.stringByReplacingMatches(in: trimmed, range: range, withTemplate: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// 外设 / 本机电池 tip 状态环（展开态大环含数字 / 收缩态小环共用）。
/// 满电：整环绿 + 闪电（固定）；低电：红弧；接入：按实际电量画弧（低电红、其余绿；无读数只画轨）。
struct PeripheralBatteryStatusGlyph: View {
    let style: PeripheralBatteryNoticeCard.Style
    /// 接入 / 低电按此画弧；满电忽略。
    var percent: Int? = nil
    var size: CGFloat = 20
    /// 展开态大环：环内显示粗体数字（与弧同色）。
    var showsPercentLabel: Bool = false

    /// 接入态环低于此百分比转红（与低电提示同族）。
    static let connectLowRingPercent = 20

    /// 满电绿（HTML secondary-fixed-dim ≈ #53e16f）。
    private var fullAccent: Color {
        Color(.sRGB, red: 0.325, green: 0.882, blue: 0.435, opacity: 1)
    }
    /// 低电红（error ≈ #FF3B30 族）。
    private var lowAccent: Color {
        IslandFlushWingStyle.accentDanger
    }
    /// 接入：读不到电量时中性灰。
    private var connectNeutral: Color {
        Color.white.opacity(0.35)
    }

    private var ringDiameter: CGFloat { size * 0.9 }
    private var ringLine: CGFloat { max(2, size * 0.125) }

    private var accent: Color {
        switch style {
        case .full: return fullAccent
        case .low: return lowAccent
        case .connect:
            guard let percent else { return connectNeutral }
            return percent <= Self.connectLowRingPercent ? lowAccent : fullAccent
        }
    }

    private var trackColor: Color {
        switch style {
        case .full: return .clear
        case .connect: return Color.white.opacity(0.14)
        case .low: return Color.white.opacity(0.20)
        }
    }

    /// 0…1；满电恒 1；无读数时接入画空轨、低电至少可见一小段。
    private var progress: CGFloat {
        switch style {
        case .full:
            return 1
        case .connect:
            guard let percent else { return 0 }
            return min(max(CGFloat(percent) / 100, 0), 1)
        case .low:
            let raw = percent ?? 12
            return min(max(CGFloat(raw) / 100, 0.04), 1)
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: ringLine)
                .frame(width: ringDiameter, height: ringDiameter)

            if style == .full {
                Circle()
                    .stroke(fullAccent, lineWidth: ringLine)
                    .frame(width: ringDiameter, height: ringDiameter)
                Image(systemName: "bolt.fill")
                    .font(.system(size: max(8, size * 0.5), weight: .bold))
                    .foregroundStyle(Color.white)
            } else if progress > 0 {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        accent,
                        style: StrokeStyle(lineWidth: ringLine, lineCap: .round)
                    )
                    .frame(width: ringDiameter, height: ringDiameter)
                    .rotationEffect(.degrees(-90))
            }

            if showsPercentLabel, style != .full, let percent {
                Text("\(percent)")
                    .font(.system(size: max(9, size * 0.4), weight: .bold))
                    .foregroundStyle(accent)
                    .monospacedDigit()
                    .lineLimit(1)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// RAM 高压 tip：窄翼——左 `RAMPressureIcon`、右百分比；悬停左免打扰 / 右进程树。
/// 盖住常驻；**不**再画 Top App。程序 expand + 约 3s。禁止一键杀进程。根视图禁止外圈 padding。
struct RAMPressureNoticeCard: View {
    let notice: ResourceRAMPressureNotice
    var compact: Bool = false
    var flushSide: IslandFlushWingStyle.Side? = nil
    var bareWingContent: Bool = false
    var previewNotchWidth: CGFloat = 110

    /// 真岛满岛翼宽；须与 `IslandChrome.preparedRAMPressureWingWidth` 同值。
    static let liveWingWidth: CGFloat = IslandChrome.preparedRAMPressureWingWidth
    /// 真岛左图标框边长；近岛高，须明显大于右百分比字号（PRODUCT §5.10）。
    static let liveIconSide: CGFloat = 28

    #if DEBUG
    /// 测试台样式图鉴假数据。`flushSide` 时只出半岛自身半翼。
    static func previewSample(
        compact: Bool = true,
        flushSide: IslandFlushWingStyle.Side? = nil
    ) -> some View {
        let card = RAMPressureNoticeCard(
            notice: ResourceRAMPressureNotice(
                id: "preview.ram",
                ramUsedBytes: 28_000_000_000,
                ramPercent: 96,
                topAppName: "Xcode",
                topAppBundleID: "com.apple.dt.Xcode",
                topAppMemoryBytes: 4_200_000_000
            ),
            compact: compact,
            flushSide: flushSide,
            bareWingContent: flushSide != nil
        )
        if let flushSide {
            return AnyView(
                IslandFlushWingCapsule(side: flushSide, width: IslandChrome.dualFlushCompactWingWidth) {
                    card
                }
            )
        }
        return AnyView(card)
    }
    #endif

    private let accentRed = IslandFlushWingStyle.accentDanger
    private let muteWell = Color.white.opacity(0.14)

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    /// 指针是否落在本屏岛上（展开态唯一入口）。
    @Environment(\.islandPointerInside) private var pointerInside
    /// 双翼半岛：指针所在侧。
    @Environment(\.islandHoverWingSide) private var hoverWingSide

    private var notchWidth: CGFloat {
        compact ? previewNotchWidth : max(envNotchWidth, 110)
    }

    private var barHeight: CGFloat {
        if flushSide != nil { return IslandFlushWingStyle.height }
        if compact { return 30 }
        return max(envNotchHeight, 32)
    }

    private var wingWidth: CGFloat { Self.liveWingWidth }

    private var totalWidth: CGFloat {
        IslandChrome.wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    /// 胶囊态：图标与百分比紧挨（PRODUCT：禁中空）。
    private static let capsuleClusterSpacing: CGFloat = 8
    private static let capsuleHorizontalPad: CGFloat = 8

    /// 展开态（指针落在本屏岛上 / 本翼）：信息簇不动，外缘追加操作钮，壳随内容加宽。
    private var showsActions: Bool {
        if flushSide != nil { return hoverWingSide == flushSide }
        return pointerInside
    }

    var body: some View {
        Group {
            if let flushSide {
                flushCapsule(side: flushSide)
            } else {
                fullWingBody
            }
        }
        .contentShape(Rectangle())
        .animation(.easeOut(duration: 0.18), value: showsActions)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            L10n.ResourceMonitor.noticeTitle(notice.ramUsedBytes)
        )
    }

    private var fullWingBody: some View {
        Group {
            // 内容贴刘海侧（2pt）排布；胶囊态并成一颗，中缝 8pt。悬停左免打扰、右进程树。
            IslandNotchWingTipRow(
                centerClearWidth: IslandChrome.wingTipCenterClearWidth(
                    notchWidth: notchWidth,
                    isCapsulePresentation: usesCapsulePresentation
                ),
                height: barHeight
            ) {
                leftCluster
            } right: {
                rightCluster
            }
        }
    }

    /// 半岛半块：图标贴左，红百分比紧跟；悬停仍双方钮并排（半翼宽不够分左右）。
    private func flushCapsule(side: IslandFlushWingStyle.Side) -> some View {
        let row = HStack(spacing: Self.capsuleClusterSpacing) {
            leftCluster
            rightCluster
            Spacer(minLength: 0)
        }
        if bareWingContent {
            return AnyView(row.islandBareFlushWingContent(side: side))
        }
        return AnyView(IslandFlushWingCapsule(side: side) { row })
    }

    /// 近岛高（图标框 26/28）。
    private var memoryIconSide: CGFloat { compact ? 26 : Self.liveIconSide }

    /// Apple 原生风格：黑底圆角方块 + 白色 memorychip.fill，与会议图标同一套图标语言。
    private var memoryIcon: some View {
        let symbolSize: CGFloat = compact ? 14.5 : 15.75
        return ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.black)
            Image(systemName: "memorychip.fill")
                .font(.system(size: symbolSize, weight: .semibold))
                .foregroundStyle(Color.white)
        }
        .frame(width: memoryIconSide, height: memoryIconSide)
        .accessibilityHidden(true)
    }

    /// 左翼：芯片告警图标；展开态在外缘（外侧）追加免打扰钮。
    private var leftCluster: some View {
        HStack(spacing: IslandHoverExpandedMetrics.actionsSpacing) {
            if showsActions {
                muteButton
            }
            memoryIcon
        }
    }

    /// 右翼：红色百分比；展开态在外缘追加进程树钮。
    private var rightCluster: some View {
        HStack(spacing: IslandHoverExpandedMetrics.actionsSpacing) {
            Text(L10n.ResourceMonitor.tipPercent(notice.ramPercent))
                .font(.system(size: compact ? 12.5 : 13, weight: .bold, design: .rounded))
                .foregroundStyle(accentRed)
                .monospacedDigit()
                .lineLimit(1)
            if showsActions {
                manageButton
            }
        }
    }

    private static let actionButtonSide: CGFloat = 28

    /// 浮层岛上 SwiftUI Button 易点不中；与会议半块一样用 onTapGesture。
    private var muteButton: some View {
        Image(systemName: "bell.slash.fill")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: Self.actionButtonSide, height: Self.actionButtonSide)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(muteWell)
            )
            .contentShape(Rectangle())
            .fixedSize(horizontal: true, vertical: true)
            .onTapGesture {
                AppLog.info("IslandNotice", "RAM 通知：免打扰 30 分钟", ["id": notice.id])
                ResourceMonitorSession.shared.muteAlerts30m()
                // muteAlerts30m 会撤 tip；此处再强制收岛，避免悬停保展开留下空翼。
                IslandController.shared?.collapse(reason: "ramMute")
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(L10n.ResourceMonitor.muteTip)
    }

    /// 打开进程树：与免打扰同尺寸方钮（禁文字胶囊拉扁）。
    private var manageButton: some View {
        Image(systemName: "chart.bar.fill")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.black)
            .frame(width: Self.actionButtonSide, height: Self.actionButtonSide)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white)
            )
            .contentShape(Rectangle())
            .fixedSize(horizontal: true, vertical: true)
            .onTapGesture {
                AppLog.info("IslandNotice", "RAM 通知：打开进程树设置页", ["id": notice.id])
                IslandNoticeCenter.shared.dismiss(id: notice.id)
                IslandController.shared?.collapse(reason: "ramManage")
                SettingsNavigator.shared.open(.resourceMonitor)
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(L10n.ResourceMonitor.manageTip)
    }
}

