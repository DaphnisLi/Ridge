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
    /// 单颗钮内容区最低高（电量 / 倒计时预设等）。
    static let tileMinHeight: CGFloat = 48
    /// 快捷磁贴行最低高（略含内边，整体偏矮）。
    static let tileRowMinHeight: CGFloat = 56
    static let gridSpacing: CGFloat = 10
    static let sectionSpacing: CGFloat = 10
    static let contentInset: CGFloat = 12
    static let bottomSheetHeight: CGFloat = 200

    // MARK: - 面板雾蒙黑（极淡朦胧；禁卡片外形 / 硬圆角）

    /// 禁止整板磨砂块、圆角裁切等可辨外形。
    static let panelFogUsesHardShape = false
    /// 窗外缘透明羽化余量，避免模糊被窗框裁成硬边。
    static let panelFogBleed: CGFloat = 40
    /// 整板极淡底罩（几乎看不见；兼作吞点击，禁全透明穿透）。
    static let panelFogBaseOpacity: CGFloat = 0.04
    /// 雾扩散模糊。
    static let panelFogBlur: CGFloat = 48
    /// 径向雾中心（叠在底罩上，仍极淡）。
    static let panelFogCenterOpacity: CGFloat = 0.06
    static let panelFogMidOpacity: CGFloat = 0.025
    static let panelFogOuterOpacity: CGFloat = 0.0
    /// 雾半径相对短边倍率（须在窗缘前收尽）。
    static let panelFogRadiusFactor: CGFloat = 0.7
    /// 面板范围内吞点击（含缝隙），禁止穿透下层 App。
    static let panelAbsorbsClicksInBounds = true
    /// 遗留：旧整板玻璃 tint（雾蒙底不再用硬玻璃块）。
    static let panelGlassTintAlpha: CGFloat = 0.0
    static let panelHazeOpacity: CGFloat = 0.0

    // MARK: - 磁贴熏黑（相对音乐底缘 veil，比面板更深）

    static var tileSmokeAmount: Double {
        MediaExpandedMetrics.smokedGlassBottomAmount
    }

    /// 相对音乐底缘 veil：约 0.22，磁贴偏淡（未命中态）。
    static let tileSmokeOpacityScale: Double = 0.22

    static var tileSmokeOpacity: Double {
        MediaExpandedMetrics.smokedGlassVeilOpacity(from: tileSmokeAmount) * tileSmokeOpacityScale
    }

    // MARK: - 缘线（透明无色；对齐音乐展开底缘）

    /// 磁贴缘线透明无色（禁白色/有色描边）。
    static let tileEdgeHairlineColorless = true
    static let tileEdgeHairlineWidth: CGFloat = 0.7
    static let tileEdgeHairlineCornerCoverage: CGFloat = 1.0
    static let tileEdgeHairlineTapersOnlyOnArc = true
    /// 遗留：有色高光已关。
    static let tileEdgeHairlineGlassLike = false
    static let tileEdgeHairlineGlowWidthScale: CGFloat = 2.4
    static let tileEdgeHairlineGlowOpacityScale: CGFloat = 0.32
    static let tileEdgeHairlineGlowBlur: CGFloat = 1.1
    /// 有色描边已关闭；钉 0 防回退成白线。
    static let tileEdgeHairlineOpacityVertical: CGFloat = 0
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
    /// 倒计时二级面板估算高度（仅兜底）。
    static var estimatedCountdownPanelHeight: CGFloat { 240 }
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
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// 面板根视图：空白缝隙也吞点击，禁止穿透到下层 App。
final class ControlCenterHitAbsorbingView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard ControlCenterChrome.panelAbsorbsClicksInBounds else {
            return super.hitTest(point)
        }
        guard bounds.contains(point) else { return nil }
        // 优先子视图；缝隙无命中时由本视图吞掉。
        return super.hitTest(point) ?? self
    }

    override var acceptsFirstResponder: Bool { true }

    override func mouseDown(with event: NSEvent) {
        // 缝隙点击：吞掉，不转发到浏览器等下层窗口。
        AppLog.debug("ControlCenter", "面板缝隙吞点击", [
            "x": Int(event.locationInWindow.x),
            "y": Int(event.locationInWindow.y)
        ])
    }
}

/// 面板背后：极淡朦胧黑（几乎看不见）+ 可命中底罩（禁穿透）。
struct ControlCenterPanelWashBackground: View {
    var body: some View {
        GeometryReader { geo in
            let radius = min(geo.size.width, geo.size.height)
                * 0.5
                * ControlCenterChrome.panelFogRadiusFactor
            ZStack {
                // 整板极淡底：既朦胧，又让 AppKit 不把缝隙当全透明穿透。
                Color.black.opacity(ControlCenterChrome.panelFogBaseOpacity)
                RadialGradient(
                    colors: [
                        Color.black.opacity(ControlCenterChrome.panelFogCenterOpacity),
                        Color.black.opacity(ControlCenterChrome.panelFogMidOpacity),
                        Color.black.opacity(ControlCenterChrome.panelFogOuterOpacity)
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: radius
                )
                .blur(radius: ControlCenterChrome.panelFogBlur)
                .allowsHitTesting(false)
                RadialGradient(
                    colors: [
                        Color.black.opacity(ControlCenterChrome.panelFogCenterOpacity * 0.5),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: radius * 1.15
                )
                .blur(radius: ControlCenterChrome.panelFogBlur * 1.35)
                .allowsHitTesting(false)
            }
            // 故意不 clipShape：外形必须看不出来；底罩可命中。
            .contentShape(Rectangle())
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

/// 控制中心磁贴 / 按钮：胶囊椭圆（两端半圆）+ 桌面玻璃 + multiply 熏黑 + 玻璃质缘线。
struct ControlCenterClearGlassBackground: View {
    var body: some View {
        GeometryReader { geo in
            let radius = min(geo.size.width, geo.size.height) * 0.5
            ZStack {
                ControlCenterDesktopGlassView(cornerRadius: radius)
                    .allowsHitTesting(false)
                Capsule()
                    .fill(Color.black.opacity(ControlCenterChrome.tileSmokeOpacity))
                    .blendMode(.multiply)
                    .allowsHitTesting(false)
                // 缘线透明无色：不叠白/有色描边（对齐音乐展开）。
                if !ControlCenterChrome.tileEdgeHairlineColorless,
                   ControlCenterChrome.tileEdgeHairlineOpacityVertical > 0.001
                {
                    ControlCenterTileEdgeHairlines(cornerRadius: radius)
                }
            }
            .clipShape(Capsule())
            .allowsHitTesting(false)
        }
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

/// 四边沿弧白细线（直线等宽，仅弧段渐隐）。
private struct ControlCenterTileEdgeHairlines: View {
    var cornerRadius: CGFloat

    var body: some View {
        let coverage = ControlCenterChrome.tileEdgeHairlineCornerCoverage
        let line = ControlCenterChrome.tileEdgeHairlineWidth
        ZStack {
            FadingArcHairlineStroke(
                edge: .top,
                cornerRadius: cornerRadius,
                coverage: coverage,
                lineWidth: line,
                opacity: ControlCenterChrome.tileEdgeHairlineOpacityVertical
            )
            FadingArcHairlineStroke(
                edge: .bottom,
                cornerRadius: cornerRadius,
                coverage: coverage,
                lineWidth: line,
                opacity: ControlCenterChrome.tileEdgeHairlineOpacityVertical
            )
            FadingArcHairlineStroke(
                edge: .leading,
                cornerRadius: cornerRadius,
                coverage: coverage,
                lineWidth: line,
                opacity: ControlCenterChrome.tileEdgeHairlineOpacityHorizontal
            )
            FadingArcHairlineStroke(
                edge: .trailing,
                cornerRadius: cornerRadius,
                coverage: coverage,
                lineWidth: line,
                opacity: ControlCenterChrome.tileEdgeHairlineOpacityHorizontal
            )
        }
        .allowsHitTesting(false)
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
            "smoke": String(format: "%.3f", ControlCenterChrome.tileSmokeOpacity),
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
