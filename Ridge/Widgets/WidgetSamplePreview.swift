import AppKit
import SwiftUI

// MARK: - 统一岛预览舞台（灰底 + 可选多形态 Tab）

/// 设置页黑岛预览宽度令牌（**仅预览**，不改真岛几何）。
enum SettingsIslandPreviewWidth {
    /// 详情 tip 舞台目标宽（配置页里边；勿与库卡混用）。
    static let tip: CGFloat = 360
    /// 库卡统一内边距（灰舞台 10 + 内容 10，上下同值，四边一致）。
    static let libraryInset: CGFloat = 10
    /// 库卡面板类样张内容高：灰舞台 106 减去上下各 10 的内边距，禁止再超出被裁切。
    static let libraryPanelHeight: CGFloat = 86
    /// **仅库卡**黑岛同比目标宽；详情页不套此缩放。
    static let library: CGFloat = LockedInvariants.Preview.libraryWidth
    /// 库卡 tip / 待命样张内容高（会议 tip compact `barHeight`）。
    static let tipBarHeight: CGFloat = LockedInvariants.Preview.tipBarHeight
    /// 库卡 tip / 待命样张 minHeight。
    static let tipPreviewMinHeight: CGFloat = LockedInvariants.Preview.tipPreviewMinHeight
    /// 详情 tip 样张 minHeight。
    static let tipDetailMinHeight: CGFloat = 34
    /// 详情 tip 灰舞台 minHeight。
    static let tipStageMinHeight: CGFloat = 88
    /// 详情：媒体 / 番茄待命舞台宽。
    static let standby: CGFloat = 380
    /// 详情：媒体 / 番茄展开面板舞台宽。
    static let expanded: CGFloat = 380

    /// 库卡黑岛同比缩放到 `library`（290）；固有宽为 0 时不缩放。详情页勿调用。
    static func libraryScale(nativeWidth: CGFloat) -> CGFloat {
        guard nativeWidth > 0 else { return 1 }
        return library / nativeWidth
    }

    /// 库卡黑岛**显示宽**：`library`（290）收 30% → 203。**只收宽，高度不变**。
    static let libraryPreviewWidth: CGFloat = 203

    /// 库卡翼行内容宽 = 黑岛显示宽 − 岛内左右留白（203 − 10×2）；chrome 按此定宽。
    static let libraryPreviewContentWidth: CGFloat = libraryPreviewWidth - libraryInset * 2

    /// 库卡翼宽（会议 / 外设 / 本机电 / 网络 / 专注 / 久坐 / 截屏等）；真岛另用自己的锁值。
    static let libraryPreviewWingWidth: CGFloat = 90

    /// 库卡翼行中空 = 内容宽 − 两翼（90 翼时为 3）。
    /// `IslandChrome.wingTipCenterClearWidth` 对非胶囊有 110 下限，库卡必须绕开它，
    /// 否则 90×2+110 又回到 290，收宽失效。
    static func libraryPreviewCenterClear(wingWidth: CGFloat = libraryPreviewWingWidth) -> CGFloat {
        max(0, libraryPreviewContentWidth - wingWidth * 2)
    }

    /// 库卡黑岛缩到 `libraryPreviewWidth`（203）；库卡翼行已按 203 原生排布，通常为 1。
    /// 固有宽为 0 时不缩放。详情页勿调用。
    static func libraryPreviewScale(nativeWidth: CGFloat) -> CGFloat {
        guard nativeWidth > 0 else { return 1 }
        return libraryPreviewWidth / nativeWidth
    }
}

/// **仅库卡**：黑岛同比缩到 `libraryPreviewWidth`（203），灰舞台不缩。「已复制」勿用。
private struct LibraryIslandPreviewScaleModifier: ViewModifier {
    var maxWidth: CGFloat = SettingsIslandPreviewWidth.libraryPreviewWidth
    @State private var nativeSize: CGSize = .zero

    func body(content: Content) -> some View {
        let scale = SettingsIslandPreviewWidth.libraryPreviewScale(nativeWidth: nativeSize.width)
        content
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: LibraryIslandNativeSizeKey.self,
                        value: proxy.size
                    )
                }
            )
            .onPreferenceChange(LibraryIslandNativeSizeKey.self) { nativeSize = $0 }
            .scaleEffect(scale, anchor: .center)
            .frame(
                width: nativeSize.width > 0 ? nativeSize.width * scale : nil,
                height: nativeSize.height > 0 ? nativeSize.height * scale : nil
            )
    }
}

/// 可选套用库卡 203 缩放（关掉则原样，给「已复制」圆岛用）。
private struct OptionalLibraryIslandPreviewScale: ViewModifier {
    var enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.modifier(LibraryIslandPreviewScaleModifier())
        } else {
            content
        }
    }
}

private struct LibraryIslandNativeSizeKey: PreferenceKey {
    static var defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next.width > 0 { value = next }
    }
}

/// 设置页岛预览的一种形态；多于 1 个时才显示上方选择题。
struct SettingsIslandStageOption: Identifiable, Hashable {
    let id: String
    var title: String
    var badge: String
    var symbol: String
    var tint: Color
    /// 岛最大宽度；`nil` 表示不设上限。
    var maxIslandWidth: CGFloat? = nil
    /// `true`：黑岛贴合内容宽（展开态）；`false`：拉到 `maxIslandWidth` / 舞台宽（待命等）。
    var hugsContent: Bool = false
    /// `nil`：跟 `IslandSettings.bottomCornerRadius`（与真岛左下/右下一致）；圆岛等再显式传入。
    var bottomRadius: CGFloat? = nil
    /// 岛预览外形：设置样张默认胶囊（真岛有刘海仍为 panel）。
    var outlineStyle: IslandOutlineStyle = .capsule
    var minStageHeight: CGFloat = 148
    /// 传给 `WidgetIslandPreviewShell`：紧凑样张去掉重阴影。
    var compactShell: Bool = false
    /// 内容已自绘不透明岛底（电量等），壳层不再叠 `IslandOpaqueFillView`。
    var contentProvidesOpaqueShell: Bool = false
}

/// 设置页统一岛预览舞台：灰底仿真台 + 黑岛；多形态时显示选择题，仅一种时隐藏。
struct SettingsIslandStage<Content: View>: View {
    var title: String? = nil
    var options: [SettingsIslandStageOption]
    @Binding var selection: String
    @ViewBuilder var content: (SettingsIslandStageOption) -> Content

    private var selectedOption: SettingsIslandStageOption {
        options.first(where: { $0.id == selection }) ?? options[0]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title, !title.isEmpty {
                HStack(spacing: 8) {
                    Circle()
                        .fill(SettingsChrome.secondary)
                        .frame(width: 10, height: 10)
                    Text(title)
                        .font(SettingsChrome.Font.sectionTitle)
                        .foregroundStyle(SettingsChrome.onSurface)
                    Spacer(minLength: 0)
                }
            }

            if options.count > 1 {
                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible(), spacing: 8),
                        count: min(options.count, 5)
                    ),
                    spacing: 8
                ) {
                    ForEach(options) { option in
                        stageTab(option)
                    }
                }
            }

            stageCanvas
        }
        .padding(SettingsChrome.Spacing.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: SettingsChrome.Radius.bento, style: .continuous)
                .fill(SettingsChrome.surfaceContainerLow)
        )
    }

    private var stageCanvas: some View {
        let option = selectedOption
        let island = WidgetIslandPreviewShell(
            compact: option.compactShell,
            bottomRadius: option.bottomRadius,
            outlineStyle: option.outlineStyle,
            hugsContent: option.hugsContent,
            contentProvidesOpaqueShell: option.contentProvidesOpaqueShell
        ) {
            content(option)
        }
        // 固定预览宽：用 width 而非仅 maxWidth，避免 hugs 关掉后仍随内容忽宽忽窄。
        // 详情舞台不缩到 library；库卡缩放只走 `WidgetSamplePreview.island`。
        .modifier(SettingsIslandPreviewWidthClamp(maxIslandWidth: option.maxIslandWidth, hugsContent: option.hugsContent))

        return Group {
            if option.hugsContent {
                // 贴顶贴合内容：矮 tip 若垂直居中会在舞台里上下空一大截，看起来边距乱。
                island
                    .fixedSize(horizontal: true, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: option.minStageHeight, alignment: .top)
            } else {
                // minStageHeight 只抬灰舞台，禁止作用在黑岛本身（否则番茄预览虚高）。
                island
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .top)
                    .frame(maxWidth: .infinity, minHeight: option.minStageHeight, alignment: .top)
            }
        }
        .allowsHitTesting(false)
    }

    private func stageTab(_ option: SettingsIslandStageOption) -> some View {
        let selected = selection == option.id
        return Button {
            selection = option.id
        } label: {
            HStack(spacing: 6) {
                Image(systemName: option.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(option.tint)
                Text(option.title)
                    .font(SettingsChrome.Font.chip)
                    .foregroundStyle(selected ? SettingsChrome.onSurface : SettingsChrome.onSurfaceVariant)
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text(option.badge)
                    .font(SettingsChrome.Font.monoCaption)
                    .foregroundStyle(selected ? option.tint : SettingsChrome.outline)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? SettingsChrome.cardBackground : SettingsChrome.surfaceContainer)
                    .shadow(color: selected ? .black.opacity(0.06) : .clear, radius: 3, y: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// 预览黑岛宽度钳制：非 hugs 时落到固定宽，保证 tip / 媒体 / 番茄舞台一致。
private struct SettingsIslandPreviewWidthClamp: ViewModifier {
    var maxIslandWidth: CGFloat?
    var hugsContent: Bool

    func body(content: Content) -> some View {
        if let maxIslandWidth, !hugsContent {
            content.frame(width: maxIslandWidth)
        } else if let maxIslandWidth {
            content.frame(maxWidth: maxIslandWidth)
        } else {
            content
        }
    }
}

extension SettingsIslandStage {
    /// 单形态便捷：不展示选择题。
    init(
        title: String? = nil,
        compact: Bool = false,
        maxIslandWidth: CGFloat? = nil,
        hugsContent: Bool = false,
        outlineStyle: IslandOutlineStyle = .capsule,
        minStageHeight: CGFloat? = nil,
        contentProvidesOpaqueShell: Bool = false,
        @ViewBuilder content: @escaping () -> Content
    ) {
        let option = SettingsIslandStageOption(
            id: "default",
            title: "",
            badge: "",
            symbol: "",
            tint: .clear,
            maxIslandWidth: maxIslandWidth,
            hugsContent: hugsContent,
            // 圆角跟设置，勿写死 16/26。
            bottomRadius: nil,
            outlineStyle: outlineStyle,
            minStageHeight: minStageHeight
                ?? (compact ? SettingsIslandPreviewWidth.tipStageMinHeight : 168),
            compactShell: compact,
            contentProvidesOpaqueShell: contentProvidesOpaqueShell
        )
        self.title = title
        self.options = [option]
        self._selection = .constant(option.id)
        self.content = { _ in content() }
    }
}

/// 设置页「岛预览」外包：灰底舞台 + 假数据岛（单形态，无选择题）。**详情页不缩到库卡 290。**
struct SettingsIslandPreviewCard: View {
    let widgetID: WidgetID
    var compact: Bool = false
    var title: String? = nil

    var body: some View {
        SettingsIslandStage(
            title: title,
            compact: compact,
            // 详情：控制台用真岛 preferred 宽；其余 hugs / 固有宽，不套 library 缩放。
            maxIslandWidth: WidgetSamplePreview.detailIslandWidth(for: widgetID),
            hugsContent: WidgetSamplePreview.hugsIslandContent(for: widgetID),
            outlineStyle: WidgetSamplePreview.outlineStyle(for: widgetID),
            minStageHeight: compact
                ? SettingsIslandPreviewWidth.tipStageMinHeight
                : 168,
            contentProvidesOpaqueShell: WidgetSamplePreview.contentProvidesOpaqueShell(for: widgetID)
        ) {
            WidgetSamplePreview.content(for: widgetID, compact: compact)
        }
    }
}

/// 设置页岛预览壳：默认胶囊（四角 continuous）。新预览请调 `WidgetSamplePreview.island` / `SettingsIslandStage`。
/// 底色用主题 `palette.fill`（经典黑 = sRGB 纯黑）。
/// 设置窗是不透明的：若用真岛 `IslandOpaqueFillView`+device 黑，会被抬成炭灰，和「正在播放」等预览对不齐。
struct WidgetIslandPreviewShell<Content: View>: View {
    @ObservedObject private var settings = IslandSettings.shared
    var compact: Bool = false
    var bottomRadius: CGFloat? = nil
    var outlineStyle: IslandOutlineStyle = .capsule
    /// `true` 时黑岛随内容固有宽度，不横向拉满。
    var hugsContent: Bool = false
    /// 内容已自带岛底与外形（如 `BatteryDeckIslandPreview`），壳层不再叠填充。
    var contentProvidesOpaqueShell: Bool = false
    @ViewBuilder var content: () -> Content

    private var radius: CGFloat {
        if outlineStyle == .circle {
            return bottomRadius ?? (IslandChrome.notchRightOrbDiameter / 2)
        }
        let base = bottomRadius ?? CGFloat(settings.bottomCornerRadius)
        // 胶囊样张跟设置曲率，并套真机胶囊下限；短条由半高钳成两端半圆。
        if outlineStyle == .capsule {
            return max(base, IslandCapsulePresentation.cornerRadiusFloor)
        }
        return base
    }

    var body: some View {
        let shape = IslandOutlineShape(style: outlineStyle, bottomRadius: radius)
        let fill = settings.theme.palette.fill
        // 库卡 compact：去掉阴影，滚动时少做一层离屏模糊合成。
        Group {
            if hugsContent {
                content()
                    .fixedSize(horizontal: true, vertical: true)
            } else {
                // 固定预览宽时只拉横向；高度仍贴内容，避免番茄黑岛被 minStageHeight 撑高。
                content()
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }
        }
        .environment(\.islandPalette, settings.theme.palette)
        .background {
            if !contentProvidesOpaqueShell {
                shape.fill(fill)
            }
        }
        .clipShape(shape)
        .overlay {
            if !contentProvidesOpaqueShell {
                shape.stroke(Color.white.opacity(0.10), lineWidth: 1)
            }
        }
        .shadow(
            color: compact ? .clear : .black.opacity(0.28),
            radius: compact ? 0 : 18,
            y: compact ? 0 : 8
        )
        // 真岛 window/hosting 强制 darkAqua；设置窗浅色下锁深色，白字与卡片灰底才与真岛一致。
        .preferredColorScheme(.dark)
        .animation(.easeOut(duration: 0.15), value: settings.bottomCornerRadius)
    }
}

/// 设置页小组件预览的**唯一入口**（假数据）。库卡 `compact: true`，详情页 `compact: false`。
/// 新 widget：在 `content(for:compact:)` 加 case，调用方只调 `island(for:compact:)`。
@MainActor
enum WidgetSamplePreview {
    /// 库卡预览：壳 + 假数据；黑岛按 203 宽原生排布（缩放通常为 1），灰舞台不缩；「已复制」除外。
    @ViewBuilder
    static func island(for id: WidgetID, compact: Bool) -> some View {
        let fixedWidth = libraryIslandWidth(for: id)
        let hugs = fixedWidth == nil && hugsIslandContent(for: id)
        WidgetIslandPreviewShell(
            compact: compact,
            outlineStyle: outlineStyle(for: id),
            hugsContent: hugs,
            contentProvidesOpaqueShell: contentProvidesOpaqueShell(for: id)
        ) {
            content(for: id, compact: compact)
        }
        .modifier(SettingsIslandPreviewWidthClamp(maxIslandWidth: fixedWidth, hugsContent: hugs))
        .modifier(OptionalLibraryIslandPreviewScale(enabled: scalesBlackIslandToLibraryWidth(for: id)))
    }

    /// 库卡才套 203 缩放；「已复制」圆岛除外。详情页勿用此开关。
    static func scalesBlackIslandToLibraryWidth(for id: WidgetID) -> Bool {
        id != LockedInvariants.CopiedNotice.widgetID
    }

    /// 库卡排版宽：控制台满宽后再缩到 203；tip/媒体/番茄待命 hugs。
    static func libraryIslandWidth(for id: WidgetID) -> CGFloat? {
        switch id {
        case "system.controlDeck.volume",
             "system.controlDeck.shelf":
            return NotchGeometry.controlDeckPreferredWidth
        default:
            return nil
        }
    }

    /// 详情页黑岛宽：控制台用 preferred；其余 `nil`（hugs / 固有）。
    static func detailIslandWidth(for id: WidgetID) -> CGFloat? {
        libraryIslandWidth(for: id)
    }

    /// **仅库卡**待命小岛：203（= 183 翼行 + 左右各 10）宽、34 高的 chrome。
    /// 左右/上下固定 `libraryInset` / `compactTipBottom/2`，岛内各卡不得再自加横向边距。
    @ViewBuilder
    static func meetingMatchedCompactChrome<Content: View>(
        minHeight: CGFloat = SettingsIslandPreviewWidth.tipPreviewMinHeight,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            // 翼行按库卡内容宽重排中空（只收宽，不改字号与高度）。
            .environment(
                \.islandLibraryRowWidth,
                SettingsIslandPreviewWidth.libraryPreviewContentWidth
            )
            .frame(
                width: SettingsIslandPreviewWidth.libraryPreviewContentWidth,
                height: SettingsIslandPreviewWidth.tipBarHeight
            )
            .padding(.horizontal, SettingsIslandPreviewWidth.libraryInset)
            // 上下对称（原只加下边距，库卡看着「下边距比上边距大」）。
            .padding(.vertical, IslandChrome.compactTipBottom / 2)
            .frame(minHeight: minHeight)
    }

    /// tip 详情 / 库卡必须 hugs：翼宽与 `IslandChrome` 边距是定值，拉满会左右空一大截。
    static var tipPreviewHugsContent: Bool { LockedInvariants.Preview.tipPreviewHugsContent }

    /// 电量等预览自带不透明岛底，避免壳层再叠一层发暗。
    static func contentProvidesOpaqueShell(for id: WidgetID) -> Bool {
        id == "system.controlDeck.battery"
    }

    /// 库卡 / 详情预览：默认胶囊；「已复制」为刘海右侧正圆微岛。
    static func outlineStyle(for id: WidgetID) -> IslandOutlineStyle {
        LockedInvariants.Preview.outlineIsCircle(widgetID: id) ? .circle : .capsule
    }

    /// 窄内容贴合固有宽；媒体/番茄待命与 tip 同 hugs（会议同款 chrome）。
    static func hugsIslandContent(for id: WidgetID) -> Bool {
        if libraryIslandWidth(for: id) != nil { return false }
        switch id {
        case "builtin.stocks",
             "builtin.copiedNotice",
             "system.controlDeck.battery",
             "builtin.meeting",
             "builtin.media",
             "builtin.focusTimer",
             "builtin.aiUsage",
             "builtin.moveReminder",
             "builtin.colorPick",
             "builtin.ocrSelect",
             "builtin.screenshot",
             "builtin.screenRecord",
             "builtin.peripheralTip",
             "builtin.peripheralTip.low",
             "builtin.peripheralTip.full",
             "builtin.peripheralTip.connect",
             "builtin.macBatteryTip",
             "builtin.macBatteryTip.charging",
             "builtin.macBatteryTip.low",
             "builtin.macBatteryTip.full",
             "builtin.macBatteryTip.unplugged",
             "builtin.networkLinkTip",
             "builtin.networkLinkTip.wifiConnected",
             "builtin.networkLinkTip.wiredConnected",
             "builtin.networkLinkTip.vpnConnected",
             "builtin.networkLinkTip.wifiDisconnected",
             "builtin.networkLinkTip.vpnDisconnected",
             "builtin.systemFocusTip",
             "builtin.systemFocusTip.onUntil",
             "builtin.systemFocusTip.onOpened",
             "builtin.systemFocusTip.on",
             "builtin.systemFocusTip.off",
             "builtin.downloadComplete":
            return true
        default:
            return false
        }
    }

    @ViewBuilder
    static func content(for id: WidgetID, compact: Bool) -> some View {
        switch id {
        case "builtin.meeting":
            meetingSample(compact: compact)
        case "builtin.media":
            mediaSample(compact: compact)
        case "builtin.focusTimer":
            focusTimerSample(compact: compact)
        case "builtin.aiUsage":
            aiUsageSample(compact: compact)
        case "builtin.moveReminder":
            moveReminderSample(compact: compact)
        case "builtin.worldClock":
            worldClockSample(compact: compact)
        case "builtin.stocks":
            stocksSample(compact: compact)
        case "builtin.colorPick":
            colorPickSample(compact: compact)
        case "builtin.ocrSelect":
            ocrSelectSample(compact: compact)
        case "builtin.screenshot":
            screenshotSample(compact: compact)
        case "builtin.screenRecord":
            screenRecordSample(compact: compact)
        case "builtin.peripheralTip", "builtin.peripheralTip.connect":
            // 库卡默认展示「接入」样张（与设置页 Tab 顺序首位一致）。
            peripheralTipSample(style: .connect, compact: compact)
        case "builtin.peripheralTip.full":
            peripheralTipSample(style: .full, compact: compact)
        case "builtin.peripheralTip.low":
            peripheralTipSample(style: .low, compact: compact)
        case "builtin.macBatteryTip", "builtin.macBatteryTip.charging":
            macBatteryTipSample(kind: .charging, compact: compact)
        case "builtin.macBatteryTip.full":
            macBatteryTipSample(kind: .full, compact: compact)
        case "builtin.macBatteryTip.low":
            macBatteryTipSample(kind: .low, compact: compact)
        case "builtin.macBatteryTip.unplugged":
            macBatteryTipSample(kind: .unplugged, compact: compact)
        case "builtin.networkLinkTip", "builtin.networkLinkTip.wifiConnected":
            networkLinkTipSample(kind: .wifiConnected, compact: compact)
        case "builtin.networkLinkTip.wiredConnected":
            networkLinkTipSample(kind: .wiredConnected, compact: compact)
        case "builtin.networkLinkTip.vpnConnected":
            networkLinkTipSample(kind: .vpnConnected, compact: compact)
        case "builtin.networkLinkTip.wifiDisconnected":
            networkLinkTipSample(kind: .wifiDisconnected, compact: compact)
        case "builtin.networkLinkTip.vpnDisconnected":
            networkLinkTipSample(kind: .vpnDisconnected, compact: compact)
        case "builtin.systemFocusTip", "builtin.systemFocusTip.onUntil", "builtin.systemFocusTip.on":
            systemFocusTipSample(preview: .onUntil, compact: compact)
        case "builtin.systemFocusTip.onOpened":
            systemFocusTipSample(preview: .onOpened, compact: compact)
        case "builtin.systemFocusTip.off":
            systemFocusTipSample(preview: .off, compact: compact)
        case "builtin.downloadComplete":
            downloadCompleteSample(compact: compact)
        case "builtin.copiedNotice":
            copiedNoticeSample(compact: compact)
        case "system.controlDeck.battery":
            batterySample(compact: compact)
        case "system.controlDeck.volume":
            volumeSample(compact: compact)
        case "system.controlDeck.shelf":
            shelfSample(compact: compact)
        default:
            genericSample(
                title: WidgetRegistry.shared.manifest(for: id)?.displayName ?? id,
                symbol: "rectangle.3.group",
                compact: compact
            )
        }
    }

    @ViewBuilder
    private static func meetingSample(compact: Bool) -> some View {
        if compact {
            // 库卡：203×34 与媒体/专注待命对齐。
            meetingMatchedCompactChrome {
                MeetingIslandCardView.previewSample(urgency: .relaxed, compact: true)
            }
        } else {
            // 详情：保持 tip 固有宽 + chrome，不缩到库卡 290。
            MeetingIslandCardView.previewSample(urgency: .relaxed, compact: true)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: SettingsIslandPreviewWidth.tipDetailMinHeight)
        }
    }

    @ViewBuilder
    private static func mediaSample(compact: Bool) -> some View {
        // 库卡待命与会议 tip 同黑岛外框；详情展开态仍走 MediaWidgetConfigSection。
        if compact {
            meetingMatchedCompactChrome {
                MediaCompactStandbyView.previewSample(animatedEqualizer: false)
            }
        } else {
            // 详情展开走 MediaWidgetConfigSection；兜底同 MediaPreviewChrome（顶可见 inset）。
            MediaIslandCardView.previewSample()
                .padding(.horizontal, MediaPreviewChrome.expandedHorizontal)
                .padding(.top, MediaPreviewChrome.expandedTop)
                .padding(.bottom, MediaPreviewChrome.expandedBottom)
        }
    }

    @ViewBuilder
    private static func focusTimerSample(compact _: Bool) -> some View {
        // 计时中仅待命胶囊；库卡 / 详情同壳。
        meetingMatchedCompactChrome {
            FocusTimerIslandCardView.previewSample(phase: .running, compact: true)
        }
    }

    @ViewBuilder
    private static func aiUsageSample(compact: Bool) -> some View {
        if compact {
            // 库卡：与会议 / 媒体 / 外设同一 203×34 外框；中空吃满内容宽：图标贴左翼、圆环贴右翼。
            meetingMatchedCompactChrome {
                AIUsageIslandCardView.previewSample(
                    stage: .warning,
                    compact: true,
                    previewNotchWidth: SettingsIslandPreviewWidth.libraryPreviewContentWidth
                        - AIUsageIslandCardView.liveWingWidth * 2
                )
            }
        } else {
            // 详情：保持原生翼布局，只补左右/底。
            AIUsageIslandCardView.previewSample(stage: .warning, compact: true)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: 34)
        }
    }

    @ViewBuilder
    private static func moveReminderSample(compact: Bool) -> some View {
        let settings = MoveReminderSettings.shared
        // 库卡：与会议 tip 同 203×34 chrome，避免窄翼 tip 同比放大后黑岛虚高。
        if compact {
            meetingMatchedCompactChrome {
                MoveReminderNoticeCard.previewSample(
                    activeMinutes: settings.activeTriggerMinutes,
                    restMinutes: settings.suggestedRestMinutes,
                    compact: true
                )
            }
        } else {
            MoveReminderNoticeCard.previewSample(
                activeMinutes: settings.activeTriggerMinutes,
                restMinutes: settings.suggestedRestMinutes,
                compact: true
            )
            .padding(.horizontal, IslandChrome.contentHorizontal)
            .padding(.bottom, IslandChrome.compactTipBottom)
            .frame(minHeight: SettingsIslandPreviewWidth.tipDetailMinHeight)
        }
    }

    private static func worldClockSample(compact: Bool) -> some View {
        WorldClockIslandView.previewSample()
            .padding(.horizontal, compact ? SettingsIslandPreviewWidth.libraryInset : IslandChrome.contentHorizontal)
            .padding(.vertical, compact ? SettingsIslandPreviewWidth.libraryInset : 10)
            .frame(maxWidth: compact ? .infinity : 560)
    }

    @ViewBuilder
    private static func colorPickSample(compact: Bool) -> some View {
        // 库卡：与会议 tip 同 203×34 chrome，边距/尺寸全卡一致。
        if compact {
            meetingMatchedCompactChrome { ColorPickTipIslandView(compact: true) }
        } else {
            ColorPickTipIslandView(compact: true)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: SettingsIslandPreviewWidth.tipDetailMinHeight)
        }
    }

    @ViewBuilder
    private static func ocrSelectSample(compact: Bool) -> some View {
        if compact {
            meetingMatchedCompactChrome { OCRSelectTipIslandView(compact: true) }
        } else {
            OCRSelectTipIslandView(compact: true)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: SettingsIslandPreviewWidth.tipDetailMinHeight)
        }
    }

    @ViewBuilder
    private static func screenshotSample(compact: Bool) -> some View {
        if compact {
            meetingMatchedCompactChrome { ScreenCaptureTipIslandView(kind: .screenshot, compact: true) }
        } else {
            ScreenCaptureTipIslandView(kind: .screenshot, compact: true)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: SettingsIslandPreviewWidth.tipDetailMinHeight)
        }
    }

    @ViewBuilder
    private static func screenRecordSample(compact: Bool) -> some View {
        if compact {
            meetingMatchedCompactChrome { ScreenCaptureTipIslandView(kind: .screenRecord, compact: true) }
        } else {
            ScreenCaptureTipIslandView(kind: .screenRecord, compact: true)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: SettingsIslandPreviewWidth.tipDetailMinHeight)
        }
    }

    @ViewBuilder
    private static func peripheralTipSample(
        style: PeripheralBatteryNoticeCard.Style,
        compact: Bool
    ) -> some View {
        // 库卡：与会议 tip 同 203×34 chrome，避免窄内容同比放大后黑岛虚高。
        if compact {
            meetingMatchedCompactChrome {
                PeripheralBatteryNoticeCard.previewSample(
                    style: style,
                    threshold: BatterySettings.shared.lowThresholdPercent,
                    compact: true,
                    includeChrome: false
                )
            }
        } else {
            PeripheralBatteryNoticeCard.previewSample(
                style: style,
                threshold: BatterySettings.shared.lowThresholdPercent,
                compact: false
            )
        }
    }

    @ViewBuilder
    private static func macBatteryTipSample(
        kind: MacBatteryNotice.Kind,
        compact: Bool
    ) -> some View {
        if compact {
            meetingMatchedCompactChrome {
                MacBatteryNoticeCard.previewSample(
                    kind: kind,
                    compact: true,
                    includeChrome: false
                )
            }
        } else {
            MacBatteryNoticeCard.previewSample(kind: kind, compact: false)
        }
    }

    @ViewBuilder
    private static func networkLinkTipSample(
        kind: NetworkLinkTipKind,
        compact: Bool
    ) -> some View {
        if compact {
            meetingMatchedCompactChrome {
                NetworkLinkNoticeCard.previewSample(
                    kind: kind,
                    compact: true,
                    includeChrome: false
                )
            }
        } else {
            NetworkLinkNoticeCard.previewSample(kind: kind, compact: false)
        }
    }

    @ViewBuilder
    private static func systemFocusTipSample(
        preview: SystemFocusNoticeCard.PreviewVariant,
        compact: Bool
    ) -> some View {
        if compact {
            meetingMatchedCompactChrome {
                SystemFocusNoticeCard.previewSample(
                    preview: preview,
                    compact: true,
                    includeChrome: false
                )
            }
        } else {
            SystemFocusNoticeCard.previewSample(preview: preview, compact: false)
        }
    }

    @ViewBuilder
    private static func downloadCompleteSample(compact: Bool) -> some View {
        // 库卡：全岛方案 04 样张（与会议 tip 同 chrome）；半岛半翼见配置页 / 图鉴。
        if compact {
            meetingMatchedCompactChrome {
                DownloadCompactStandbyView(
                    fileName: "Docker",
                    phase: .downloading,
                    speedBytesPerSecond: 41_000_000,
                    progressFraction: 0.82,
                    previewNotchWidth: SettingsIslandPreviewWidth.libraryPreviewCenterClear(),
                    contentHorizontalInset: 0,
                    onTap: {}
                )
            }
        } else {
            DownloadCompactStandbyView.previewSample(
                fileName: "Docker",
                phase: .downloading,
                speedBytesPerSecond: 41_000_000,
                progressFraction: 0.82
            )
        }
    }

    private static func copiedNoticeSample(compact: Bool) -> some View {
        // 刘海右侧 Ø32 圆岛终态样张；预览壳用 `.circle`，勿再叠 short tip 边距。
        _ = compact
        return ClipboardCopiedIslandView(compact: true, animationToken: "preview.copied")
            .frame(
                width: IslandChrome.notchRightOrbDiameter,
                height: IslandChrome.notchRightOrbDiameter
            )
    }

    private static func stocksSample(compact: Bool) -> some View {
        // 两卡紧凑样张：单卡约 128（价签不截断）；纵向贴合内容，勿拉高。
        StockIslandView.previewSample(compact: true)
            .padding(.horizontal, compact ? SettingsIslandPreviewWidth.libraryInset : IslandChrome.contentHorizontal)
            .padding(.vertical, compact ? SettingsIslandPreviewWidth.libraryInset : 10)
            .fixedSize(horizontal: true, vertical: true)
    }

    /// 电量样张内容画布高（不含 IslandChrome）。单行 2 台。
    static func batterySampleContentHeight(compact: Bool) -> CGFloat {
        _ = compact
        return ControlDeckContentSize.batteryContentCanvasHeight(deviceCount: 2)
    }

    /// 真岛同款：`BatteryDeckIslandPreview`（不透明底 + chrome + 画布）。
    /// 库卡缩放由 `island(for:compact:)` 统一缩到 library 宽。
    private static func batterySample(compact: Bool) -> some View {
        _ = compact
        return BatteryDeckIslandPreview()
    }

    private static func volumeSample(compact: Bool) -> some View {
        DeckVolumePreviewSample(compact: compact)
            .frame(height: compact ? SettingsIslandPreviewWidth.libraryPanelHeight : 230)
            .padding(.horizontal, compact ? SettingsIslandPreviewWidth.libraryInset : 12)
            .padding(.vertical, compact ? SettingsIslandPreviewWidth.libraryInset : 14)
    }

    private static func shelfSample(compact: Bool) -> some View {
        DeckShelfPreviewSample(compact: compact)
            .frame(height: compact ? SettingsIslandPreviewWidth.libraryPanelHeight : 230)
            .padding(.horizontal, compact ? SettingsIslandPreviewWidth.libraryInset : 12)
            .padding(.vertical, compact ? SettingsIslandPreviewWidth.libraryInset : 14)
    }

    private static func genericSample(title: String, symbol: String, compact: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: compact ? 14 : 16, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
            Text(title)
                .font(.system(size: compact ? 12 : 13, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 14 : 18)
        .frame(height: compact ? 44 : 56)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 控制台磁贴假数据样张（对齐真岛布局，库卡 / 详情共用）

private struct DeckPreviewPanel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    )
            )
    }
}

private struct DeckShelfPreviewSample: View {
    var compact: Bool

    private let accentBlue = Color(red: 0.23, green: 0.51, blue: 0.96)
    private let accentPurple = Color(red: 0.545, green: 0.361, blue: 0.965)

    var body: some View {
        // 仅剪贴板历史样张：满宽搜索 + 每行一格（对齐二级面板）。
        DeckPreviewPanel {
            VStack(alignment: .leading, spacing: compact ? 5 : 7) {
                clipboardHeader
                VStack(alignment: .leading, spacing: 6) {
                    clipRow(symbol: "doc.text", tint: .orange, text: L10n.Shelf.previewClipText, time: L10n.Shelf.previewClipTimeRecent)
                    clipRow(symbol: "link", tint: accentBlue, text: L10n.Shelf.previewClipLink, time: L10n.Shelf.previewClipTimeMid)
                    clipRow(symbol: "paintpalette.fill", tint: accentPurple, text: L10n.Shelf.previewClipColor, time: L10n.Shelf.previewClipTimeOlder)
                }
            }
        }
    }

    private var clipboardHeader: some View {
        // 与真机一致：仅满宽搜索，无筛选 / 设置 / 关闭。
        clipboardSearchField
            .frame(maxWidth: .infinity)
            .frame(height: compact ? 18 : 22)
            .allowsHitTesting(false)
    }

    /// 假数据搜索框（不可编辑），对齐真岛剪贴板顶栏。
    private var clipboardSearchField: some View {
        HStack(spacing: 4) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: compact ? 9 : 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.40))
            Text(L10n.Shelf.clipboardSearchPlaceholder)
                .font(.system(size: compact ? 9 : 10))
                .foregroundStyle(.white.opacity(0.35))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 7 : 8)
        .padding(.vertical, compact ? 4 : 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.32),
                            Color.black.opacity(0.24)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
        .overlay {
            Capsule()
                .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.8)
        }
    }

    private func header(symbol: String, tint: Color, title: String) -> some View {
        HStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(tint.opacity(0.15))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(tint.opacity(0.30), lineWidth: 1)
                    )
                Image(systemName: symbol)
                    .font(.system(size: compact ? 9 : 10, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: compact ? 22 : 26, height: compact ? 22 : 26)
            Text(title)
                .font(.system(size: compact ? 10 : 11, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
    }

    private func clipRow(symbol: String, tint: Color, text: String, time: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 14)
            Text(text)
                .font(.system(size: compact ? 10 : 11))
                .foregroundStyle(.white.opacity(0.88))
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(time)
                .font(.system(size: 8))
                .foregroundStyle(.white.opacity(0.38))
                .fixedSize()
        }
        .padding(.horizontal, 6)
        .padding(.vertical, compact ? 4 : 5)
        .background {
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.32),
                            Color.black.opacity(0.24)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
        .overlay {
            Capsule()
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.8)
        }
    }
}

private struct DeckVolumePreviewSample: View {
    var compact: Bool

    private let accent = Color(red: 0.678, green: 0.776, blue: 1.0)
    private let accentGreen = Color(red: 0.325, green: 0.882, blue: 0.435)
    private let blueMid = Color(red: 0.510, green: 0.659, blue: 1.0)

    var body: some View {
        HStack(alignment: .top, spacing: compact ? 6 : 10) {
            DeckPreviewPanel {
                VStack(alignment: .leading, spacing: compact ? 6 : 8) {
                    HStack {
                        HStack(spacing: 4) {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: compact ? 10 : 11))
                                .foregroundStyle(accent)
                            Text(L10n.Sound.masterOutputVolume)
                                .font(.system(size: compact ? 10 : 11, weight: .medium))
                                .foregroundStyle(.white.opacity(0.85))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Text("62%")
                            .font(.system(size: compact ? 11 : 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.white)
                    }

                    volumeTrack(fill: 0.62, colors: [
                        Color(red: 0.23, green: 0.51, blue: 1.0),
                        blueMid,
                        accent
                    ])

                    Text(L10n.Sound.currentOutputDevice)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.40))
                        .textCase(.uppercase)
                        .padding(.top, 2)

                    deviceCard(
                        symbol: "laptopcomputer",
                        name: L10n.Sound.previewDeviceSpeakers,
                        selected: true
                    )
                    deviceCard(
                        symbol: "headphones",
                        name: L10n.Sound.previewDeviceAirPods,
                        selected: false,
                        battery: 78
                    )
                }
            }

            DeckPreviewPanel {
                VStack(alignment: .leading, spacing: compact ? 6 : 8) {
                    HStack {
                        HStack(spacing: 4) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: compact ? 10 : 11))
                                .foregroundStyle(.white.opacity(0.55))
                            Text(L10n.Sound.perAppMix)
                                .font(.system(size: compact ? 10 : 11, weight: .medium))
                                .foregroundStyle(.white.opacity(0.75))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Text(L10n.Sound.activeSources(2))
                            .font(.system(size: 9, weight: .medium).monospaced())
                            .foregroundStyle(accentGreen)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(accentGreen.opacity(0.12))
                            )
                    }

                    appRow(name: L10n.Sound.previewAppMusic, volume: 0.72, playing: true)
                    appRow(name: L10n.Sound.previewAppSafari, volume: 0.40, playing: false)
                }
            }
        }
    }

    private func volumeTrack(fill: CGFloat, colors: [Color]) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.15))
                Capsule()
                    .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(geo.size.width * fill, 8))
                Circle()
                    .fill(Color.white)
                    .frame(width: 10, height: 10)
                    .offset(x: max(0, min(geo.size.width - 10, geo.size.width * fill - 5)))
            }
        }
        .frame(height: 10)
    }

    private func deviceCard(symbol: String, name: String, selected: Bool, battery: Int? = nil) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(selected ? accentGreen : .white.opacity(0.55))
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(.system(size: compact ? 10 : 11, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? .white : .white.opacity(0.72))
                    .lineLimit(1)
                if selected {
                    Text(L10n.Sound.activeOutput)
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.42))
                }
            }
            Spacer(minLength: 0)
            if let battery {
                Text("\(battery)%")
                    .font(.system(size: 9, weight: .medium).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.55))
            } else if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(accentGreen)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(selected ? Color.white.opacity(0.09) : Color.clear)
        )
    }

    private func appRow(name: String, volume: CGFloat, playing: Bool) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.white.opacity(0.12))
                .frame(width: 18, height: 18)
                .overlay(
                    Image(systemName: "app.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.7))
                )
            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(.system(size: compact ? 10 : 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.95))
                    .lineLimit(1)
                Text(playing ? L10n.Sound.appPlaying : L10n.Sound.appIdle)
                    .font(.system(size: 8).monospaced())
                    .foregroundStyle(.white.opacity(0.40))
            }
            .frame(width: compact ? 44 : 56, alignment: .leading)

            volumeTrack(fill: volume, colors: [accent.opacity(0.85), accent])
                .frame(maxWidth: .infinity)

            Text("\(Int((volume * 100).rounded()))%")
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.white.opacity(0.80))
                .frame(width: 28, alignment: .trailing)
        }
    }
}

