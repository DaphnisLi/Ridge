import SwiftUI

/// 截屏 / 录屏进行中引导（产品 **A** 满岛独占）。
/// 截屏：当前模式一侧出名，**对侧放 Tab 钮**（切到另一模式）；**不展示取消**（Esc / 右键撤）。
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

    private var wingWidth: CGFloat { compact ? 92 : 100 }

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
                if effectiveMode == .short {
                    modeChip(
                        title: L10n.ControlCenter.screenshotModeShort,
                        selected: true
                    ) {
                        session.setScreenshotMode(.short)
                    }
                } else {
                    tabSwitchChip(target: .short)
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
                if effectiveMode == .long {
                    modeChip(
                        title: L10n.ControlCenter.screenshotModeLong,
                        selected: true
                    ) {
                        session.setScreenshotMode(.long)
                    }
                } else {
                    tabSwitchChip(target: .long)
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

    /// 对侧 Tab 钮：当前模式在一侧，另一侧只放 Tab，表明可按 / 点切换。
    private func tabSwitchChip(target: ScreenshotMode) -> some View {
        Button {
            session.setScreenshotMode(target)
        } label: {
            Text(L10n.ControlCenter.screenshotModeToggleHint)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.92))
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.16), in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(0.32), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6)
        .contentShape(Rectangle())
        .accessibilityLabel(L10n.ControlCenter.screenshotModeToggleHint)
        .accessibilityHint(
            target == .long
                ? L10n.ControlCenter.screenshotModeLong
                : L10n.ControlCenter.screenshotModeShort
        )
        .allowsHitTesting(!compact)
    }

    private func modeChip(
        title: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.white.opacity(selected ? 0.98 : 0.72))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Color.white.opacity(selected ? 0.22 : 0.08),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .strokeBorder(
                            Color.white.opacity(selected ? 0.35 : 0.12),
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6)
        .contentShape(Rectangle())
        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
        .accessibilityLabel(title)
        .allowsHitTesting(!compact)
    }
}
