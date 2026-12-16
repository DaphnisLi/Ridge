import SwiftUI

/// 左右翼 flush 胶囊（双槽一侧 / 待命小岛）的尺寸与三态色，对照设计稿。
/// 真岛双槽标准以音乐左翼为准：壳层黑底 + bare 内容三区（外 | 中 | 刘海侧），禁止再套黑胶囊。
enum IslandFlushWingStyle {
    /// 单侧胶囊约宽；对齐真岛 `dualFlushLeftWingWidth`；仅设置样张/独立预览用。
    static let width: CGFloat = 100
    /// 样张/翼内容高：对齐半岛收起壳（典型刘海 32 + `compactPeninsulaHeightExtra`；再略留）。
    static let height: CGFloat = 34
    static let horizontalPadding: CGFloat = 10
    /// 真岛 dual bare：内容外缘内边距 = 壳层统一外边距；贴刘海侧 = 翼 tip 刘海侧间距（2pt）。
    static func bareContentPadding(side: Side) -> (leading: CGFloat, trailing: CGFloat) {
        let outer = IslandChrome.contentHorizontal
        let inner = IslandChrome.wingTipNotchSideGap
        switch side {
        case .leading: return (leading: outer, trailing: inner)
        case .trailing: return (leading: inner, trailing: outer)
        }
    }
    /// 左侧「图标 ↔ 主文案」间距（半岛贴左簇；曾为 4，现 8）。
    static let iconLabelSpacing: CGFloat = 8
    /// 左簇与右侧指示之间的 Spacer 最小间隙。
    static let bareContentSpacerMin: CGFloat = 6
    /// 贴顶直角；外侧下角圆（右翼 outer=右下，左翼 outer=左下）。
    static let outerBottomRadius: CGFloat = 14

    /// 正常 / 信息强调描边与图标（稿 `#adc6ff`；黑底上用，**禁止**当实心胶囊 fill）。
    static let accentInfo = Color(red: 0.678, green: 0.776, blue: 1.0)
    /// 「已连接」等实心/描边胶囊用的饱和蓝（旧 tip `accentBlue`）；勿用浅 `accentInfo` 当 fill。
    static let accentInfoSolid = Color(red: 0.20, green: 0.48, blue: 0.96)
    /// 成功 / 播放（稿 `#72fe88` / secondary-fixed）。
    static let accentSuccess = Color(red: 0.447, green: 0.996, blue: 0.522)
    /// 警告（稿久坐 `#ff9f0a`）。
    static let accentWarning = Color(red: 1.0, green: 0.624, blue: 0.039)
    /// 危险（系统红 `#FF3B30`）。
    static let accentDanger = Color(red: 1.0, green: 0.231, blue: 0.188)
    /// 入会 morph 底（稿 primary-container `#0070eb`）。
    static let joinFill = Color(red: 0.0, green: 0.439, blue: 0.922)

    enum Severity: Equatable {
        case info
        case success
        case warning
        case danger

        var accent: Color {
            switch self {
            case .info: return IslandFlushWingStyle.accentInfo
            case .success: return IslandFlushWingStyle.accentSuccess
            case .warning: return IslandFlushWingStyle.accentWarning
            case .danger: return IslandFlushWingStyle.accentDanger
            }
        }
    }

    /// 右翼：仅右下圆；左翼：仅左下圆。上沿直角贴刘海。
    static func capsuleShape(side: Side) -> UnevenRoundedRectangle {
        switch side {
        case .leading:
            return UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: outerBottomRadius,
                bottomTrailingRadius: 0,
                topTrailingRadius: 0,
                style: .continuous
            )
        case .trailing:
            return UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: outerBottomRadius,
                topTrailingRadius: 0,
                style: .continuous
            )
        }
    }

    enum Side {
        case leading
        case trailing
    }
}

/// 双槽一侧用的 flush 胶囊壳：黑底 + 贴顶直角 + 外侧下圆。
/// 仅设置样张/独立预览用；真岛双槽左右翼不要再套黑壳（岛壳已是黑，再套会叠成下方一条）。
struct IslandFlushWingCapsule<Content: View>: View {
    var side: IslandFlushWingStyle.Side = .trailing
    var width: CGFloat = IslandFlushWingStyle.width
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(.horizontal, IslandFlushWingStyle.horizontalPadding)
            .frame(width: width, height: IslandFlushWingStyle.height)
            .background(
                IslandFlushWingStyle.capsuleShape(side: side)
                    .fill(Color.black)
            )
            .clipShape(IslandFlushWingStyle.capsuleShape(side: side))
    }
}

/// 真岛双槽 bare 内容：铺满翼槽；外缘 = 壳层统一外边距，贴刘海侧 = 刘海侧间距（2pt）。
/// 双槽 bare 内容排布：有刘海 → 贴刘海侧（2pt），未填满翼宽时余量留到外缘；
/// 胶囊（无刘海）→ 每颗胶囊内居中。
private struct IslandBareFlushWingContentModifier: ViewModifier {
    let side: IslandFlushWingStyle.Side
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation

    func body(content: Content) -> some View {
        let insets = IslandFlushWingStyle.bareContentPadding(side: side)
        let alignment: Alignment = usesCapsulePresentation
            ? .center
            : (side == .leading ? .trailing : .leading)
        content
            .padding(.leading, insets.leading)
            .padding(.trailing, insets.trailing)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
    }
}

extension View {
    func islandBareFlushWingContent(side: IslandFlushWingStyle.Side) -> some View {
        modifier(IslandBareFlushWingContentModifier(side: side))
    }
}

/// 满岛翼 tip：左内容 | 刘海中空 | 右内容。
/// 两侧内容按**固有宽**贴刘海排布，刘海两侧各留 `IslandChrome.wingTipNotchSideGap`（2pt）；
/// 整行宽由内容决定（`IslandBody.fixedSize` 上报），不再由固定 wingWidth 反推。
/// 胶囊态（`centerClearWidth == 0`）：左右内容并成一颗，中缝留 `capsuleWingTipCenterGap`。
struct IslandNotchWingTipRow<Left: View, Right: View>: View {
    var centerClearWidth: CGFloat
    var height: CGFloat
    @ViewBuilder var left: () -> Left
    @ViewBuilder var right: () -> Right

    @Environment(\.islandLibraryRowWidth) private var libraryRowWidth

    private var hasCenter: Bool { centerClearWidth > 0.5 }

    private var sideGap: CGFloat {
        hasCenter ? IslandChrome.wingTipNotchSideGap : IslandChrome.capsuleWingTipCenterGap
    }

    @ViewBuilder
    private var centerSpacer: some View {
        if hasCenter {
            Color.clear
                .frame(width: sideGap, height: height)
                .layoutPriority(1)
                .accessibilityHidden(true)
            if libraryRowWidth != nil {
                // 库卡预览：行宽固定，中空吃掉余量（内容仍贴两侧）。
                Color.clear
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            } else {
                Color.clear
                    .frame(width: centerClearWidth, height: height)
                    .accessibilityHidden(true)
            }
            Color.clear
                .frame(width: sideGap, height: height)
                .layoutPriority(1)
                .accessibilityHidden(true)
        } else {
            // 胶囊态：只留一道中缝；库卡预览让中间吃掉余量（内容仍贴两侧）。
            Color.clear
                .frame(width: sideGap, height: height)
                .layoutPriority(1)
                .accessibilityHidden(true)
            if libraryRowWidth != nil {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            left()
                .fixedSize(horizontal: true, vertical: false)
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(key: IslandWingLeftWidthKey.self, value: geo.size.width)
                    }
                )
            centerSpacer
            right()
                .fixedSize(horizontal: true, vertical: false)
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(key: IslandWingRightWidthKey.self, value: geo.size.width)
                    }
                )
        }
        .frame(width: libraryRowWidth, height: height)
        .clipped()
    }
}

/// 文案固有宽（与 SwiftUI `Text` 同一字体口径），供贴内容布局在首帧前算准翼宽。
enum IslandTextMetrics {
    static func width(
        of text: String,
        fontSize: CGFloat,
        weight: Font.Weight = .semibold,
        design: Font.Design = .default,
        monospacedDigit: Bool = false
    ) -> CGFloat {
        guard !text.isEmpty else { return 0 }
        let nsWeight: NSFont.Weight = {
            switch weight {
            case .ultraLight: return .ultraLight
            case .thin: return .thin
            case .light: return .light
            case .regular: return .regular
            case .medium: return .medium
            case .semibold: return .semibold
            case .bold: return .bold
            case .heavy: return .heavy
            case .black: return .black
            default: return .semibold
            }
        }()
        var font: NSFont
        switch design {
        case .monospaced where monospacedDigit:
            font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: nsWeight)
        case .monospaced:
            font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: nsWeight)
        case .rounded:
            let base = NSFont.systemFont(ofSize: fontSize, weight: nsWeight)
            if let descriptor = base.fontDescriptor.withDesign(.rounded) {
                font = NSFont(descriptor: descriptor, size: fontSize) ?? base
            } else {
                font = base
            }
        default:
            font = NSFont.systemFont(ofSize: fontSize, weight: nsWeight)
        }
        let width = (text as NSString).size(withAttributes: [.font: font]).width
        return ceil(width * 2) / 2
    }

    /// 贴内容可视宽：不超过 `cap`，超长交给轮播。
    static func hugWidth(
        _ text: String,
        fontSize: CGFloat,
        weight: Font.Weight = .semibold,
        design: Font.Design = .default,
        cap: CGFloat
    ) -> CGFloat {
        min(width(of: text, fontSize: fontSize, weight: weight, design: design), cap)
    }
}

/// 双槽贴刘海：左翼 | 刘海空隙 | 右翼；高=刘海。左右不必等宽。
/// **禁止**用 GeometryReader：IslandBody 包了 `.fixedSize`，GeoReader 理想宽≈0 → 只剩黑底空条。
struct IslandDualNotchWingRow<Left: View, Right: View>: View {
    var previewNotchWidth: CGFloat = 110
    /// 右侧是「已复制」Ø32：右槽仅圆岛宽，勿再留对称黑翼。
    var rightIsOrb: Bool = false
    /// 左 flush 翼内容宽；进程结束 tip 可传紧凑宽。
    var wingWidth: CGFloat = IslandChrome.dualFlushLeftWingWidth
    /// 右 flush 翼内容宽；nil = 与左翼同宽。悬停展开（出按钮）时由调用方传加宽值。
    var trailingWingWidth: CGFloat? = nil
    @ViewBuilder var left: () -> Left
    @ViewBuilder var right: () -> Right

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation

    private var notchWidth: CGFloat {
        envNotchWidth > 40 ? envNotchWidth : previewNotchWidth
    }

    private var panelSize: CGSize {
        IslandChrome.preparedDualFlushPanelSize(
            notchWidth: notchWidth,
            notchHeight: envNotchHeight > 1 ? envNotchHeight : IslandFlushWingStyle.height,
            rightIsOrb: rightIsOrb,
            wingWidth: wingWidth,
            trailingWingWidth: trailingWingWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    var body: some View {
        let total = panelSize.width
        let height = panelSize.height
        let center = IslandCapsulePresentation.dualFlushCenterWidth(
            isCapsulePresentation: usesCapsulePresentation,
            hardwareOrSyntheticNotchWidth: notchWidth,
            rightIsOrb: rightIsOrb
        )
        let notchSlot = min(max(center, 1), total * 0.72)
        // 内置：翼黑底伸进刘海 underlap。外接胶囊：中缝已是 dualWingCenterGap，禁止再 underlap。
        let leftUnderlap: CGFloat = {
            if usesCapsulePresentation { return 0 }
            return rightIsOrb
                ? min(IslandChrome.dualFlushNotchUnderlap, max(0, notchSlot - 8))
                : min(IslandChrome.dualFlushNotchUnderlap, max(0, (notchSlot - 4) / 2))
        }()
        let rightUnderlap: CGFloat = (rightIsOrb || usesCapsulePresentation) ? 0 : leftUnderlap
        // 左右 flush 翼默认同宽；悬停展开时某侧可加宽；仅「已复制」右槽收成 Ø32。
        let leftContentW = wingWidth
        let rightW: CGFloat = rightIsOrb
            ? IslandChrome.notchRightOrbDiameter
            : (trailingWingWidth ?? wingWidth)
        // 内置：圆岛贴刘海外缘 + notchRightOrbGap。外接：中缝已由 dualWingCenterGap 承担，勿再叠 gap。
        let gap: CGFloat = {
            guard rightIsOrb else { return 0 }
            if usesCapsulePresentation { return 0 }
            return IslandChrome.notchRightOrbGap
        }()
        // 双槽内容占满整翼宽（下载底缘进度须铺满半岛；文案/图标靠各翼 bare padding 离刘海。
        // 满岛翼 tip 仍用 IslandNotchWingTipRow 钉死 1pt，勿与双槽混用）。
        return HStack(spacing: 0) {
            left()
                .frame(width: leftContentW, height: height, alignment: .center)
                .clipped()
            if leftUnderlap > 0 {
                Color.clear
                    .frame(width: leftUnderlap, height: height)
                    .accessibilityHidden(true)
            }
            Color.clear
                .frame(width: max(0, notchSlot - leftUnderlap - rightUnderlap), height: height)
                .accessibilityHidden(true)
            if rightUnderlap > 0 {
                Color.clear
                    .frame(width: rightUnderlap, height: height)
                    .accessibilityHidden(true)
            }
            if gap > 0 {
                Color.clear
                    .frame(width: gap, height: height)
                    .accessibilityHidden(true)
            }
            Group {
                if rightIsOrb {
                    // 圆岛禁止 .clipped()：外框 clip 曾把 Ø32 切成异形黑块。
                    right()
                        .frame(width: rightW, height: height, alignment: .center)
                } else {
                    right()
                        .frame(width: rightW, height: height, alignment: .center)
                        .clipped()
                }
            }
        }
        .frame(width: total, height: height)
        // 中缝 / 翼宽变化跟壳层 morph 弹簧（父级已挂 signature；此处钉中空便于单测路径日志）。
        .onAppear {
            AppLog.warn("Island", "双槽贴刘海内容已布局", [
                "panelW": Int(total),
                "panelH": Int(height),
                "center": Int(notchSlot),
                "leftContent": Int(leftContentW),
                "leftUnderlap": Int(leftUnderlap),
                "rightW": Int(rightW),
                "capsule": usesCapsulePresentation,
                "orb": rightIsOrb
            ])
        }
    }
}
