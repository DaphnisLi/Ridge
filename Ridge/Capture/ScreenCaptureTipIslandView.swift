import SwiftUI

/// 截屏 / 录屏进行中引导（产品 **A** 满岛独占）。
/// 截屏：左右双 pill「截屏 | 长截屏」；当前态高亮无 Tab，对侧灰字 + Tab 键帽。
/// 录屏：左呼吸红点 + 时长 | 右结束（禁「录屏」文案）。根视图禁止外圈 padding。
struct ScreenCaptureTipIslandView: View {
    enum Kind {
        case screenshot
        case screenRecord
    }

    var kind: Kind
    var compact: Bool = false
    var previewNotchWidth: CGFloat = 110
    /// 样张用假时长；真岛跟 `session.recordingElapsedSeconds`。
    var previewElapsedSeconds: Int = 12

    @ObservedObject private var session = ScreenCaptureSession.shared

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    /// 指针是否落在本屏岛上（展开态唯一入口）。
    @Environment(\.islandPointerInside) private var pointerInside

    /// 展开态（指针落在岛上）：模式 pill / 「结束」可点；收缩态只展示信息与键帽提示。
    private var showsActions: Bool { pointerInside }

    private var notchWidth: CGFloat {
        compact ? previewNotchWidth : max(envNotchWidth, 110)
    }

    private var barHeight: CGFloat {
        if compact { return 30 }
        // 与音乐收起全岛同高（刘海齐平）；禁再用裸 notchHeight 或叠 tip 底距。
        return NotchGeometry.compactPanelHeight(notchHeight: max(envNotchHeight, 1))
    }

    private var wingWidth: CGFloat {
        switch kind {
        case .screenshot:
            // 库卡：翼 90，中空由库卡翼行宽（183）重算，留白与其它 tip 一致（曾 100 导致右侧键帽被裁）。
            return compact ? 90 : 112
        case .screenRecord:
            // 只有「红点 + 时长 | 结束」；库卡同样翼 90，避免整行居中留下大边距。
            return compact ? 90 : ScreenCaptureTipMetrics.screenRecordWingWidth
        }
    }

    private var totalWidth: CGFloat {
        IslandChrome.wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    /// 长截屏已开始滚动拼接：模式锁定，只留「长截屏中 | ⏎ 结束」。
    private var showsLongCaptureProgress: Bool {
        kind == .screenshot && !compact && session.isCaptureCommitted && session.mode == .long
    }

    /// 预览样张：当作「截屏」模式，右侧出 Tab。
    private var effectiveMode: ScreenshotMode {
        compact ? .short : session.mode
    }

    private var recordingElapsedDisplay: String {
        let seconds = compact ? previewElapsedSeconds : session.recordingElapsedSeconds
        return ScreenCaptureSession.formatRecordingElapsed(seconds)
    }

    var body: some View {
        IslandNotchWingTipRow(
            centerClearWidth: IslandChrome.wingTipCenterClearWidth(
                notchWidth: notchWidth,
                isCapsulePresentation: usesCapsulePresentation
            ),
            height: barHeight
        ) {
            switch kind {
            case .screenshot:
                if showsLongCaptureProgress {
                    Text(L10n.ControlCenter.screenshotLongInProgress)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.horizontal, 8)
                } else if showsActions {
                    modePill(
                        title: L10n.ControlCenter.screenshotModeShort,
                        selected: effectiveMode == .short,
                        showsTabKeycap: effectiveMode != .short
                    ) {
                        session.setScreenshotMode(.short)
                    }
                } else {
                    modeLabel(
                        title: L10n.ControlCenter.screenshotModeShort,
                        selected: effectiveMode == .short
                    )
                }
            case .screenRecord:
                HStack(spacing: 6) {
                    ScreenRecordBreathingDot(diameter: compact ? 8 : 9)
                    // 收缩态只留红点，时长放右簇；展开态时长与红点同簇，右簇让给「结束」。
                    if showsActions {
                        recordingElapsedLabel
                    }
                }
            }
        } right: {
            switch kind {
            case .screenshot:
                if showsLongCaptureProgress {
                    if showsActions {
                        Button {
                            // 结束并出图（不是丢弃）：与 Esc 的取消区分。
                            session.requestLongCaptureStop(reason: "islandStop")
                        } label: {
                            HStack(spacing: 6) {
                                keycap(L10n.ControlCenter.screenshotLongStopKeycap)
                                Text(L10n.ControlCenter.screenshotLongStop)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Color.white)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.white.opacity(0.18), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .contentShape(Rectangle())
                        .accessibilityLabel(L10n.ControlCenter.screenshotLongStopHint)
                    } else {
                        // 收缩态：键帽 + 文案仅作提示，不可点。
                        HStack(spacing: 6) {
                            keycap(L10n.ControlCenter.screenshotLongStopKeycap)
                            Text(L10n.ControlCenter.screenshotLongStop)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.white)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 8)
                    }
                } else if showsActions {
                    modePill(
                        title: L10n.ControlCenter.screenshotModeLong,
                        selected: effectiveMode == .long,
                        showsTabKeycap: effectiveMode != .long
                    ) {
                        session.setScreenshotMode(.long)
                    }
                } else {
                    HStack(spacing: 6) {
                        modeLabel(
                            title: L10n.ControlCenter.screenshotModeLong,
                            selected: effectiveMode == .long
                        )
                        if effectiveMode != .long {
                            keycap("tab")
                        }
                    }
                }
            case .screenRecord:
                if showsActions {
                    Button {
                        ScreenCaptureSession.shared.stopRecordingFromIsland()
                    } label: {
                        Text(L10n.ControlCenter.screenRecordTipStop)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.18), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .contentShape(Rectangle())
                } else {
                    recordingElapsedLabel
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityHint(accessibilityHint)
        .animation(.easeOut(duration: 0.16), value: showsActions)
    }

    private var recordingElapsedLabel: some View {
        Text(recordingElapsedDisplay)
            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Color.white.opacity(0.95))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
    }

    /// 收缩态模式文案：纯信息（无 pill 底 / 无点击热区）；当前模式高亮，对侧灰字。
    private func modeLabel(title: String, selected: Bool) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(selected ? Color.white : Color.white.opacity(0.50))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }

    private var accessibilityHint: String {
        if showsLongCaptureProgress { return L10n.ControlCenter.screenshotLongStopHint }
        return kind == .screenshot ? L10n.ControlCenter.screenshotModeToggleHint : ""
    }

    private var accessibilityTitle: String {
        switch kind {
        case .screenshot:
            if showsLongCaptureProgress { return L10n.ControlCenter.screenshotLongInProgress }
            return effectiveMode == .long
                ? L10n.ControlCenter.screenshotModeLong
                : L10n.ControlCenter.screenshotModeShort
        case .screenRecord:
            return "\(L10n.ScreenRecord.widgetName) \(recordingElapsedDisplay)"
        }
    }

    /// 录屏左翼红点：约 1s 周期呼吸。
    private struct ScreenRecordBreathingDot: View {
        var diameter: CGFloat
        private let period: TimeInterval = 1.0
        @State private var phase: CGFloat = 0

        var body: some View {
            let ringScale = 1 + 1.15 * phase
            let ringOpacity = 0.8 * (1 - phase)
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.55))
                    .frame(width: diameter, height: diameter)
                    .scaleEffect(ringScale)
                    .opacity(ringOpacity)
                Circle()
                    .fill(Color.red)
                    .frame(width: diameter, height: diameter)
            }
            .frame(width: diameter * 1.6, height: diameter * 1.6)
            .onReceive(
                Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()
            ) { date in
                let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period)
                phase = CGFloat(t / period)
            }
            .accessibilityHidden(true)
        }
    }

    /// 双 pill：选中浅白底近白字、无 Tab；未选透明底半透明字 + Tab 键帽。
    private func modePill(
        title: String,
        selected: Bool,
        showsTabKeycap: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 13, weight: selected ? .medium : .regular))
                    .foregroundStyle(Color.white.opacity(selected ? 1 : 0.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                if showsTabKeycap {
                    tabKeycap
                }
            }
            // 库卡 183 翼行：双 pill 要放进 89pt 翼里，内边距收一半，禁把「长截屏」截成「长…」。
            .padding(.horizontal, compact ? 6 : 12)
            .padding(.vertical, 4)
            .background(
                Color.white.opacity(selected ? ScreenCaptureTipMetrics.pillActiveFill : 0),
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
        .accessibilityLabel(title)
        .accessibilityHint(showsTabKeycap ? L10n.ControlCenter.screenshotModeToggleHint : "")
        .allowsHitTesting(!compact)
    }

    private var tabKeycap: some View {
        keycap(L10n.ControlCenter.screenshotModeToggleHint)
    }

    /// 小键帽（Tab / Esc 共用）：等宽字 + 浅底细描边。
    private func keycap(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium, design: .monospaced))
            .foregroundStyle(Color.white.opacity(ScreenCaptureTipMetrics.tabKeycapForeground))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Color.white.opacity(ScreenCaptureTipMetrics.tabKeycapFill),
                in: RoundedRectangle(cornerRadius: ScreenCaptureTipMetrics.tabKeycapRadius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: ScreenCaptureTipMetrics.tabKeycapRadius, style: .continuous)
                    .strokeBorder(
                        Color.white.opacity(ScreenCaptureTipMetrics.tabKeycapStroke),
                        lineWidth: 1
                    )
            )
            .accessibilityHidden(true)
    }
}

/// 截屏 tip 双 pill / Tab 键帽令牌（对齐 PRODUCT §5.5.1 稿面）。
enum ScreenCaptureTipMetrics {
    /// 选中 pill 浅白底。
    static let pillActiveFill: CGFloat = 0.18
    /// Tab 键帽字色。
    static let tabKeycapForeground: CGFloat = 0.45
    /// Tab 键帽底。
    static let tabKeycapFill: CGFloat = 0.06
    /// Tab 键帽描边。
    static let tabKeycapStroke: CGFloat = 0.12
    /// Tab 键帽圆角。
    static let tabKeycapRadius: CGFloat = 4
    /// 录屏 tip 单侧翼宽：容得下「红点 + 至多 `1:02:03`」与「结束」钮，不再留大块空翼。
    static let screenRecordWingWidth: CGFloat = 78
}
