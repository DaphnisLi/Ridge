import SwiftUI

/// 截屏 / 录屏进行中引导（产品 **A** 满岛独占）。
/// 截屏：左右双 pill「截屏 | 长截屏」；当前态高亮无 Tab，对侧灰字 + Tab 键帽。
/// 录屏：左文案 | 右结束。根视图禁止外圈 padding。
struct ScreenCaptureTipIslandView: View {
    enum Kind {
        case screenshot
        case screenRecord
    }

    var kind: Kind
    var compact: Bool = false
    var previewNotchWidth: CGFloat = 110

    @ObservedObject private var session = ScreenCaptureSession.shared

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation

    private var notchWidth: CGFloat {
        compact ? previewNotchWidth : max(envNotchWidth, 110)
    }

    private var barHeight: CGFloat {
        if compact { return 30 }
        return max(envNotchHeight, 32)
    }

    private var wingWidth: CGFloat { compact ? 100 : 112 }

    private var totalWidth: CGFloat {
        IslandChrome.wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    /// 预览样张：当作「截屏」模式，右侧出 Tab。
    private var effectiveMode: ScreenshotMode {
        compact ? .short : session.mode
    }

    var body: some View {
        IslandNotchWingTipRow(
            wingWidth: wingWidth,
            centerClearWidth: IslandChrome.wingTipCenterClearWidth(
                notchWidth: notchWidth,
                isCapsulePresentation: usesCapsulePresentation
            ),
            height: barHeight,
            totalWidth: totalWidth,
            leftAlignment: .center,
            rightAlignment: .center
        ) {
            switch kind {
            case .screenshot:
                modePill(
                    title: L10n.ControlCenter.screenshotModeShort,
                    selected: effectiveMode == .short,
                    showsTabKeycap: effectiveMode != .short
                ) {
                    session.setScreenshotMode(.short)
                }
            case .screenRecord:
                HStack(spacing: 6) {
                    Image(systemName: "record.circle")
                        .font(.system(size: compact ? 12 : 13, weight: .semibold))
                        .foregroundStyle(Color.red)
                    Text(L10n.ControlCenter.screenRecordTipLeft)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.95))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                .padding(.leading, 8)
            }
        } right: {
            switch kind {
            case .screenshot:
                modePill(
                    title: L10n.ControlCenter.screenshotModeLong,
                    selected: effectiveMode == .long,
                    showsTabKeycap: effectiveMode != .long
                ) {
                    session.setScreenshotMode(.long)
                }
            case .screenRecord:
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
                .padding(.trailing, 8)
                .contentShape(Rectangle())
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityHint(
            kind == .screenshot ? L10n.ControlCenter.screenshotModeToggleHint : ""
        )
    }

    private var accessibilityTitle: String {
        switch kind {
        case .screenshot:
            return effectiveMode == .long
                ? L10n.ControlCenter.screenshotModeLong
                : L10n.ControlCenter.screenshotModeShort
        case .screenRecord:
            return L10n.ControlCenter.screenRecordTipLeft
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
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(
                Color.white.opacity(selected ? ScreenCaptureTipMetrics.pillActiveFill : 0),
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
        .accessibilityLabel(title)
        .accessibilityHint(showsTabKeycap ? L10n.ControlCenter.screenshotModeToggleHint : "")
        .allowsHitTesting(!compact)
    }

    private var tabKeycap: some View {
        Text(L10n.ControlCenter.screenshotModeToggleHint)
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
}
