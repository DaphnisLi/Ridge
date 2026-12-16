import SwiftUI

/// 本机电池 tip（PRODUCT §5.12）：
/// - **展开态大面板**（单独满岛）：左粗体白标题 + 灰副标题 · 右大电池图标带状态色光晕。
/// - **收缩态**（双槽半岛 / 库卡样张）：左白色文字 · 右状态图标（图标颜色随状态）。
/// 根视图禁止外圈 padding；翼宽对齐 `preparedWingWidth`。
struct MacBatteryNoticeCard: View {
    let notice: MacBatteryNotice
    var compact: Bool = false
    var flushSide: IslandFlushWingStyle.Side? = nil
    var bareWingContent: Bool = false
    var previewNotchWidth: CGFloat = 110

    /// 真岛满岛翼宽；须与 `IslandChrome.preparedWingWidth` 同值（自动化锁）。
    static let liveWingWidth: CGFloat = IslandChrome.preparedWingWidth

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

    /// 库卡 compact 翼宽：按固定行宽自适应缩小，避免两翼+中缝溢出；默认 90。
    private var wingWidth: CGFloat {
        guard compact else { return Self.liveWingWidth }
        if let row = libraryRowWidth {
            return max(50, (row - IslandChrome.capsuleWingTipCenterGap) / 2)
        }
        return 90
    }
    private var totalWidth: CGFloat {
        IslandChrome.wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    private var title: String {
        switch notice.kind {
        case .charging: return L10n.MacBattery.chargingTitle
        case .full: return L10n.MacBattery.fullTitle
        case .low: return L10n.MacBattery.lowTitle
        case .unplugged: return L10n.MacBattery.unplugTitle
        }
    }

    private var isPeninsula: Bool { flushSide != nil }

    static func previewSample(
        kind: MacBatteryNotice.Kind,
        compact: Bool = true,
        flushSide: IslandFlushWingStyle.Side? = nil,
        includeChrome: Bool = true
    ) -> some View {
        let percent: Int
        let threshold: Int
        let detail: String
        switch kind {
        case .charging:
            percent = 78
            threshold = 0
            detail = L10n.MacBattery.chargingDetail
        case .full:
            percent = 100
            threshold = 100
            detail = L10n.MacBattery.fullDetail
        case .low:
            percent = 12
            threshold = 20
            detail = L10n.MacBattery.lowDetail(12, 20)
        case .unplugged:
            percent = 64
            threshold = 0
            detail = L10n.MacBattery.unplugDetail
        }
        let card = MacBatteryNoticeCard(
            notice: MacBatteryNotice(
                id: "preview.mac.\(kind.rawValue)",
                kind: kind,
                percent: percent,
                threshold: threshold,
                detail: detail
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
        guard includeChrome else { return AnyView(card) }
        // 单独上岛 = 展开态大面板：按通知面板边距包壳，不走贴刘海 tip 底距。
        if !compact {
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
            if isPeninsula {
                peninsulaBody
            } else if showsExpandedPanel {
                expandedPanelBody
            } else {
                compactWingBody
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)，\(L10n.Battery.tipPercentBadge(notice.percent))")
    }

    /// 单独满岛走展开态大面板；库卡 / 图鉴样张（`compact`）与双槽走收缩态。
    private var showsExpandedPanel: Bool { !isPeninsula && !compact }

    // MARK: - 展开态大面板（PRODUCT §5.12）

    private var expandedPanelBody: some View {
        let accent = MacBatteryTipPalette.fullIslandAccent(for: notice.kind)
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(expandedTitle)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                Text(expandedSubtitle)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .lineLimit(1)
            }

            Spacer(minLength: 16)

            MacBatteryExpandedGlyph(
                percent: notice.percent,
                accent: accent,
                isCharging: notice.kind == .charging
            )
        }
        .frame(minWidth: IslandChrome.expandedNoticeMinContentWidth)
        .frame(height: IslandChrome.expandedNoticeContentHeight)
    }

    /// 低电用「电量 N%」；其余用状态标题。
    private var expandedTitle: String {
        notice.kind == .low ? L10n.MacBattery.expandedLowTitle(notice.percent) : title
    }

    private var expandedSubtitle: String {
        switch notice.kind {
        case .low: return L10n.MacBattery.expandedLowSubtitle
        case .charging: return L10n.MacBattery.chargingDetail
        case .full: return L10n.MacBattery.fullDetail
        case .unplugged: return L10n.MacBattery.unplugDetail
        }
    }

    // MARK: - 收缩态（翼 tip / 库卡样张）

    /// 左翼白色文字、右翼状态图标（图标颜色随状态），各自在翼内居中。
    private var compactWingBody: some View {
        let accent = MacBatteryTipPalette.fullIslandAccent(for: notice.kind)
        return IslandNotchWingTipRow(
            centerClearWidth: IslandChrome.wingTipCenterClearWidth(
                notchWidth: notchWidth,
                isCapsulePresentation: usesCapsulePresentation
            ),
            height: barHeight
        ) {
            compactTitleText
                .frame(width: wingWidth, alignment: .center)
        } right: {
            MacBatteryClassicGlyph(
                percent: notice.percent,
                style: .fullIsland(kind: notice.kind, accent: accent)
            )
            .frame(width: wingWidth, alignment: .center)
        }
    }

    /// 收缩态文字恒白（色只留给右侧图标）。
    private var compactTitleText: some View {
        Text(expandedTitle)
            .font(.system(size: compact ? 12 : 13, weight: .semibold))
            .foregroundStyle(Color.white)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
    }


    // MARK: - 半岛（原生精雕微舱）

    private var peninsulaBody: some View {
        let colors = MacBatteryTipPalette.peninsulaColors(for: notice.kind)
        // 与满岛收缩态同口径：左白色文字 · 右状态图标（图标颜色随状态）。
        let row = HStack(spacing: 0) {
            compactTitleText
                .layoutPriority(1)
            Spacer(minLength: IslandFlushWingStyle.bareContentSpacerMin)
            MacBatteryClassicGlyph(
                percent: notice.percent,
                style: .peninsula(colors: colors)
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)

        if bareWingContent {
            return AnyView(row.islandBareFlushWingContent(side: flushSide ?? .trailing))
        }
        return AnyView(IslandFlushWingCapsule(side: flushSide ?? .trailing) { row })
    }
}

/// 展开态大电池图标：状态色光晕底 + 经典电量条（插电条内闪电）。
private struct MacBatteryExpandedGlyph: View {
    let percent: Int
    let accent: Color
    let isCharging: Bool

    private let bodyWidth: CGFloat = 40
    private let bodyHeight: CGFloat = 19
    private let inset: CGFloat = 2.5

    private var fillRatio: CGFloat {
        min(max(CGFloat(percent) / 100, 0), 1)
    }

    private var fillWidth: CGFloat {
        let inner = bodyWidth - inset * 2
        guard fillRatio > 0 else { return 0 }
        return max(inner * fillRatio, 4)
    }

    var body: some View {
        HStack(spacing: 2.5) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.black.opacity(0.35))
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(accent.opacity(0.75), lineWidth: 1.5)
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .fill(accent)
                    .frame(width: fillWidth, height: bodyHeight - inset * 2)
                    .padding(.leading, inset)
                if isCharging {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(width: bodyWidth, height: bodyHeight)

            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(accent.opacity(0.75))
                .frame(width: 2.5, height: 7)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(accent.opacity(0.22))
        )
        .accessibilityHidden(true)
    }
}

// MARK: - Palette

enum MacBatteryTipPalette {
    /// 满岛插电 MagSafe 琥珀 `#ff9f0a`
    static let fullCharging = Color(.sRGB, red: 1.0, green: 0.624, blue: 0.039, opacity: 1)
    /// 满岛满电 `#30d158`
    static let fullFull = Color(.sRGB, red: 0.188, green: 0.820, blue: 0.345, opacity: 1)
    /// 满岛低电 `#ff453a`
    static let fullLow = Color(.sRGB, red: 1.0, green: 0.271, blue: 0.227, opacity: 1)

    /// 半岛满电 `#34c759`
    static let peninsulaFull = Color(.sRGB, red: 0.204, green: 0.780, blue: 0.349, opacity: 1)
    /// 半岛低电 `#ff3b30`
    static let peninsulaLow = Color(.sRGB, red: 1.0, green: 0.231, blue: 0.188, opacity: 1)

    /// 插电态满岛/半岛共用琥珀（数字 + 电量条）。
    static let chargingAccent = fullCharging

    static func fullIslandAccent(for kind: MacBatteryNotice.Kind) -> Color {
        switch kind {
        case .charging: return chargingAccent
        case .full: return fullFull
        case .low: return fullLow
        case .unplugged: return Color.white.opacity(0.80)
        }
    }

    struct PeninsulaColors {
        var laptop: Color
        var percent: Color
        var fill: Color
        var border: Color
        var nub: Color
        var boltInside: Bool
    }

    static func peninsulaColors(for kind: MacBatteryNotice.Kind) -> PeninsulaColors {
        switch kind {
        case .charging:
            // 与满岛插电一致：琥珀数字 + 琥珀电量条（条内闪电）。
            return PeninsulaColors(
                laptop: Color.white.opacity(0.80),
                percent: chargingAccent,
                fill: chargingAccent,
                border: chargingAccent.opacity(0.70),
                nub: chargingAccent.opacity(0.70),
                boltInside: true
            )
        case .full:
            return PeninsulaColors(
                laptop: peninsulaFull,
                percent: peninsulaFull,
                fill: peninsulaFull,
                border: peninsulaFull.opacity(0.60),
                nub: peninsulaFull.opacity(0.60),
                boltInside: false
            )
        case .low:
            return PeninsulaColors(
                laptop: peninsulaLow,
                percent: peninsulaLow,
                fill: peninsulaLow,
                border: peninsulaLow.opacity(0.60),
                nub: peninsulaLow.opacity(0.60),
                boltInside: false
            )
        case .unplugged:
            return PeninsulaColors(
                laptop: Color.white.opacity(0.70),
                percent: Color.white.opacity(0.80),
                fill: Color.white.opacity(0.70),
                border: Color.white.opacity(0.25),
                nub: Color.white.opacity(0.25),
                boltInside: false
            )
        }
    }
}

// MARK: - Glyph

private enum MacBatteryGlyphStyle {
    case fullIsland(kind: MacBatteryNotice.Kind, accent: Color)
    case peninsula(colors: MacBatteryTipPalette.PeninsulaColors)

    var fill: Color {
        switch self {
        case .fullIsland(let kind, let accent):
            return kind == .unplugged ? Color.white.opacity(0.70) : accent
        case .peninsula(let colors):
            return colors.fill
        }
    }

    var border: Color {
        switch self {
        case .fullIsland(let kind, let accent):
            switch kind {
            case .charging, .full: return accent.opacity(0.70)
            case .low: return accent.opacity(0.80)
            case .unplugged: return Color.white.opacity(0.30)
            }
        case .peninsula(let colors):
            return colors.border
        }
    }

    var nub: Color {
        switch self {
        case .fullIsland(let kind, let accent):
            return kind == .unplugged ? Color.white.opacity(0.40) : accent.opacity(0.70)
        case .peninsula(let colors):
            return colors.nub
        }
    }

    var boltInside: Bool {
        switch self {
        case .fullIsland(let kind, _):
            return kind == .charging
        case .peninsula(let colors):
            return colors.boltInside
        }
    }
}

/// 经典 HIG 电量条；满岛充电闪电画在条内，半岛闪电在条外另置。
private struct MacBatteryClassicGlyph: View {
    let percent: Int
    let style: MacBatteryGlyphStyle

    private let bodyWidth: CGFloat = 22
    private let bodyHeight: CGFloat = 10.5
    private let inset: CGFloat = 1.5

    private var fillRatio: CGFloat {
        min(max(CGFloat(percent) / 100, 0), 1)
    }

    private var fillWidth: CGFloat {
        let inner = bodyWidth - inset * 2
        guard fillRatio > 0 else { return 0 }
        return max(inner * fillRatio, 2.5)
    }

    var body: some View {
        HStack(spacing: 1.5) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color.black)
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(style.border, lineWidth: 1)
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(style.fill)
                    .frame(width: fillWidth, height: bodyHeight - inset * 2)
                    .padding(.leading, inset)
                if style.boltInside {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(width: bodyWidth, height: bodyHeight)

            RoundedRectangle(cornerRadius: 1, style: .continuous)
                .fill(style.nub)
                .frame(width: 1.5, height: 4)
        }
        .accessibilityHidden(true)
    }
}
