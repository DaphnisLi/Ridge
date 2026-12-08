import AppKit
import SwiftUI

/// 媒体展开卡上报：>0 表示媒体展开态岛底用实色壳（与收起/其它页同款黑底）。
enum MediaIslandSheetGlassBandKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

extension MediaExpandedMetrics {
    /// Preference 哨兵：媒体展开卡在屏。
    static let expandedPanelGlassActive: CGFloat = 1
}

/// 读取媒体展开 Preference，离开媒体页时清零。
struct MediaIslandSheetGlassBandReader: ViewModifier {
    @Binding var band: CGFloat
    let isCapsule: Bool
    let activeID: String?

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(MediaIslandSheetGlassBandKey.self, perform: applyBand)
            .onChange(of: activeID) { _, id in
                clearIfLeftMedia(id)
            }
    }

    private func applyBand(_ height: CGFloat) {
        let next = max(0, height)
        guard abs(band - next) > 0.5 else { return }
        band = next
        AppLog.warn("Island", "媒体展开壳 Preference", [
            "active": next > 0.5,
            "capsule": isCapsule,
            "glass": MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect
        ])
    }

    private func clearIfLeftMedia(_ id: String?) {
        let isMedia = id == MediaNowPlayingWidget.manifest.id || id == LiveIslandGate.mediaID
        guard !isMedia, band > 0.5 else { return }
        band = 0
        AppLog.warn("Island", "离开媒体页，已关闭媒体展开 Preference")
    }
}

/// 岛壳填充：仅音乐展开在 26+ 走 clear 玻璃 + 正片叠底纯黑熏黑；其余 / 15.2 实心黑。
struct MediaIslandPanelGlassFill: View {
    let panelWidth: CGFloat
    let panelHeight: CGFloat
    let bottomRadius: CGFloat
    let outlineStyle: IslandOutlineStyle
    let fill: NSColor
    /// >0.5 表示当前是媒体展开壳（可开 smoked glass）。
    let glassBandHeight: CGFloat

    private var usesMediaExpandedChrome: Bool { glassBandHeight > 0.5 }

    private var shape: IslandOutlineShape {
        IslandOutlineShape(style: outlineStyle, bottomRadius: bottomRadius)
    }

    var body: some View {
        Group {
            if usesMediaExpandedChrome, MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect {
                smokedGlassFill
            } else {
                solidFill
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            if usesMediaExpandedChrome {
                AppLog.warn("Island", "媒体展开岛底已画入", [
                    "w": Int(panelWidth),
                    "h": Int(panelHeight),
                    "glass": MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect,
                    "solidFrac": MediaExpandedMetrics.smokedGlassSolidHeightFraction,
                    "bottomAmount": MediaExpandedMetrics.smokedGlassBottomAmount
                ])
            }
        }
        // 壳底必须跟壳宽高同帧缓动：交易里禁动画会让黑底“瞬移”成终态。
        .animation(nil, value: usesMediaExpandedChrome)
        .animation(nil, value: MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect)
    }

    private var solidFill: some View {
        ZStack {
            IslandOpaqueFillView(
                bottomRadius: bottomRadius,
                outlineStyle: outlineStyle,
                fill: fill
            )
            .frame(width: panelWidth, height: panelHeight)
            IslandTopEdgeSeal(fill: fill, width: panelWidth, height: panelHeight)
            // 15.2 媒体展开也走实心黑；底缘透明无色，不画白描边。
            if usesMediaExpandedChrome {
                bottomHairline
            }
        }
    }

    /// 整岛 clear 玻璃在下，产品熏黑曲线盖在上（折射≠改淡黑色）。
    @ViewBuilder
    private var smokedGlassFill: some View {
        if #available(macOS 26.0, *) {
            ZStack {
                Color.clear
                    .frame(width: panelWidth, height: panelHeight)
                    .glassEffect(.clear, in: shape)
                // 熏黑曲线锁定：上 1/3 amount=1 → 底缘 0.8；multiply 压在玻璃上，颜色不发白。
                shape
                    .fill(smokedVeilGradient)
                    .frame(width: panelWidth, height: panelHeight)
                    .blendMode(veilBlendMode)
                    .allowsHitTesting(false)
                IslandTopEdgeSeal(
                    fill: IslandTheme.notchDeviceBlack,
                    width: panelWidth,
                    height: panelHeight
                )
                bottomHairline
            }
            .onAppear {
                AppLog.warn("Island", "媒体展开 smoked glass（黑曲线锁定）", [
                    "solidFrac": MediaExpandedMetrics.smokedGlassSolidHeightFraction,
                    "bottomAmount": MediaExpandedMetrics.smokedGlassBottomAmount,
                    "bottomVeil": MediaExpandedMetrics.smokedGlassVeilOpacity(
                        from: MediaExpandedMetrics.smokedGlassBottomAmount
                    ),
                    "blend": veilBlendMode == .multiply ? "multiply" : "normal"
                ])
            }
        } else {
            solidFill
        }
    }

    /// 底缘透明无色：不画白/有色描边（靠玻璃本身）。
    @ViewBuilder
    private var bottomHairline: some View {
        if !MediaExpandedMetrics.expandedBottomHairlineColorless,
           MediaExpandedMetrics.expandedBottomHairlineOpacity > 0.001
        {
            FadingArcHairlineStroke(
                edge: .bottom,
                cornerRadius: bottomRadius,
                coverage: MediaExpandedMetrics.expandedBottomHairlineCornerCoverage,
                lineWidth: MediaExpandedMetrics.expandedBottomHairlineWidth,
                opacity: MediaExpandedMetrics.expandedBottomHairlineOpacity
            )
            .frame(width: panelWidth, height: panelHeight)
            .allowsHitTesting(false)
        }
    }

    /// 竖直熏黑（产品锁定）：amount 1 @上 1/3 → amount 0.8 @底；经 `pow(_, 2.4)`。
    private var smokedVeilGradient: LinearGradient {
        let solid = MediaExpandedMetrics.smokedGlassSolidHeightFraction
        let mid = solid + (1 - solid) * 0.5
        let midAmount = 1 - (1 - MediaExpandedMetrics.smokedGlassBottomAmount) * 0.5
        let midOpacity = MediaExpandedMetrics.smokedGlassVeilOpacity(from: midAmount)
        let bottomOpacity = MediaExpandedMetrics.smokedGlassVeilOpacity(
            from: MediaExpandedMetrics.smokedGlassBottomAmount
        )
        return LinearGradient(
            stops: [
                .init(color: .black, location: 0),
                .init(color: .black, location: solid),
                .init(color: Color.black.opacity(midOpacity), location: mid),
                .init(color: Color.black.opacity(bottomOpacity), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// 底缘 amount < 0.995 → multiply；上段全黑仍压成纯黑。
    private var veilBlendMode: BlendMode {
        MediaExpandedMetrics.smokedGlassBottomAmount
            >= MediaExpandedMetrics.smokedGlassNormalBlendAmountFloor
            ? .normal
            : .multiply
    }
}

/// 刘海态岛顶实色条：盖住 Shape AA 透出的桌面发丝缝。
struct IslandTopEdgeSeal: View {
    let fill: NSColor
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        Color(nsColor: fill)
            .frame(width: width, height: IslandChrome.topEdgeSealHeight)
            .frame(width: width, height: height, alignment: .top)
            .allowsHitTesting(false)
    }
}
