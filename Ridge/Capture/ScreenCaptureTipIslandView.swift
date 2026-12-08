import SwiftUI

/// 截屏 / 录屏进行中引导（产品 **A** 满岛独占）。
/// 左：图标 + 文案；右：取消 / 结束。根视图禁止外圈 padding。
struct ScreenCaptureTipIslandView: View {
    enum Kind {
        case screenshot
        case screenRecord
    }

    var kind: Kind
    var compact: Bool = false
    var previewNotchWidth: CGFloat = 110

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

    private var wingWidth: CGFloat { compact ? 88 : 94 }

    private var totalWidth: CGFloat {
        IslandChrome.wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    private var title: String {
        switch kind {
        case .screenshot: return L10n.ControlCenter.screenshotTipLeft
        case .screenRecord: return L10n.ControlCenter.screenRecordTipLeft
        }
    }

    private var trailingTitle: String {
        switch kind {
        case .screenshot: return L10n.ControlCenter.screenshotTipCancel
        case .screenRecord: return L10n.ControlCenter.screenRecordTipStop
        }
    }

    private var symbol: String {
        switch kind {
        case .screenshot: return "camera.viewfinder"
        case .screenRecord: return "record.circle"
        }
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
            leftAlignment: .leading,
            rightAlignment: .trailing
        ) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: compact ? 12 : 13, weight: .semibold))
                    .foregroundStyle(kind == .screenRecord ? Color.red : Color.white)
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .padding(.leading, 8)
        } right: {
            Button {
                switch kind {
                case .screenshot:
                    IslandNoticeCenter.shared.dismiss(id: IslandNoticePayload.screenCaptureTipID)
                case .screenRecord:
                    ScreenCaptureSession.shared.stopRecordingFromIsland()
                }
            } label: {
                Text(trailingTitle)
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
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
    }
}
