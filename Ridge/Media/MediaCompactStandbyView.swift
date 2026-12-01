import AppKit
import SwiftUI

/// 播放中常驻小岛：左封面 · 右律动（不展示歌名与时长）；双槽一侧同为封面+律动。
struct MediaCompactStandbyView: View {
    let title: String
    let artwork: NSImage?
    let elapsedText: String
    let isPlaying: Bool
    /// 设置样张可关，避免 TimelineView 拖垮设置窗。
    var animatedEqualizer: Bool = true
    /// 双槽一侧：左翼内容（封面+律动）。
    var flushSide: IslandFlushWingStyle.Side? = nil
    /// 真岛双槽：只画内容，不套黑胶囊（岛壳已黑；再套会叠成下方一条）。
    var bareWingContent: Bool = false

    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation

    /// 律动跟封面主色；切歌封面未到时沿用上一首（粘性，不闪回默认色）。
    private var artworkAccent: NSColor { MediaArtworkAccent.stickyColor(from: artwork) }
    private var equalizerTint: Color { Color(nsColor: artworkAccent) }
    private var artworkAccentToken: Int { MediaArtworkAccent.token(for: artworkAccent) }

    private var artworkSide: CGFloat { MediaCompactStandbyMetrics.artworkSide }

    var body: some View {
        if flushSide != nil {
            wingLeadContent(bare: bareWingContent)
        } else {
            // 刘海 / 胶囊共用连续排布。禁止 GeometryReader：父级 fixedSize 下易得 0 宽，封面与律动会被裁没。
            fullStandbyBody
        }
    }

    private func wingLeadContent(bare: Bool) -> some View {
        let spacer = bare
            ? IslandFlushWingStyle.bareContentSpacerMin
            : CGFloat(4)
        let row = HStack(spacing: 0) {
            artworkThumb
            Spacer(minLength: spacer)
            MediaCompactEqualizerBars(
                isPlaying: isPlaying,
                tint: equalizerTint,
                animated: animatedEqualizer
            )
            .id(artworkAccentToken)
            .transaction { $0.animation = nil }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityCaption)

        if bare {
            return AnyView(row.islandBareFlushWingContent())
        }
        return AnyView(
            IslandFlushWingCapsule(side: flushSide ?? .leading) { row }
        )
    }

    /// 满岛收起：左封面 · 右律动；中间 Spacer 留给刘海/留白。
    private var fullStandbyBody: some View {
        HStack(spacing: 0) {
            artworkThumb
            Spacer(minLength: MediaCompactStandbyMetrics.leftClusterSpacing)
            MediaCompactEqualizerBars(
                isPlaying: isPlaying,
                tint: equalizerTint,
                animated: animatedEqualizer
            )
            .id(artworkAccentToken)
            .transaction { $0.animation = nil }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .onAppear {
            AppLog.debug("Media", "收起态：封面+律动", [
                "playing": isPlaying,
                "hasArtwork": artwork != nil,
                "capsule": usesCapsulePresentation,
                "accent": artworkAccentToken
            ])
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityCaption)
    }

    /// 设置预览用假数据；仅当前选中的「正在播放」Tab 开动画。
    static func previewSample(animatedEqualizer: Bool = true) -> MediaCompactStandbyView {
        MediaCompactStandbyView(
            title: L10n.Media.previewSampleTitle,
            artwork: MediaIslandCardView.previewArtwork,
            elapsedText: L10n.Media.previewStandbyBadge,
            isPlaying: true,
            animatedEqualizer: animatedEqualizer
        )
    }

    private var accessibilityCaption: String {
        let name = title.isEmpty ? L10n.Media.widgetName : title
        return "\(name)，\(elapsedText)"
    }

    private var artworkThumb: some View {
        let side = artworkSide
        return ZStack {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color.white.opacity(0.12))
            if let artwork {
                Image(nsImage: artwork)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: side, height: side)
                    .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: max(10, side * 0.45), weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.7))
            }
        }
        .frame(width: side, height: side)
    }

    /// 从快照格式化为 `02:14`（分钟补零）。
    static func formatElapsed(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "00:00" }
        let total = Int(seconds.rounded(.down))
        let m = total / 60
        let s = total % 60
        return String(format: "%02d:%02d", m, s)
    }
}


/// 收起态右侧三柱律动：播放跳动，暂停静止。
struct MediaCompactEqualizerBars: View {
    let isPlaying: Bool
    let tint: Color
    var animated: Bool = true

    private let periods: [Double] = [0.55, 0.38, 0.62]
    private let minHeights: [CGFloat] = [5, 9, 5]
    private let maxHeights: [CGFloat] = [10, 14, 10]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !isPlaying || !animated)) { context in
            HStack(alignment: .center, spacing: 2.5) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(tint)
                        .frame(width: 2.5, height: height(for: index, at: context.date))
                }
            }
            .frame(width: 12, height: 14, alignment: .center)
        }
        .accessibilityHidden(true)
    }

    private func height(for index: Int, at date: Date) -> CGFloat {
        if !animated {
            return (minHeights[index] + maxHeights[index]) * 0.5
        }
        guard isPlaying else { return minHeights[index] }
        let t = date.timeIntervalSinceReferenceDate
        let phase = sin(t * (.pi * 2 / periods[index]) + Double(index) * 1.35)
        let normalized = (phase + 1) * 0.5
        return minHeights[index] + (maxHeights[index] - minHeights[index]) * normalized
    }
}
