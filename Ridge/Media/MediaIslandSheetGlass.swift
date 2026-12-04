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
        AppLog.warn("Island", "媒体展开实色壳 Preference", [
            "active": next > 0.5,
            "capsule": isCapsule
        ])
    }

    private func clearIfLeftMedia(_ id: String?) {
        let isMedia = id == MediaNowPlayingWidget.manifest.id || id == LiveIslandGate.mediaID
        guard !isMedia, band > 0.5 else { return }
        band = 0
        AppLog.warn("Island", "离开媒体页，已关闭媒体展开 Preference")
    }
}

/// 岛壳填充：媒体展开与其它态一律实心黑（不再用系统 Liquid Glass）。
struct MediaIslandPanelGlassFill: View {
    let panelWidth: CGFloat
    let panelHeight: CGFloat
    let bottomRadius: CGFloat
    let outlineStyle: IslandOutlineStyle
    let fill: NSColor
    /// 历史参数：曾表示磨砂带；现仅区分日志，画法与实色相同。
    let glassBandHeight: CGFloat

    private var usesMediaExpandedChrome: Bool { glassBandHeight > 0.5 }

    var body: some View {
        ZStack {
            IslandOpaqueFillView(
                bottomRadius: bottomRadius,
                outlineStyle: outlineStyle,
                fill: fill
            )
            .frame(width: panelWidth, height: panelHeight)
            IslandTopEdgeSeal(fill: fill, width: panelWidth, height: panelHeight)
        }
        .allowsHitTesting(false)
        .onAppear {
            if usesMediaExpandedChrome {
                AppLog.warn("Island", "媒体展开实色黑底已画入岛底", [
                    "w": Int(panelWidth),
                    "h": Int(panelHeight),
                    "glass": MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect
                ])
            }
        }
        // 壳底必须跟壳宽高同帧缓动：交易里禁动画会让黑底“瞬移”成终态，
        // 看起来就是展开/收起没有动画（内容层再淡入也救不回来）。
        .animation(nil, value: usesMediaExpandedChrome)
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
