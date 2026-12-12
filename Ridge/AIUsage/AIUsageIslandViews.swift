import AppKit
import SwiftUI

/// 岛上 AI 额度瞬时 tip：左 App 图标 · 右圆环进度（剩余%）；三态绿/琥珀/红。
/// 壳层 `usesNotchWingChrome`；根视图禁止外圈 padding。
struct AIUsageIslandCardView: View {
    let providerName: String
    let remainingPercent: Int?
    let stage: AIUsageStage
    let resetsAt: Date?
    let errorMessage: String?
    var compact: Bool = false
    var flushSide: IslandFlushWingStyle.Side? = nil
    /// 真岛双槽：只画内容，不套黑胶囊（对齐音乐左翼）。
    var bareWingContent: Bool = false
    var previewNotchWidth: CGFloat = 110

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation

    private var notchWidth: CGFloat {
        compact ? previewNotchWidth : max(envNotchWidth, 110)
    }

    private var barHeight: CGFloat {
        if flushSide != nil { return IslandFlushWingStyle.height }
        if compact { return 30 }
        return max(envNotchHeight, 32)
    }

    /// 真岛满岛翼宽；须与 `IslandChrome.preparedAIUsageWingWidth` 同值。
    static let liveWingWidth: CGFloat = IslandChrome.preparedAIUsageWingWidth

    private var wingWidth: CGFloat { Self.liveWingWidth }

    private var totalWidth: CGFloat {
        IslandChrome.wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    /// 胶囊态：图标与圆环间距（PRODUCT：紧挨成簇）。
    private static let capsuleClusterSpacing: CGFloat = 8
    /// 左右内边：右侧须吃进圆环描边半宽，禁右缘裁切。
    private static let capsuleHorizontalPad: CGFloat = 8

    /// 左 App 图标外框（PRODUCT ≈22）。
    private var iconSide: CGFloat { compact ? 20 : 22 }
    /// 右圆环外框：略小于左图标（PRODUCT ≈18）。
    private var ringSide: CGFloat { compact ? 16 : 18 }
    private var ringLine: CGFloat { compact ? 1.8 : 2.0 }
    private var iconCorner: CGFloat { compact ? 4.5 : 5.5 }

    /// 圆环弧长：剩余额度 0…1；未知时画空轨。
    private var remainingFraction: CGFloat {
        guard let remainingPercent else { return 0 }
        return CGFloat(min(100, max(0, remainingPercent))) / 100
    }

    private var ringTint: Color { stage.accent }

    var body: some View {
        Group {
            if let flushSide {
                flushCapsule(side: flushSide)
            } else {
                fullWingBody
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }

    private var fullWingBody: some View {
        Group {
            if usesCapsulePresentation {
                // 无刘海：同尺寸成簇居中。
                HStack(alignment: .center, spacing: Self.capsuleClusterSpacing) {
                    providerIcon
                    remainingRing
                }
                .padding(.horizontal, Self.capsuleHorizontalPad)
                .frame(height: barHeight)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                // 有刘海：左右分翼 + 刘海侧 1pt；禁再把左翼吃进刘海宽（曾 notch*0.28 贴死）。
                IslandNotchWingTipRow(
                    wingWidth: wingWidth,
                    centerClearWidth: IslandChrome.wingTipCenterClearWidth(
                        notchWidth: notchWidth,
                        isCapsulePresentation: false
                    ),
                    height: barHeight,
                    totalWidth: totalWidth,
                    // 库卡/详情预览：贴满翼外缘（chrome 已给 10pt），与其它 tip 一致；真岛仍居中成簇。
                    leftAlignment: compact ? .leading : .center,
                    rightAlignment: compact ? .trailing : .center
                ) {
                    providerIcon
                } right: {
                    remainingRing
                }
            }
        }
    }

    /// 半岛半块：图标贴左，圆环紧跟（同外框）。
    private func flushCapsule(side: IslandFlushWingStyle.Side) -> some View {
        let row = HStack(spacing: Self.capsuleClusterSpacing) {
            providerIcon
            remainingRing
            Spacer(minLength: 0)
        }
        if bareWingContent {
            return AnyView(row.islandBareFlushWingContent())
        }
        return AnyView(IslandFlushWingCapsule(side: side) { row })
    }

    /// 系统图标透明边补偿：放大后再裁进 `iconSide`。
    private static let iconBleedScale: CGFloat = 1.28

    private var providerIcon: some View {
        Group {
            if let image = Self.cursorAppIcon() {
                // NSWorkspace 图标四周空白大；仅 fill 仍显小，须 bleed 放大再 clip。
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fill)
                    .frame(
                        width: iconSide * Self.iconBleedScale,
                        height: iconSide * Self.iconBleedScale
                    )
                    .frame(width: iconSide, height: iconSide)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: iconCorner, style: .continuous))
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: compact ? 12 : 14, weight: .semibold))
                    .foregroundStyle(ringTint)
                    .frame(width: iconSide, height: iconSide)
            }
        }
        .frame(width: iconSide, height: iconSide)
        .fixedSize()
        .accessibilityHidden(true)
    }

    /// 圆环进度：外框小于左图标；`strokeBorder` 内描边，禁竖向拉高。
    private var remainingRing: some View {
        ZStack {
            Circle()
                .strokeBorder(ringTint.opacity(0.28), lineWidth: ringLine)
            Circle()
                .trim(from: 0, to: max(remainingFraction, remainingPercent == nil ? 0 : 0.02))
                .stroke(
                    ringTint,
                    style: StrokeStyle(lineWidth: ringLine, lineCap: .round)
                )
                // trim+stroke 默认画在中线；略内收与 strokeBorder 外缘对齐。
                .padding(ringLine / 2)
                .rotationEffect(.degrees(-90))
                .shadow(color: ringTint.opacity(0.45), radius: 1.5, x: 0, y: 0)
                .modifier(AIUsagePingModifier(enabled: stage == .warning || stage == .critical))
        }
        .frame(width: ringSide, height: ringSide)
        .fixedSize()
        .accessibilityHidden(true)
    }

    private var percentText: String {
        if let errorMessage, remainingPercent == nil {
            return "--%"
        }
        return remainingPercent.map { "\($0)%" } ?? "--%"
    }

    private var accessibilityText: String {
        let reset = Self.resetCountdownText(resetsAt)
        if let errorMessage, remainingPercent == nil {
            return "\(providerName)，\(errorMessage)，\(reset)"
        }
        return "\(providerName) \(percentText)，\(reset)"
    }

    // MARK: - Formatters

    /// 设置页等一行摘要。
    static func notchResetBadge(_ date: Date?) -> String {
        resetCountdownText(date)
    }

    static func resetCountdownText(_ date: Date?, now: Date = Date()) -> String {
        guard let date else { return L10n.AIUsage.resetUnknown }
        let remain = date.timeIntervalSince(now)
        if remain <= 0 { return L10n.AIUsage.resetSoon }
        let seconds = Int(remain.rounded(.down))
        if seconds > 24 * 3600 {
            let days = max(seconds / 86_400, 1)
            return L10n.AIUsage.resetAfterDays(days)
        }
        if seconds > 3600 {
            let hours = max(seconds / 3600, 1)
            return L10n.AIUsage.resetAfterHours(hours)
        }
        let minutes = max(seconds / 60, 1)
        return L10n.AIUsage.resetInMinutesLeading(minutes)
    }

    /// Cursor.app 图标；找不到则 nil（UI 走 sparkles 占位）。
    static func cursorAppIcon() -> NSImage? {
        let candidates = [
            "com.todesktop.230313mzl4w4u92",
            "com.cursor.Cursor",
            "Cursor"
        ]
        for id in candidates {
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) {
                return NSWorkspace.shared.icon(forFile: url.path)
            }
        }
        let path = "/Applications/Cursor.app"
        if FileManager.default.fileExists(atPath: path) {
            return NSWorkspace.shared.icon(forFile: path)
        }
        return nil
    }

    /// 设置 / 图鉴样张。
    static func previewSample(
        stage: AIUsageStage = .abundant,
        remainingPercent: Int? = nil,
        compact: Bool = true,
        flushSide: IslandFlushWingStyle.Side? = nil,
        previewNotchWidth: CGFloat = 110
    ) -> AIUsageIslandCardView {
        let settings = AIUsageSettings.shared
        let remaining: Int
        let resetOffset: TimeInterval
        switch stage {
        case .abundant:
            remaining = remainingPercent ?? settings.abundantThreshold
            resetOffset = 14 * 86_400
        case .warning:
            remaining = remainingPercent ?? settings.warningThreshold
            resetOffset = 9 * 3600
        case .critical:
            remaining = remainingPercent ?? settings.criticalThreshold
            resetOffset = 47 * 60
        case .unknown:
            remaining = remainingPercent ?? 0
            resetOffset = 3600
        }
        return AIUsageIslandCardView(
            providerName: L10n.AIUsage.providerCursor,
            remainingPercent: remaining,
            stage: stage,
            resetsAt: Date().addingTimeInterval(resetOffset),
            errorMessage: nil,
            compact: compact,
            flushSide: flushSide,
            previewNotchWidth: previewNotchWidth
        )
    }
}

/// 预警 / 危急态弧轻微闪烁。
private struct AIUsagePingModifier: ViewModifier {
    let enabled: Bool
    @State private var pulse = false

    func body(content: Content) -> some View {
        if enabled {
            content
                .opacity(pulse ? 0.55 : 1)
                .onAppear {
                    withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                        pulse = true
                    }
                }
        } else {
            content
        }
    }
}
