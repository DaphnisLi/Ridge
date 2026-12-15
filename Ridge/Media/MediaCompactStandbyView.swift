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
    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight

    /// 律动跟封面最多三主色；切歌封面未到时沿用上一首调色板。
    private var equalizerPalette: [NSColor] {
        MediaArtworkAccent.stickyPalette(from: artwork)
    }
    private var artworkAccentToken: Int {
        MediaArtworkAccent.paletteToken(
            for: MediaArtworkAccent.stickyPalette(from: artwork)
        )
    }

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
            MediaRhythmEqualizerBars(
                isPlaying: isPlaying,
                colors: equalizerPalette,
                animated: animatedEqualizer,
                style: .compact
            )
            .id(artworkAccentToken)
            .transaction { $0.animation = nil }
            .padding(.trailing, MediaCompactStandbyMetrics.equalizerTrailingInset)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityCaption)

        if bare {
            return AnyView(row.islandBareFlushWingContent(side: flushSide ?? .leading))
        }
        return AnyView(
            IslandFlushWingCapsule(side: flushSide ?? .leading) { row }
        )
    }

    /// 满岛收起：左封面 | 刘海中空 | 右律动；两侧内容贴刘海 2pt，壳宽与 `NotchGeometry.mediaCompactPanelWidth` 同口径。
    /// 库卡预览走 `islandLibraryRowWidth` 定宽行；禁止 GeometryReader（父级 fixedSize 下会得 0 宽）。
    private var fullStandbyBody: some View {
        IslandNotchWingTipRow(
            centerClearWidth: IslandChrome.wingTipCenterClearWidth(
                notchWidth: envNotchWidth,
                isCapsulePresentation: usesCapsulePresentation
            ),
            height: NotchGeometry.compactPanelHeight(notchHeight: envNotchHeight)
        ) {
            artworkThumb
        } right: {
            MediaRhythmEqualizerBars(
                isPlaying: isPlaying,
                colors: equalizerPalette,
                animated: animatedEqualizer,
                style: .compact
            )
            .id(artworkAccentToken)
            .transaction { $0.animation = nil }
        }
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