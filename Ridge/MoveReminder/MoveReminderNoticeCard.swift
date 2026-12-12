import AppKit
import SwiftUI

/// 久坐起身 tip：满岛左环规 / 右`30m`，悬停 morph 免打扰；半岛半块仍站姿+分钟+脉冲点。
/// 壳层 `usesNotchWingChrome`；根视图禁止外圈 padding。
struct MoveReminderNoticeCard: View {
    let notice: MoveReminderSession.Notice
    /// 设置样张：仍画出按钮，但不触发真实 mute。
    var isPreview: Bool = false
    var compact: Bool = false
    /// 双槽一侧：flush 胶囊（人型 + 分钟 + 琥珀呼吸点）。
    var flushSide: IslandFlushWingStyle.Side? = nil
    /// 真岛双槽：只画内容，不套黑胶囊（对齐音乐左翼）。
    var bareWingContent: Bool = false
    var previewNotchWidth: CGFloat = 110

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    @State private var isHovering = false

    /// 满岛 tip 原琥珀；半块 flush 可同色，但勿改成别的 flush 令牌去带偏满岛。
    private let amber = Color(red: 1.0, green: 0.624, blue: 0.039) // #FF9F0A

    private var notchWidth: CGFloat {
        compact ? previewNotchWidth : max(envNotchWidth, 110)
    }

    private var barHeight: CGFloat {
        if flushSide != nil { return IslandFlushWingStyle.height }
        if compact { return 30 }
        return max(envNotchHeight, 32)
    }

    /// 真岛满岛翼宽；须与 `IslandChrome.preparedMoveReminderWingWidth` 同值。
    static let liveWingWidth: CGFloat = IslandChrome.preparedMoveReminderWingWidth

    /// 库卡预览：翼 90，中空由 chrome 的库卡翼行宽（183）重算，环与时长才贴外缘；真岛仍用真翼宽。
    private var wingWidth: CGFloat { compact ? 90 : Self.liveWingWidth }

    private var totalWidth: CGFloat {
        IslandChrome.wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    /// 环规外框（含描边），避免被父级裁切。
    private var gaugeOuter: CGFloat { compact ? 17 : 19 }
    private var gaugeStroke: CGFloat { compact ? 1.8 : 2.0 }
    private var gaugeInner: CGFloat { gaugeOuter - gaugeStroke }

    /// 环规进度：按活跃分钟相对常见上限估算，至少 0.35。
    private var gaugeProgress: CGFloat {
        let ratio = CGFloat(notice.activeMinutes) / 60
        return min(max(ratio, 0.35), 0.92)
    }

    /// 满岛：悬停后右翼 `30m` → 免打扰（PRODUCT §5.6）。
    private var showsMuteMorph: Bool {
        flushSide == nil && isHovering
    }

    var body: some View {
        Group {
            if let flushSide {
                flushCapsule(side: flushSide)
            } else {
                fullWingBody
                    .onHover { hovering in
                        if isHovering != hovering {
                            isHovering = hovering
                            AppLog.debug("MoveReminder", "满岛久坐悬停", [
                                "hover": hovering,
                                "morph": showsMuteMorph
                            ])
                        }
                    }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            "\(L10n.MoveReminder.metricTitle(notice.activeMinutes))，\(L10n.MoveReminder.noticeSubtitle(notice.restMinutes))"
        )
    }

    private var fullWingBody: some View {
        Group {
            if usesCapsulePresentation {
                // 无刘海：成簇居中，勿拆成两端大空档。
                HStack(spacing: 8) {
                    leftGauge
                    rightCluster
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .frame(height: barHeight)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                // 有刘海：翼内居中（勿贴死刘海）；Row 仍钉死贴刘海侧 1pt 底缝。
                IslandNotchWingTipRow(
                    wingWidth: wingWidth,
                    centerClearWidth: IslandChrome.wingTipCenterClearWidth(
                        notchWidth: notchWidth,
                        isCapsulePresentation: false
                    ),
                    height: barHeight,
                    totalWidth: totalWidth,
                    leftAlignment: compact ? .leading : .center,
                    rightAlignment: compact ? .trailing : .center
                ) {
                    leftGauge
                } right: {
                    rightCluster
                }
            }
        }
        .contentShape(Rectangle())
        .animation(.easeOut(duration: 0.18), value: showsMuteMorph)
        .onAppear {
            AppLog.debug("MoveReminder", "满岛久坐边距", [
                "wingW": Int(wingWidth),
                "notchGap": Int(IslandChrome.wingTipNotchSideGap),
                "outerH": Int(IslandChrome.contentHorizontal),
                "capsule": usesCapsulePresentation,
                "align": "center"
            ])
        }
    }

    /// 半岛：站姿图标贴分钟数，右侧仅脉冲点（与 AI 额度半岛同口径）。
    private func flushCapsule(side: IslandFlushWingStyle.Side) -> some View {
        let row = HStack(spacing: 0) {
            HStack(spacing: IslandFlushWingStyle.iconLabelSpacing) {
                Image(systemName: "figure.stand")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(amber)
                Text("\(notice.activeMinutes)m")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.92))
                    .monospacedDigit()
                    .lineLimit(1)
            }
            Spacer(minLength: IslandFlushWingStyle.bareContentSpacerMin)
            MoveReminderFlushPulseDot(accent: amber)
        }
        if bareWingContent {
            return AnyView(row.islandBareFlushWingContent())
        }
        return AnyView(IslandFlushWingCapsule(side: side) { row })
    }

    // MARK: - Left（满岛：仅环规）

    private var leftGauge: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.18), lineWidth: gaugeStroke)
                .frame(width: gaugeInner, height: gaugeInner)
            Circle()
                .trim(from: 0, to: gaugeProgress)
                .stroke(amber, style: StrokeStyle(lineWidth: gaugeStroke, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: gaugeInner, height: gaugeInner)
            Image(systemName: "figure.seated.side.right")
                .font(.system(size: compact ? 7.5 : 8.5, weight: .bold))
                .foregroundStyle(amber)
        }
        .frame(width: gaugeOuter, height: gaugeOuter)
    }

    // MARK: - Right（满岛：`30m` ↔ 悬停免打扰）

    private var actionControlSide: CGFloat { compact ? 20 : 22 }

    private var minutesLabel: some View {
        Text(L10n.MoveReminder.metricTitle(notice.activeMinutes))
            .font(.system(size: compact ? 12 : 12.5, weight: .semibold, design: .monospaced))
            .foregroundStyle(Color.white.opacity(0.95))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .monospacedDigit()
            // 勿 fixedSize：会吃掉贴刘海 1pt（同会议倒计时）。
    }

    private var muteButton: some View {
        ZStack(alignment: .center) {
            Circle()
                .fill(Color.white.opacity(0.10))
            Image(systemName: "bell.slash.fill")
                .font(.system(size: compact ? 9 : 10, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.78))
            MoveReminderAppKitHitTarget(enabled: !isPreview && showsMuteMorph) {
                AppLog.warn("MoveReminder", "AppKit 免打扰已点击")
                MoveReminderSession.shared.muteForToday()
            }
        }
        .frame(width: actionControlSide, height: actionControlSide, alignment: .center)
        .clipShape(Circle())
        .fixedSize(horizontal: true, vertical: true)
        .accessibilityLabel(L10n.MoveReminder.muteToday)
        .accessibilityAddTraits(.isButton)
    }

    private var rightCluster: some View {
        // 有刘海：父级翼内居中；胶囊成簇时由外层 HStack 排。
        ZStack {
            minutesLabel
                .opacity(showsMuteMorph ? 0 : 1)
                .scaleEffect(showsMuteMorph ? 0.95 : 1)
                .allowsHitTesting(!showsMuteMorph)
            muteButton
                .opacity(showsMuteMorph ? 1 : 0)
                .scaleEffect(showsMuteMorph ? 1 : 0.95)
                .allowsHitTesting(showsMuteMorph)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: compact ? .trailing : .center)
        .contentShape(Rectangle())
    }

    static func previewSample(
        activeMinutes: Int = 30,
        restMinutes: Int = 2,
        compact: Bool = true,
        flushSide: IslandFlushWingStyle.Side? = nil,
        bareWingContent: Bool = false
    ) -> MoveReminderNoticeCard {
        MoveReminderNoticeCard(
            notice: .init(
                id: "preview",
                activeMinutes: activeMinutes,
                restMinutes: restMinutes
            ),
            isPreview: true,
            compact: compact,
            flushSide: flushSide,
            bareWingContent: bareWingContent
        )
    }
}

/// flush 翼琥珀呼吸点（对照久坐稿）。
private struct MoveReminderFlushPulseDot: View {
    let accent: Color
    private let period: TimeInterval = 1.0
    @State private var phase: CGFloat = 0

    var body: some View {
        let ringScale = 1 + 1.1 * phase
        let ringOpacity = 0.75 * (1 - phase)
        ZStack {
            Circle()
                .fill(accent.opacity(0.55))
                .frame(width: 8, height: 8)
                .scaleEffect(ringScale)
                .opacity(ringOpacity)
            Circle()
                .fill(accent)
                .frame(width: 8, height: 8)
        }
        .frame(width: 12, height: 12)
        .onReceive(
            Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()
        ) { date in
            let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period)
            phase = CGFloat(t / period)
        }
        .accessibilityHidden(true)
    }
}

/// 透明热区：外形由 SwiftUI `Circle` 负责，点击仍走 AppKit 首击。
private struct MoveReminderAppKitHitTarget: NSViewRepresentable {
    let enabled: Bool
    let action: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(action: action) }

    func makeNSView(context: Context) -> MoveReminderHitNSView {
        let view = MoveReminderHitNSView()
        view.coordinator = context.coordinator
        view.isEnabled = enabled
        return view
    }

    func updateNSView(_ view: MoveReminderHitNSView, context: Context) {
        context.coordinator.action = action
        view.coordinator = context.coordinator
        view.isEnabled = enabled
    }

    final class Coordinator: NSObject {
        var action: () -> Void
        init(action: @escaping () -> Void) { self.action = action }
    }
}

private final class MoveReminderHitNSView: NSView, IslandDirectHitTarget {
    weak var coordinator: MoveReminderAppKitHitTarget.Coordinator?
    var isEnabled = true

    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        bounds.contains(point) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        AppLog.warn("MoveReminder", "HitNSView mouseDown → mute")
        coordinator?.action()
    }
}
