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
        }
    }

    /// clear 玻璃 + 下层纯黑正片叠底（禁 tint 洗灰）；上 1/3 纯黑，自 1/3 → 底缘 amount 0.8。
    @ViewBuilder
    private var smokedGlassFill: some View {
        if #available(macOS 26.0, *) {
            ZStack {
                Color.clear
                    .frame(width: panelWidth, height: panelHeight)
                    .background {
                        shape
                            .fill(smokedVeilGradient)
                            .blendMode(veilBlendMode)
                            .allowsHitTesting(false)
                    }
                    .glassEffect(.clear, in: shape)
                // 顶段已是纯黑；封口只挡贴顶 AA 发丝缝，不改下段透视。
                IslandTopEdgeSeal(
                    fill: IslandTheme.notchDeviceBlack,
                    width: panelWidth,
                    height: panelHeight
                )
            }
        } else {
            solidFill
        }
    }

    /// 竖直熏黑：上段 amount=1（不透），底缘 `smokedGlassBottomAmount` 经 `pow(_, 2.4)`。
    private var smokedVeilGradient: LinearGradient {
        let solid = MediaExpandedMetrics.smokedGlassSolidHeightFraction
        let bottomOpacity = MediaExpandedMetrics.smokedGlassVeilOpacity(
            from: MediaExpandedMetrics.smokedGlassBottomAmount
        )
        return LinearGradient(
            stops: [
                .init(color: .black, location: 0),
                .init(color: .black, location: solid),
                .init(color: Color.black.opacity(bottomOpacity), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// 底缘 amount < 0.995 → 整层 multiply（上段全黑仍压成纯黑）；否则 normal。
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
