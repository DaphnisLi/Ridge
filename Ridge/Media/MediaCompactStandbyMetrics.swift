import CoreGraphics

/// 播放收起待命视觉令牌（可单测锁定）。
/// 收起只展示左封面 · 右律动；下列字号/间距令牌仍锁定防漂（无障碍与历史布局）。
/// 改封面边长须用户明确要求，并同步 `test_uiStyleLock_mediaCompactStandby`。
enum MediaCompactStandbyMetrics {
    /// 左翼封面边长；专注环须同档（见 `FocusTimerCompactMetrics.progressRingDiameter`）。
    static let artworkSide: CGFloat = 22
    /// 历史：封面 ↔ 歌名（收起已不展示歌名，数值仍锁）。
    static let leftClusterSpacing: CGFloat = 8
    /// 半岛 / 收起：律动相对右缘内缩（PRODUCT §5.2）；过大则右翼贴近刘海。
    static let equalizerTrailingInset: CGFloat = 2
    /// 历史：律动 ↔ 时长（收起已不展示时长，数值仍锁）。
    static let equalizerElapsedSpacing: CGFloat = 12
    /// 历史：满岛歌名 / 时长字号（收起已不展示，数值仍锁）。
    static let titleFontSize: CGFloat = 12
    static let elapsedFontSize: CGFloat = 13
    /// 历史：双槽半块音符字号（现改封面，数值仍锁）。
    static let wingNoteFontSize: CGFloat = 15
}
