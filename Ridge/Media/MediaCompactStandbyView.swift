import AppKit
import SwiftUI

/// 播放中常驻小岛：左封面 · 右律动（不展示歌名与时长）；双槽一侧同为封面+律动。
/// 半岛双槽时，指针落在本翼 → 内容切换为精简展开态（封面+歌名+进度+控制），
/// 与会议半翼 hover 入会行同口径：覆盖而非追加。
struct MediaCompactStandbyView: View {
    let title: String
    let artwork: NSImage?
    let elapsedText: String
    let isPlaying: Bool
    /// 进度（0...1）；用于 hover 展开态的进度条。
    var progress: Double = 0
    /// 剩余时长（"-1:28" 之类）；用于 hover 展开态右侧。
    var durationText: String = ""
    /// 设置样张可关，避免 TimelineView 拖垮设置窗。
    var animatedEqualizer: Bool = true
    /// 双槽一侧：左翼内容（封面+律动）。
    var flushSide: IslandFlushWingStyle.Side? = nil
    /// 真岛双槽：只画内容，不套黑胶囊（岛壳已黑；再套会叠成下方一条）。
    var bareWingContent: Bool = false
    /// 播放/暂停回调（hover 展开态的控制按钮）。
    var onTogglePlay: (() -> Void)? = nil

    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandHoverWingSide) private var hoverWingSide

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

    /// 半岛悬停展开态：指针落在本翼 + 有内容可展（有歌名且在播）。
    private var showsFlushHoverExpand: Bool {
        guard let flushSide else { return false }
        return hoverWingSide == flushSide && !title.isEmpty
    }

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

        // 半岛 Media 半翼：hover 本翼时不原地切换精简展开态（歌名+进度+时长是全岛 Media 的职责，
        // 不应在半翼壳层上闪一下再被全岛覆盖），保持封面+律动，由 IslandBody 壳层异步接管全岛展开。
        // 贴刘海侧 2pt 空隙由 islandBareFlushWingContent 统一提供（与 Meeting 右翼镜像对称），
        // 禁止再额外给均衡器条加 trailing padding。
        let idleRow = HStack(spacing: 0) {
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
        }

        let shapedRow = idleRow
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onChange(of: showsFlushHoverExpand) { _, expands in
                // 半岛 media 半翼 hover → 切 fullMedia 玻璃面板（壳层统一管理）。
                // 退出 hover 后由 IslandController 自动 collapse 回 dual。
                if expands {
                    Task { @MainActor in
                        _ = MediaCompactPresence.openExpandedPanel(reason: "dualHoverMedia")
                    }
                }
            }

        if bare {
            return AnyView(shapedRow.islandBareFlushWingContent(side: flushSide ?? .leading))
        }
        return AnyView(
            IslandFlushWingCapsule(side: flushSide ?? .leading) { shapedRow }
        )
    }

    /// 半岛 hover 展开态：小封面 + 歌名（单行 truncate）+ 进度条 + 剩余时长。
    /// 控制按钮走 tap（整行 = 播放/暂停）。32pt 高内紧凑排布。
    private var flushHoverExpandedRow: some View {
        let smallArtwork: CGFloat = 22
        return HStack(spacing: 8) {
            // 小封面
            ZStack {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.white.opacity(0.12))
                if let artwork {
                    Image(nsImage: artwork)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: smallArtwork, height: smallArtwork)
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.7))
                }
            }
            .frame(width: smallArtwork, height: smallArtwork)

            // 中：歌名 + 进度（垂直堆叠）
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                progressThinBar
            }

            // 右：剩余时长
            Text(durationText.isEmpty ? elapsedText : durationText)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.6))
                .monospacedDigit()
                .lineLimit(1)
        }
    }

    /// 3pt 细进度条：半岛 hover 展开态专用，颜色跟随律动主色。
    private var progressThinBar: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.22))
                Capsule()
                    .fill(Color.white.opacity(0.9))
                    .frame(width: max(0, min(w, w * progress)))
            }
        }
        .frame(height: 3)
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