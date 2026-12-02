import AppKit
import SwiftUI

/// 媒体展开卡上报：>0 表示整岛启用 Liquid Glass（仅音乐展开态）。
enum MediaIslandSheetGlassBandKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

extension MediaExpandedMetrics {
    /// Preference 哨兵：媒体展开卡在屏即整岛玻璃（与列表是否打开无关）。
    static let expandedPanelGlassActive: CGFloat = 1
}

/// 读取媒体展开玻璃 Preference，离开媒体页时清零。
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
        AppLog.info("Island", "媒体展开 Liquid Glass 状态", [
            "active": next > 0.5,
            "capsule": isCapsule
        ])
    }

    private func clearIfLeftMedia(_ id: String?) {
        let isMedia = id == MediaNowPlayingWidget.manifest.id || id == LiveIslandGate.mediaID
        guard !isMedia, band > 0.5 else { return }
        band = 0
        AppLog.debug("Island", "离开媒体页，已关闭 Liquid Glass")
    }
}

/// 岛壳填充：媒体展开时整岛官方 Liquid Glass；其它态保持不透明黑底。
/// 禁止再叠 NSVisualEffect；仅音乐展开态启用。
struct MediaIslandPanelGlassFill: View {
    let panelWidth: CGFloat
    let panelHeight: CGFloat
    let bottomRadius: CGFloat
    let outlineStyle: IslandOutlineStyle
    let fill: NSColor
    /// >0.5 → 整岛玻璃；否则实心黑底。
    let glassBandHeight: CGFloat

    private var usesLiquidGlass: Bool { glassBandHeight > 0.5 }

    private var outline: IslandOutlineShape {
        IslandOutlineShape(style: outlineStyle, bottomRadius: bottomRadius)
    }

    var body: some View {
        Group {
            if usesLiquidGlass {
                let solidH = panelHeight * MediaExpandedMetrics.expandedGlassTopSolidRatio
                let featherH = panelHeight * MediaExpandedMetrics.expandedGlassTopFeatherRatio
                // 羽化 mask：白=保留 AppKit device 黑，清=露出下半玻璃。
                let maskStops = zip(
                    MediaExpandedMetrics.expandedGlassTopFeatherStopOpacities,
                    MediaExpandedMetrics.expandedGlassTopFeatherStopLocations
                ).map { opacity, location in
                    Gradient.Stop(color: Color.white.opacity(opacity), location: location)
                }
                ZStack {
                    // 下半玻璃感：clear 比 regular 透；禁止黑 tint 把透视闷掉。
                    GlassEffectContainer {
                        Color.clear
                            .frame(width: panelWidth, height: panelHeight)
                            .glassEffect(
                                MediaExpandedMetrics.expandedGlassUsesClearVariant
                                    ? .clear
                                    : .regular,
                                in: outline
                            )
                    }
                    // 顶段必须用 OpaqueFill + notchDeviceBlack：SwiftUI Color 经透明窗会被抬灰。
                    IslandOpaqueFillView(
                        bottomRadius: bottomRadius,
                        outlineStyle: outlineStyle,
                        fill: IslandTheme.notchDeviceBlack
                    )
                    .mask {
                        VStack(spacing: 0) {
                            Rectangle()
                                .fill(Color.white)
                                .frame(height: solidH)
                            LinearGradient(
                                stops: maskStops,
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: featherH)
                            Spacer(minLength: 0)
                        }
                        .frame(width: panelWidth, height: panelHeight, alignment: .top)
                    }
                    .frame(width: panelWidth, height: panelHeight)
                    .allowsHitTesting(false)
                }
                .frame(width: panelWidth, height: panelHeight)
                .allowsHitTesting(false)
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
    }
}
