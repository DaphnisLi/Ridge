import AppKit
import SwiftUI

/// 菜单栏控制中心视觉令牌。
/// 磁贴 = 桌面玻璃 + multiply 熏黑 + 沿弧白细线（半圆角）。
enum ControlCenterChrome {
    static let panelWidth: CGFloat = 320
    static let panelCorner: CGFloat = 28
    /// 磁贴 / 按钮为胶囊椭圆（两端半圆；半径 = 短边一半）。
    static let tileUsesCapsuleEnds = true
    /// 悬停 / 未命中外观一致（以未命中为准，禁加深）。
    static let tileAppearanceIgnoresHover = true
    /// 磁贴禁用液态玻璃：26/27 仍会随指针变色，无法锁未命中态。
    static let tileUsesLiveLiquidGlass = false
    /// 遗留：液态交互旗标（磁贴已不用液态玻璃）。
    static let tileGlassEffectInteractive = false
    /// 单颗钮内容区最低高（电量 / 倒计时预设 / 剪贴板搜索行等）。
    static let tileMinHeight: CGFloat = 48
    /// 剪贴板二级面板历史条目行高（搜索行仍用 `tileMinHeight`，条目为其一半）。
    static let shelfSecondaryRowMinHeight: CGFloat = 24
    /// 剪贴板二级面板条目上下内边距（配合矮行高）。
    static let shelfSecondaryRowVerticalPadding: CGFloat = 4
    /// 快捷磁贴行最低高（略含内边，整体偏矮）。
    static let tileRowMinHeight: CGFloat = 56
    /// 编辑态 ± 钮相对磁贴右上角的内缩（须完整可见，禁外探出窗）。
    static let editBadgeEdgeInset: CGFloat = 3
    static let gridSpacing: CGFloat = 10
    static let sectionSpacing: CGFloat = 10
    /// 快捷磁贴区与下方外设 / 世界时钟常驻区间距（大于行距）。
    static let tileToResidentSpacing: CGFloat = 20
    /// 控制中心世界时钟摘要最多展示城市数（与 `WorldClockSettings.maxCities` 对齐）。
    static let worldClockSummaryMaxCities: Int = 4
    /// 内容相对雾框内边：0 = 雾宽仅包按钮列，禁左右再留空边外延。
    static let contentInset: CGFloat = 0
    /// 屏底弹层内容（玻璃）高度。
    static let bottomSheetHeight: CGFloat = 200
    /// 落定后内容底边离程序坞上沿的空隙（勿过大，内容贴坞上沿）。
    static let bottomSheetDockClearance: CGFloat = 3
    /// 相对可见区宽度比例（水平居中）。
    static let bottomSheetWidthFraction: CGFloat = 0.80
    /// 屏底弹层左上 / 右上圆角（底边直角）。
    static let bottomSheetTopCornerRadius: CGFloat = 16
    /// 玻璃自屏幕最底边抬到坞上的时长。
    static let bottomSheetSlideDuration: TimeInterval = 0.32
    /// 高于程序坞（dock≈20）。popUpMenu(101) 才能稳定压在坞绘制之上。
    static var bottomSheetWindowLevel: NSWindow.Level { .popUpMenu }
    /// 屏底弹层 collectionBehavior：**禁止** `.transient`。
    /// 弹层须可 key（搜索/滚轮）；带 transient 时失焦会被系统自动收起 → 召唤秒关。
    static var bottomSheetCollectionBehavior: NSWindow.CollectionBehavior {
        [.canJoinAllSpaces, .fullScreenAuxiliary]
    }
    /// 整窗偏白半透明罩（含坞带）；无磨砂，仅透明白（相对 0.2496 再 +50%）。
    static let bottomSheetWhiteTintAlpha: CGFloat = 0.3744
    /// 白罩上缘轻阴影：略提朦胧感（相对 0.156 / 24.96 再 +50%）。
    static let bottomSheetShadowOpacity: CGFloat = 0.234
    static let bottomSheetShadowRadius: CGFloat = 37.44
    static let bottomSheetShadowY: CGFloat = -9.36

    // MARK: - 屏底弹层内容（PRODUCT §6.1：控件 = 控制中心同款玻璃）

    /// 标题：近白（对齐磁贴 `onTile`）。
    static let bottomSheetTitleWhite: CGFloat = 1.0
    static var bottomSheetTitleColor: Color { onTile }
    /// 右上角设置 / 关闭：近白图标；底为玻璃胶囊（禁浅灰实心）。
    static let bottomSheetActionIconWhite: CGFloat = 1.0
    static var bottomSheetActionIconColor: Color { onTile }
    static let bottomSheetActionDiameter: CGFloat = 28
    static let bottomSheetDividerColor = Color.white.opacity(0.14)
    /// 内容区不再铺白卡；滚动视口透明，露出整窗白罩。
    static let bottomSheetPanelFillOpacity: CGFloat = 0
    static var bottomSheetPanelFill: Color { Color.clear }
    static let bottomSheetPanelStroke = Color.clear
    /// 非玻璃回退条目底（股票等未改玻璃前仍可用）。
    static let bottomSheetItemFill = Color.white.opacity(0.08)
    static let bottomSheetItemBorder = Color.white.opacity(0.10)
    static let bottomSheetClipFill = Color.white.opacity(0.08)
    static let bottomSheetClipBorder = Color.white.opacity(0.10)
    static var bottomSheetPrimaryText: Color { onTile }
    static var bottomSheetSecondaryText: Color { onTileSecondary }
    static let bottomSheetTertiaryText = Color.white.opacity(0.55)
    static let bottomSheetHairline = Color.white.opacity(0.14)
    /// 剪贴板历史每行格子数（二级面板单列）。
    static let bottomSheetClipboardColumns: Int = 1
    static let bottomSheetClipboardGridSpacing: CGFloat = 6
    /// 二级面板搜索行最低高（与磁贴同，约 48；勿改矮）。
    static var clipboardSearchRowMinHeight: CGFloat { tileMinHeight }
    /// 搜索文字相对整行左缘的内缩（14 边距 + 12 放大镜 + 8 间距）；点按仍铺满整行。
    static let clipboardSearchTextLeadingInset: CGFloat = 34
    /// 搜索文字相对整行右缘的内缩（14 边距 + 清除钮占位）。
    static let clipboardSearchTextTrailingInset: CGFloat = 36
    /// 二级面板历史条目行高：半高再 +30% ≈ 31（搜索行仍约 48；PRODUCT §5.4 / §6）。
    static var clipboardItemRowMinHeight: CGFloat { tileMinHeight * 0.5 * 1.3 }
    /// 条目行上下内边距（配合半高行）。
    static let clipboardItemRowVerticalPadding: CGFloat = 4
    /// 条目之间间距（略紧于 sectionSpacing）。
    static let clipboardItemRowSpacing: CGFloat = 6
    /// 二级面板（剪贴板 / 股票 / 音量）内容过高时的兜底测高。
    static var estimatedSecondaryDeckPanelHeight: CGFloat { 360 }
    /// 顶栏上内边距（仅搜索，无需为筛选 tip 预留大空顶）。
    static let bottomSheetClipboardToolbarTopPadding: CGFloat = 8
    /// 列表左右内留：给点按 scale 回弹留空，禁被滚动视口硬裁。
    static let bottomSheetClipboardBounceInset: CGFloat = 10
    /// 剪贴板页左右外边距（勿过大造成无意义「左边框」感）。
    static let bottomSheetClipboardPageHorizontalPadding: CGFloat = 10
    /// 点按条目轻回弹：缩放与上移（幅度宜小）。
    static let bottomSheetClipboardTapScale: CGFloat = 1.02
    static let bottomSheetClipboardTapLiftY: CGFloat = -1

    /// 屏底弹层几何：窗底贴屏幕最底；玻璃铺满窗；内容在顶部 `contentHeight`。
    struct BottomSheetPlacement: Equatable {
        /// 落定窗框：底 = `screenFrame.minY`。
        var travelFrame: NSRect
        /// 坞占位 + 空隙（内容底距窗底；此带点穿）。
        var contentBottomInset: CGFloat
        var contentHeight: CGFloat
    }

    static func bottomSheetPlacement(
        screenFrame: CGRect,
        visibleFrame: CGRect,
        contentHeight: CGFloat = bottomSheetHeight
    ) -> BottomSheetPlacement {
        let dockStrip = max(0, visibleFrame.minY - screenFrame.minY)
        let contentBottomInset = dockStrip + bottomSheetDockClearance
        let width = visibleFrame.width * bottomSheetWidthFraction
        let x = visibleFrame.minX + (visibleFrame.width - width) / 2
        let travelFrame = NSRect(
            x: x,
            y: screenFrame.minY,
            width: width,
            height: contentHeight + contentBottomInset
        )
        return BottomSheetPlacement(
            travelFrame: travelFrame,
            contentBottomInset: contentBottomInset,
            contentHeight: contentHeight
        )
    }

    /// 整窗在屏幕最底边之下（滑入起点 / 滑出终点）。
    static func bottomSheetOffscreenFrame(
        screenFrame: CGRect,
        travelFrame: NSRect
    ) -> NSRect {
        NSRect(
            x: travelFrame.minX,
            y: screenFrame.minY - travelFrame.height,
            width: travelFrame.width,
            height: travelFrame.height
        )
    }


    // MARK: - 面板底（已关闭：无整板雾/磨砂；只留磁贴玻璃）

    /// 禁止画整板雾蒙 / 磨砂底；磁贴玻璃另算。
    static let panelFogDrawsWash = false
    /// 遗留：曾用硬形卡片底；须保持 false。
    static let panelFogUsesHardShape = false
    /// 遗留：曾用椭圆遮罩；须保持 false。
    static let panelFogUsesEllipse = false
    /// 遗留雾圆角（wash 关闭后不再绘制）。
    static var panelFogCornerRadius: CGFloat { panelCorner }
    /// 窗外透明余量：wash 已关，为 0（窗贴内容列）。
    static let panelFogBleed: CGFloat = 0
    /// 面板底着色：必须为 0。
    static let panelFogOpacity: CGFloat = 0
    /// 遗留：禁 popover / aqua 乳白（即便将来重开 wash）。
    static let panelFogUsesPopoverMaterial = false
    static let panelFogForcesAquaAppearance = false
    /// 遗留模糊强度令牌（wash 关闭后不绘制）。
    static let panelFogBackdropAlpha: CGFloat = 0.65
    static let panelFogBlur: CGFloat = 10
    static let panelFogMaskInset: CGFloat = 4
    static var panelFogShapePadding: CGFloat { panelFogMaskInset }
    /// 内容框内吞点击（含磁贴缝隙）；框外点穿。
    static let panelAbsorbsClicksInBounds = true
    /// 命中区相对整窗内缩（与 `panelFogBleed` 一致；现为 0）。
    static var panelHitContentInset: CGFloat { panelFogBleed }
    /// 遗留：旧整板玻璃 tint（雾蒙底不再用硬玻璃块）。
    static let panelGlassTintAlpha: CGFloat = 0.0
    static let panelHazeOpacity: CGFloat = 0.0

    /// 窗坐标系下可吞点击的内容框（去掉四周羽化）。
    static func contentHitRect(inWindowBounds bounds: NSRect) -> NSRect {
        let inset = panelHitContentInset
        return bounds.insetBy(dx: inset, dy: inset)
    }

    /// 屏幕坐标系下面板内容命中框。
    static func contentHitFrame(forPanelFrame frame: NSRect) -> NSRect {
        contentHitRect(inWindowBounds: frame)
    }

    // MARK: - 磁贴熏黑（相对音乐底缘 veil，比面板更深）

    /// 磁贴淡黑罩：压在 clear 玻璃上，上略深、下略淡（淡淡的黑，禁发白 / 禁成灰塑料）。
    static let tileGlassTintTopOpacity: CGFloat = 0.32
    static let tileGlassTintBottomOpacity: CGFloat = 0.24

    // MARK: - 玻璃反射（对齐苹果控制中心按钮的强玻璃感）

    /// 上方反射亮带：顶部最亮，向下快速衰减（玻璃弧面反光）。
    static let tileSheenTopOpacity: CGFloat = 0.28
    static let tileSheenMidOpacity: CGFloat = 0.08
    /// 内缘柔光反射：顶部白晕沿弧线晕开（强玻璃感的主要来源）。
    static let tileReflectionGlowOpacity: CGFloat = 0.55
    static let tileReflectionGlowWidth: CGFloat = 4
    static let tileReflectionGlowBlur: CGFloat = 4
    static let tileReflectionGlowFade: CGFloat = 0.3
    /// 底部内侧压暗：拉出玻璃厚度，让底部缘线更跳。
    static let tileInnerBottomShade: CGFloat = 0.07

    // MARK: - 缘线（上下透明高光；弧段渐隐到半圆中线）

    /// 磁贴上下缘线：半透明白（玻璃高光），禁粉笔实白。
    static let tileEdgeHairlineColorless = false
    static let tileEdgeHairlineWidth: CGFloat = 0.9
    /// 弧段覆盖到半圆中线（1.0 = 到最宽处收尽）。
    static let tileEdgeHairlineCornerCoverage: CGFloat = 1.0
    static let tileEdgeHairlineTapersOnlyOnArc = true
    static let tileEdgeHairlineGlassLike = true
    static let tileEdgeHairlineGlowWidthScale: CGFloat = 2.4
    static let tileEdgeHairlineGlowOpacityScale: CGFloat = 0.32
    static let tileEdgeHairlineGlowBlur: CGFloat = 1.1
    /// 只做上下两条；左右不加线。
    static let tileEdgeHairlineOpacityVertical: CGFloat = 0.9
    static let tileEdgeHairlineOpacityHorizontal: CGFloat = 0

    /// 主文案：近纯白。
    static let onTile = Color.white
    /// 次要说明不透明度（偏白，避免发灰）。
    static let onTileSecondaryOpacity: CGFloat = 0.92
    static var onTileSecondary: Color { Color.white.opacity(onTileSecondaryOpacity) }
    static let accent = Color.accentColor

    static var usesDesktopSamplingGlass: Bool {
        if #available(macOS 26.0, *) { return true }
        return false
    }

    /// 主面板估算高度（仅兜底；实际按内容收束，禁当定高）。
    static var estimatedPanelHeight: CGFloat { 480 }
    /// 倒计时二级面板估算高度（仅兜底；含自定义分钟行）。
    static var estimatedCountdownPanelHeight: CGFloat { 300 }
    /// 测高时若仍接近满屏提案高，视为异常。
    static let panelMeasureInflateThreshold: CGFloat = 900
    /// 面板与屏底 / 菜单栏的最小空隙。
    static let panelScreenEdgeGap: CGFloat = 8
    static let panelStatusItemGap: CGFloat = 6
}

/// 控制中心面板定位：顶边锚菜单栏下，过高则限高可滚（PRODUCT §6.1）。
enum ControlCenterPanelLayout {
    struct Placement: Equatable {
        var origin: NSPoint
        var size: NSSize
        var needsScroll: Bool
    }

    /// - Parameters:
    ///   - preferredHeight: 内容固有高
    ///   - width: 面板宽
    ///   - anchorTopY: 面板顶边目标 y（菜单栏按钮下沿 − gap）
    ///   - visibleFrame: 屏可见区
    ///   - preferredMidX: 水平中心
    static func placement(
        preferredHeight: CGFloat,
        width: CGFloat,
        anchorTopY: CGFloat,
        visibleFrame: CGRect,
        preferredMidX: CGFloat
    ) -> Placement {
        let gap = ControlCenterChrome.panelScreenEdgeGap
        let maxHeight = max(160, anchorTopY - (visibleFrame.minY + gap))
        let height = min(max(preferredHeight, 160), maxHeight)
        let needsScroll = preferredHeight > maxHeight + 0.5
        var x = preferredMidX - width / 2
        x = min(max(x, visibleFrame.minX + gap), visibleFrame.maxX - width - gap)
        let y = anchorTopY - height
        return Placement(
            origin: NSPoint(x: x, y: y),
            size: NSSize(width: width, height: height),
            needsScroll: needsScroll
        )
    }
}

/// 可成为 key 的控制中心面板（玻璃要 key / active 才有液态折射）。
final class ControlCenterGlassPanel: NSPanel {
    /// 二级面板打开后钉死窗框，禁止搜索筛矮 / 获焦时被系统或 hosting 改高度导致顶边上移或下沉。
    var lockedFrame: NSRect?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        if let lockedFrame {
            super.setFrame(lockedFrame, display: flag)
            return
        }
        super.setFrame(frameRect, display: flag)
    }

    override func setFrame(_ frameRect: NSRect, display flag: Bool, animate: Bool) {
        if let lockedFrame {
            super.setFrame(lockedFrame, display: flag, animate: false)
            return
        }
        super.setFrame(frameRect, display: flag, animate: animate)
    }
}

/// 展示态：把固有高内容顶对齐钉在固定画布高里（测高勿包这层，否则 infinity 撑爆）。
struct ControlCenterTopPinnedHost<Content: View>: View {
    var height: CGFloat
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .frame(width: ControlCenterChrome.panelWidth, alignment: .topLeading)
            .frame(
                width: ControlCenterChrome.panelWidth,
                height: height,
                alignment: .topLeading
            )
    }
}

/// 屏底弹层：无边框 `NSPanel` 默认 `canBecomeKey == false`，搜索/滚轮全废；须显式放开。
final class ControlCenterBottomSheetPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// 必须 false：默认 true 时键盘/中文输入法经常进不了弹层。
    override var becomesKeyOnlyIfNeeded: Bool {
        get { false }
        set { /* ignore */ }
    }
}

/// 屏底弹层根视图：白罩由 SwiftUI 绘制；本视图只做坞带点穿。
final class ControlCenterBottomSheetPassthroughView: NSView {
    /// 窗底可点穿高度（坞占位 + 空隙）；仅 `allowsDockPassthrough` 时生效。
    var passthroughHeight: CGFloat = 0
    var allowsDockPassthrough = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard bounds.contains(point), !isHidden, alphaValue > 0.01 else { return nil }
        // 仅坞带点穿；内容区（含白罩空隙）必须吞点击，禁止点到被盖住的下层窗口。
        if allowsDockPassthrough, passthroughHeight > 0, point.y < passthroughHeight {
            return nil
        }
        if let hit = super.hitTest(point), hit !== self {
            return hit
        }
        return self
    }

    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        // 内容区空白 / 白罩：吞掉，不落到浏览器等下层。
        AppLog.debug("ControlCenter", "底栏内容区吞点击", [
            "y": Int(event.locationInWindow.y),
            "passthroughH": Int(passthroughHeight)
        ])
    }
}

/// 面板根视图：内容框内缝隙吞点击；羽化余量返回 nil，点穿到菜单栏 / 桌面。
final class ControlCenterHitAbsorbingView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard ControlCenterChrome.panelAbsorbsClicksInBounds else {
            return super.hitTest(point)
        }
        let content = ControlCenterChrome.contentHitRect(inWindowBounds: bounds)
        // 羽化区（含上溢进菜单栏的部分）必须点穿。
        guard content.contains(point) else { return nil }
        // 优先子视图；内容框内缝隙无命中时由本视图吞掉。
        return super.hitTest(point) ?? self
    }

    override var acceptsFirstResponder: Bool { true }

    override func mouseDown(with event: NSEvent) {
        // 内容框缝隙点击：吞掉，不转发到浏览器等下层窗口。
        AppLog.debug("ControlCenter", "面板内容缝隙吞点击", [
            "x": Int(event.locationInWindow.x),
            "y": Int(event.locationInWindow.y)
        ])
    }
}

/// 整板雾底（已关闭）：保留类型以免旧预览/调用编译断；`panelFogDrawsWash` 为 false 时为空。
struct ControlCenterPanelWashBackground: View {
    var body: some View {
        Group {
            if ControlCenterChrome.panelFogDrawsWash {
                GeometryReader { geo in
                    let shapePadding = ControlCenterChrome.panelFogShapePadding
                    let shape = RoundedRectangle(
                        cornerRadius: ControlCenterChrome.panelFogCornerRadius,
                        style: .continuous
                    )
                    ControlCenterPanelFogBackdropView()
                        .mask {
                            shape
                                .padding(shapePadding)
                                .blur(radius: ControlCenterChrome.panelFogBlur)
                        }
                        .clipShape(shape)
                        .allowsHitTesting(false)
                        .onAppear {
                            AppLog.warn("ControlCenter", "雾底遮罩（意外开启）", [
                                "w": Int(geo.size.width),
                                "h": Int(geo.size.height)
                            ])
                        }
                }
            } else {
                Color.clear
                    .allowsHitTesting(false)
            }
        }
    }
}

/// 雾里的桌面模糊层：只要透明朦胧，不抢命中、不铺填充色（磁贴玻璃另算）。
struct ControlCenterPanelFogBackdropView: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let effect = NSVisualEffectView()
        configure(effect, logOnce: true)
        return effect
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        guard let effect = nsView as? NSVisualEffectView else { return }
        configure(effect)
    }

    private func configure(_ effect: NSVisualEffectView, logOnce: Bool = false) {
        // fullScreenUI + behindWindow：背后模糊、无 popover 乳白底。
        // 禁止 .popover / 强制 aqua（都会给面板铺一层有色磨砂）。
        effect.material = .fullScreenUI
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.appearance = nil
        effect.isEmphasized = false
        effect.alphaValue = ControlCenterChrome.panelFogBackdropAlpha
        if logOnce {
            AppLog.info("ControlCenter", "雾底材质", [
                "material": "fullScreenUI",
                "popover": ControlCenterChrome.panelFogUsesPopoverMaterial ? 1 : 0,
                "aqua": ControlCenterChrome.panelFogForcesAquaAppearance ? 1 : 0,
                "alpha": String(format: "%.2f", ControlCenterChrome.panelFogBackdropAlpha)
            ])
        }
    }
}

/// 磁贴点击：忽略 pressed / 悬停高亮，外观恒为未命中态。
struct ControlCenterQuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // 故意不用 configuration.isPressed，禁止系统加深。
            .opacity(1)
            .saturation(1)
            .brightness(0)
            .animation(nil, value: configuration.isPressed)
    }
}

/// 控制中心磁贴 / 按钮：胶囊椭圆（两端半圆）+ 音乐展开同款 clear 玻璃 + multiply 熏黑。
struct ControlCenterClearGlassBackground: View {
    var body: some View {
        GeometryReader { geo in
            let radius = min(geo.size.width, geo.size.height) * 0.5
            ZStack {
                // 与音乐展开态同款：clear 玻璃打底，熏黑曲线压在玻璃上。
                // 必须 interactive(false)：默认液态会随指针/焦点变色，主面板与二级面板都要外观恒定。
                if #available(macOS 26.0, *) {
                    Color.clear
                        .glassEffect(Self.stableClearGlass, in: Capsule())
                        .allowsHitTesting(false)
                } else {
                    ControlCenterDesktopGlassView(cornerRadius: radius)
                        .allowsHitTesting(false)
                }
                Capsule()
                    .fill(tileSmokeGradient)
                    .allowsHitTesting(false)
                // 上方反射亮带：玻璃弧面高光（苹果控制中心按钮同款观感）。
                Capsule()
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .white.opacity(ControlCenterChrome.tileSheenTopOpacity), location: 0),
                                .init(color: .white.opacity(ControlCenterChrome.tileSheenMidOpacity), location: 0.3),
                                .init(color: .clear, location: 0.58)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .allowsHitTesting(false)
                // 底部内侧压暗：做出玻璃厚度。
                Capsule()
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.62),
                                .init(color: .black.opacity(ControlCenterChrome.tileInnerBottomShade), location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .allowsHitTesting(false)
            }
            .clipShape(Capsule())
            .allowsHitTesting(false)
        }
        // 整块仅装饰：禁挡 NSTextField / 按钮命中（剪贴板搜索曾被玻璃底吃掉点击）。
        .allowsHitTesting(false)
    }

    /// 淡淡的黑：上略深、下略淡。
    private var tileSmokeGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.black.opacity(ControlCenterChrome.tileGlassTintTopOpacity),
                Color.black.opacity(ControlCenterChrome.tileGlassTintBottomOpacity)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// 控制中心 clear 玻璃：一律非交互，禁随指针/窗焦点变色（PRODUCT §6.1）。
    @available(macOS 26.0, *)
    fileprivate static var stableClearGlass: Glass {
        ControlCenterChrome.tileGlassEffectInteractive
            ? Glass.clear.interactive(true)
            : Glass.clear.interactive(false)
    }
}

/// 关掉 NSGlassEffectView 交互高亮（26/27 API 不一，KVC 兜底）。
enum ControlCenterGlassInteractivity {
    @MainActor
    static func disableInteractiveHighlight(on glass: NSView) {
        guard !ControlCenterChrome.tileGlassEffectInteractive else { return }
        if #available(macOS 27.0, *) {
            if let g = glass as? NSGlassEffectView {
                g.effectIsInteractive = false
            }
        } else if glass.responds(to: Selector(("setEffectIsInteractive:"))) {
            glass.setValue(false, forKey: "effectIsInteractive")
        }
        for area in glass.trackingAreas {
            glass.removeTrackingArea(area)
        }
    }
}

/// 同 `ControlCenterClearGlassBackground`（胶囊）。
typealias ControlCenterClearGlassCapsule = ControlCenterClearGlassBackground

/// 屏底混音台等内容大块：圆角矩形玻璃（令牌与胶囊磁贴同套，外形非胶囊）。
enum ControlCenterRoundedGlassChrome {
    static let panelCornerRadius: CGFloat = 14
    static let cardCornerRadius: CGFloat = 12
    /// 屏底股票行情单卡：长方形小圆角（禁胶囊半圆端）。
    static let stockCardCornerRadius: CGFloat = 10
}

/// 圆角矩形 clear 玻璃 + 淡黑罩 + 反射（复用磁贴令牌；**不**改胶囊磁贴外形）。
struct ControlCenterClearGlassRoundedRect: View {
    var cornerRadius: CGFloat = ControlCenterRoundedGlassChrome.panelCornerRadius

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        GeometryReader { _ in
            ZStack {
                if #available(macOS 26.0, *) {
                    Color.clear
                        .glassEffect(ControlCenterClearGlassBackground.stableClearGlass, in: shape)
                        .allowsHitTesting(false)
                } else {
                    ControlCenterDesktopGlassView(cornerRadius: cornerRadius)
                        .allowsHitTesting(false)
                }
                shape
                    .fill(tileSmokeGradient)
                    .allowsHitTesting(false)
                shape
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .white.opacity(ControlCenterChrome.tileSheenTopOpacity), location: 0),
                                .init(color: .white.opacity(ControlCenterChrome.tileSheenMidOpacity), location: 0.3),
                                .init(color: .clear, location: 0.58)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .allowsHitTesting(false)
                shape
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.62),
                                .init(color: .black.opacity(ControlCenterChrome.tileInnerBottomShade), location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .allowsHitTesting(false)
            }
            .clipShape(shape)
            .allowsHitTesting(false)
        }
        .allowsHitTesting(false)
    }

    private var tileSmokeGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.black.opacity(ControlCenterChrome.tileGlassTintTopOpacity),
                Color.black.opacity(ControlCenterChrome.tileGlassTintBottomOpacity)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

/// 圆角矩形玻璃缘线（上下高光；与胶囊磁贴同透明度令牌）。
struct ControlCenterRoundedRectEdgeHairlinesOverlay: View {
    var cornerRadius: CGFloat = ControlCenterRoundedGlassChrome.panelCornerRadius

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if !ControlCenterChrome.tileEdgeHairlineColorless,
           ControlCenterChrome.tileEdgeHairlineOpacityVertical > 0.001
        {
            ZStack {
                shape
                    .strokeBorder(
                        Color.white.opacity(ControlCenterChrome.tileReflectionGlowOpacity),
                        lineWidth: ControlCenterChrome.tileReflectionGlowWidth
                    )
                    .blur(radius: ControlCenterChrome.tileReflectionGlowBlur)
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0),
                                .init(color: .clear, location: ControlCenterChrome.tileReflectionGlowFade),
                                .init(color: .white, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .allowsHitTesting(false)
                shape
                    .strokeBorder(
                        Color.white.opacity(ControlCenterChrome.tileEdgeHairlineOpacityVertical),
                        lineWidth: ControlCenterChrome.tileEdgeHairlineWidth
                    )
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0),
                                .init(color: .clear, location: 0.5),
                                .init(color: .white, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .allowsHitTesting(false)
            }
            .allowsHitTesting(false)
        }
    }
}

/// 圆角矩形边线采样：直线等宽；仅弧段带 taper（1=满宽，0=端点收尽）。
enum RoundedRectArcHairline {
    struct Sample: Equatable {
        var point: CGPoint
        /// 线宽/透明度系数：直线恒为 1；弧上由拐角处 1 → 端点 0。
        var taper: CGFloat
    }

    /// 沿边采样（弧密、直线疏）；taper 仅在弧段变化。
    static func samples(
        edge: Edge,
        in rect: CGRect,
        cornerRadius: CGFloat,
        coverage: CGFloat,
        samples: Int = 56
    ) -> [Sample] {
        let linePad: CGFloat = 0.35
        let draw = rect.insetBy(dx: linePad, dy: linePad)
        let r = min(max(cornerRadius - linePad, 1), min(draw.width, draw.height) * 0.5)
        let frac = min(max(coverage, 0), 1)
        let half = Double.pi / 2 * Double(frac)
        let count = max(samples, 8)
        var out: [Sample] = []
        out.reserveCapacity(count + 1)

        func appendArc(
            center: CGPoint,
            start: Double,
            end: Double,
            clockwise: Bool,
            steps: Int,
            /// true：从端点(0)走向直线(1)；false：从直线(1)走向端点(0)
            tipToStraight: Bool
        ) {
            guard steps > 0 else { return }
            for i in 0...steps {
                let u = Double(i) / Double(steps)
                let angle: Double
                if clockwise {
                    var delta = start - end
                    if delta < 0 { delta += .pi * 2 }
                    angle = start - delta * u
                } else {
                    var delta = end - start
                    if delta < 0 { delta += .pi * 2 }
                    angle = start + delta * u
                }
                let linear = CGFloat(u)
                // 整个弧度内匀速渐细：端点 0 ↔ 直线交接处 1。
                let taper: CGFloat = tipToStraight ? linear : (1 - linear)
                out.append(Sample(
                    point: CGPoint(
                        x: center.x + r * CGFloat(cos(angle)),
                        y: center.y + r * CGFloat(sin(angle))
                    ),
                    taper: taper
                ))
            }
        }

        func appendLine(from a: CGPoint, to b: CGPoint, steps: Int) {
            guard steps > 0 else {
                out.append(Sample(point: b, taper: 1))
                return
            }
            for i in 1...steps {
                let u = CGFloat(i) / CGFloat(steps)
                out.append(Sample(
                    point: CGPoint(
                        x: a.x + (b.x - a.x) * u,
                        y: a.y + (b.y - a.y) * u
                    ),
                    taper: 1
                ))
            }
        }

        let arcSteps = max(8, count / 4)
        let lineSteps = max(8, count - arcSteps * 2)

        switch edge {
        case .top:
            let tl = CGPoint(x: draw.minX + r, y: draw.minY + r)
            let tr = CGPoint(x: draw.maxX - r, y: draw.minY + r)
            appendArc(
                center: tl, start: -.pi / 2 - half, end: -.pi / 2,
                clockwise: false, steps: arcSteps, tipToStraight: true
            )
            appendLine(
                from: CGPoint(x: tl.x, y: draw.minY),
                to: CGPoint(x: tr.x, y: draw.minY),
                steps: lineSteps
            )
            appendArc(
                center: tr, start: -.pi / 2, end: -.pi / 2 + half,
                clockwise: false, steps: arcSteps, tipToStraight: false
            )
        case .bottom:
            let bl = CGPoint(x: draw.minX + r, y: draw.maxY - r)
            let br = CGPoint(x: draw.maxX - r, y: draw.maxY - r)
            appendArc(
                center: bl, start: .pi / 2 + half, end: .pi / 2,
                clockwise: true, steps: arcSteps, tipToStraight: true
            )
            appendLine(
                from: CGPoint(x: bl.x, y: draw.maxY),
                to: CGPoint(x: br.x, y: draw.maxY),
                steps: lineSteps
            )
            appendArc(
                center: br, start: .pi / 2, end: .pi / 2 - half,
                clockwise: true, steps: arcSteps, tipToStraight: false
            )
        case .leading:
            let tl = CGPoint(x: draw.minX + r, y: draw.minY + r)
            let bl = CGPoint(x: draw.minX + r, y: draw.maxY - r)
            appendArc(
                center: tl, start: .pi + half, end: .pi,
                clockwise: true, steps: arcSteps, tipToStraight: true
            )
            appendLine(
                from: CGPoint(x: draw.minX, y: tl.y),
                to: CGPoint(x: draw.minX, y: bl.y),
                steps: lineSteps
            )
            appendArc(
                center: bl, start: .pi, end: .pi - half,
                clockwise: true, steps: arcSteps, tipToStraight: false
            )
        case .trailing:
            let tr = CGPoint(x: draw.maxX - r, y: draw.minY + r)
            let br = CGPoint(x: draw.maxX - r, y: draw.maxY - r)
            appendArc(
                center: tr, start: -half, end: 0,
                clockwise: false, steps: arcSteps, tipToStraight: true
            )
            appendLine(
                from: CGPoint(x: draw.maxX, y: tr.y),
                to: CGPoint(x: draw.maxX, y: br.y),
                steps: lineSteps
            )
            appendArc(
                center: br, start: 0, end: half,
                clockwise: false, steps: arcSteps, tipToStraight: false
            )
        }
        return out
    }

    /// 直线中段必须满宽。
    static func midStraightIsFullWidth(_ samples: [Sample]) -> Bool {
        guard samples.count >= 3 else { return false }
        let mid = samples[samples.count / 2]
        return abs(mid.taper - 1) < 0.01
    }
}

/// 单边缘线：直线等宽；仅拐弯弧段渐淡渐细（变宽带，禁圆头）。
/// 默认玻璃质高光（柔晕 + plusLighter），禁粉笔实白。
struct FadingArcHairlineStroke: View {
    var edge: Edge
    var cornerRadius: CGFloat
    var coverage: CGFloat
    var lineWidth: CGFloat
    var opacity: CGFloat
    var glassLike: Bool = true

    var body: some View {
        Group {
            if glassLike {
                ZStack {
                    strokeCanvas(
                        widthMultiplier: ControlCenterChrome.tileEdgeHairlineGlowWidthScale,
                        opacityMultiplier: ControlCenterChrome.tileEdgeHairlineGlowOpacityScale
                    )
                    .blur(radius: ControlCenterChrome.tileEdgeHairlineGlowBlur)
                    strokeCanvas(widthMultiplier: 1, opacityMultiplier: 1)
                }
                .compositingGroup()
                .blendMode(.plusLighter)
            } else {
                strokeCanvas(widthMultiplier: 1, opacityMultiplier: 1)
            }
        }
        .allowsHitTesting(false)
    }

    private func strokeCanvas(widthMultiplier: CGFloat, opacityMultiplier: CGFloat) -> some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let samples = RoundedRectArcHairline.samples(
                edge: edge,
                in: rect,
                cornerRadius: cornerRadius,
                coverage: coverage
            )
            guard samples.count >= 2 else { return }
            let strokeW = lineWidth * widthMultiplier
            let strokeOpacity = opacity * opacityMultiplier
            for i in 0..<(samples.count - 1) {
                let s0 = samples[i]
                let s1 = samples[i + 1]
                let half0 = strokeW * s0.taper * 0.5
                let half1 = strokeW * s1.taper * 0.5
                if half0 < 0.02 && half1 < 0.02 { continue }

                let a = s0.point
                let b = s1.point
                let dx = b.x - a.x
                let dy = b.y - a.y
                let len = max(hypot(dx, dy), 0.0001)
                let nx = -dy / len
                let ny = dx / len

                var quad = Path()
                quad.move(to: CGPoint(x: a.x + nx * half0, y: a.y + ny * half0))
                quad.addLine(to: CGPoint(x: b.x + nx * half1, y: b.y + ny * half1))
                quad.addLine(to: CGPoint(x: b.x - nx * half1, y: b.y - ny * half1))
                quad.addLine(to: CGPoint(x: a.x - nx * half0, y: a.y - ny * half0))
                quad.closeSubpath()

                let fade = (s0.taper + s1.taper) * 0.5
                context.fill(quad, with: .color(Color.white.opacity(strokeOpacity * fade)))
            }
        }
    }
}

/// 磁贴上下的半透明高光缘线（画在玻璃之上；左右不加线）。
/// 直线段满强度，进入左右半圆弧后渐细渐隐，到半圆最宽的中线收尽。
struct ControlCenterTileEdgeHairlinesOverlay: View {
    var body: some View {
        if !ControlCenterChrome.tileEdgeHairlineColorless,
           ControlCenterChrome.tileEdgeHairlineOpacityVertical > 0.001
        {
            ZStack {
                // 内缘柔光反射：顶部（和底部）白晕沿弧线晕开，做出强玻璃反光。
                Capsule()
                    .strokeBorder(
                        Color.white.opacity(ControlCenterChrome.tileReflectionGlowOpacity),
                        lineWidth: ControlCenterChrome.tileReflectionGlowWidth
                    )
                    .blur(radius: ControlCenterChrome.tileReflectionGlowBlur)
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0),
                                .init(color: .clear, location: ControlCenterChrome.tileReflectionGlowFade),
                                .init(color: .white, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .allowsHitTesting(false)
                Capsule()
                    .strokeBorder(
                        Color.white.opacity(ControlCenterChrome.tileEdgeHairlineOpacityVertical),
                        lineWidth: ControlCenterChrome.tileEdgeHairlineWidth
                    )
                    // 上下满强度，向竖直中线渐隐：弧段按高度比例衰减，到半圆中线收尽；左右不出竖线。
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0),
                                .init(color: .clear, location: 0.5),
                                .init(color: .white, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .allowsHitTesting(false)
            }
            // 柔光只留在胶囊内，禁模糊向按钮矩形边界外溢出。
            .clipShape(Capsule())
            .allowsHitTesting(false)
        }
    }
}

/// 面板用偏暗磨砂：禁 clear 在浅色桌面发白。
struct ControlCenterPanelFrostedGlassView: NSViewRepresentable {
    var cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSView {
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.style = .clear
            glass.cornerRadius = cornerRadius
            // 淡黑 tint：仍能折射，但不洗成白底。
            glass.tintColor = NSColor.black.withAlphaComponent(ControlCenterChrome.panelGlassTintAlpha)
            if #available(macOS 27.0, *) {
                glass.effectIsInteractive = false
            }
            AppLog.debug("ControlCenter", "面板磨砂玻璃（遗留；雾蒙底已不用）", [
                "corner": Int(cornerRadius)
            ])
            return glass
        }
        let effect = NSVisualEffectView()
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.appearance = NSAppearance(named: .darkAqua)
        effect.wantsLayer = true
        effect.layer?.cornerRadius = cornerRadius
        effect.layer?.masksToBounds = true
        return effect
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if #available(macOS 26.0, *), let glass = nsView as? NSGlassEffectView {
            glass.cornerRadius = cornerRadius
            glass.style = .clear
            glass.tintColor = nil
            return
        }
        if let effect = nsView as? NSVisualEffectView {
            effect.layer?.cornerRadius = cornerRadius
            effect.state = .active
            effect.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

/// 磁贴底：静态磨砂（禁液态玻璃——随指针变色，无法锁未命中态）。
struct ControlCenterDesktopGlassView: NSViewRepresentable {
    var cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSView {
        if ControlCenterChrome.tileUsesLiveLiquidGlass, #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.style = .clear
            glass.cornerRadius = cornerRadius
            glass.tintColor = nil
            ControlCenterGlassInteractivity.disableInteractiveHighlight(on: glass)
            AppLog.debug("ControlCenter", "磁贴液态玻璃（不推荐）", [
                "corner": Int(cornerRadius)
            ])
            return glass
        }
        let effect = ControlCenterStaticTileFrostView(cornerRadius: cornerRadius)
        AppLog.debug("ControlCenter", "磁贴静态磨砂", [
            "corner": Int(cornerRadius),
            "tint": String(format: "%.2f", ControlCenterChrome.tileGlassTintTopOpacity),
            "liveGlass": ControlCenterChrome.tileUsesLiveLiquidGlass ? 1 : 0
        ])
        return effect
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let frost = nsView as? ControlCenterStaticTileFrostView {
            frost.applyCornerRadius(cornerRadius)
            return
        }
        if #available(macOS 26.0, *), let glass = nsView as? NSGlassEffectView {
            glass.cornerRadius = cornerRadius
            glass.style = .clear
            glass.tintColor = nil
            ControlCenterGlassInteractivity.disableInteractiveHighlight(on: glass)
        }
    }
}

/// 不随指针变色的磁贴磨砂底。
final class ControlCenterStaticTileFrostView: NSVisualEffectView {
    init(cornerRadius: CGFloat) {
        super.init(frame: .zero)
        material = .hudWindow
        blendingMode = .behindWindow
        state = .active
        isEmphasized = false
        appearance = NSAppearance(named: .darkAqua)
        wantsLayer = true
        applyCornerRadius(cornerRadius)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func applyCornerRadius(_ radius: CGFloat) {
        layer?.cornerRadius = radius
        layer?.masksToBounds = true
        isEmphasized = false
        state = .active
    }

    /// 不抢命中，避免被当成控件高亮。
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

// MARK: - 屏底弹层浅色内容 Environment

private enum BottomSheetLightContentKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// 屏底弹层内容区走浅色偏白卡片（岛上仍用深色）。
    var bottomSheetLightContent: Bool {
        get { self[BottomSheetLightContentKey.self] }
        set { self[BottomSheetLightContentKey.self] = newValue }
    }
}
