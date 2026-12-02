import AppKit
import SwiftUI

/// 媒体展开卡上报：>0 表示整岛启用黑磨砂（仅音乐展开态）。
enum MediaIslandSheetGlassBandKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

extension MediaExpandedMetrics {
    /// Preference 哨兵：媒体展开卡在屏即整岛磨砂。
    static let expandedPanelGlassActive: CGFloat = 1
}

/// 读取媒体展开磨砂 Preference，离开媒体页时清零。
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
        AppLog.warn("Island", "媒体展开黑磨砂 Preference", [
            "active": next > 0.5,
            "capsule": isCapsule
        ])
    }

    private func clearIfLeftMedia(_ id: String?) {
        let isMedia = id == MediaNowPlayingWidget.manifest.id || id == LiveIslandGate.mediaID
        guard !isMedia, band > 0.5 else { return }
        band = 0
        AppLog.warn("Island", "离开媒体页，已关闭黑磨砂 Preference")
    }
}

/// 岛壳填充：媒体展开 = 一块深色 Liquid Glass；其它态实心黑。
/// 控件不要塞进 `GlassEffectContainer`（会把底栏钮粘成一团）。
struct MediaIslandPanelGlassFill: View {
    let panelWidth: CGFloat
    let panelHeight: CGFloat
    let bottomRadius: CGFloat
    let outlineStyle: IslandOutlineStyle
    let fill: NSColor
    let glassBandHeight: CGFloat

    private var usesFrostedGlass: Bool { glassBandHeight > 0.5 }

    private var outline: IslandOutlineShape {
        IslandOutlineShape(style: outlineStyle, bottomRadius: bottomRadius)
    }

    private var mediaGlass: Glass {
        .regular
            .tint(Color.black.opacity(MediaExpandedMetrics.expandedFrostedTintAlpha))
            .interactive(MediaExpandedMetrics.expandedFrostedGlassInteractive)
    }

    var body: some View {
        // 磨砂 ↔ 实心黑必须瞬时替换；跟壳弹簧交叉淡入会叠出幻影。
        Group {
            if usesFrostedGlass {
                ZStack {
                    Color.clear
                        .frame(width: panelWidth, height: panelHeight)
                        .glassEffect(mediaGlass, in: outline)
                    // 可选轻纱；厚纱会把玻璃盖成实心黑。
                    if MediaExpandedMetrics.expandedFrostedIdleVeilAlpha > 0.01 {
                        Color.black.opacity(MediaExpandedMetrics.expandedFrostedIdleVeilAlpha)
                            .frame(width: panelWidth, height: panelHeight)
                            .clipShape(outline)
                    }
                    // 上浓下淡，压歌名区对比度。
                    LinearGradient(
                        colors: [
                            Color.black.opacity(MediaExpandedMetrics.expandedFrostedGradientTopAlpha),
                            Color.black.opacity(MediaExpandedMetrics.expandedFrostedGradientBottomAlpha)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(width: panelWidth, height: panelHeight)
                    .clipShape(outline)
                }
                .allowsHitTesting(false)
                .onAppear {
                    AppLog.warn("Island", "媒体深色 Liquid Glass 已画入岛底", [
                        "w": Int(panelWidth),
                        "h": Int(panelHeight),
                        "tint": MediaExpandedMetrics.expandedFrostedTintAlpha,
                        "interactive": MediaExpandedMetrics.expandedFrostedGlassInteractive,
                        "idleVeil": MediaExpandedMetrics.expandedFrostedIdleVeilAlpha,
                        "topAlpha": MediaExpandedMetrics.expandedFrostedGradientTopAlpha
                    ])
                }
            } else {
                IslandOpaqueFillView(
                    bottomRadius: bottomRadius,
                    outlineStyle: outlineStyle,
                    fill: fill
                )
                .frame(width: panelWidth, height: panelHeight)
                .allowsHitTesting(false)
            }
        }
        .animation(nil, value: usesFrostedGlass)
        .transaction { $0.animation = nil }
    }
}
