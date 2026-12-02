import CoreGraphics
import Foundation

/// 媒体律动条视觉与运动令牌（展开 / 收起共用；可单测锁定）。
enum MediaRhythmEqualizerMetrics {
    /// 展开柱数：奇数便于「中间高」。
    static let expandedBarCount: Int = 7
    /// 收起柱数：PRODUCT §5.2.1 ≈ 展开的 2/3（7→5）。
    static let compactBarCount: Int = 5
    /// 兼容旧名：指展开柱数。
    static var barCount: Int { expandedBarCount }
    /// 封面取色上限。
    static let paletteMaxColors: Int = 3

    // MARK: - 展开态尺寸

    /// PRODUCT §5.2.1：柱条偏细。
    static let expandedBarWidth: CGFloat = 2
    static let expandedBarSpacing: CGFloat = 2
    static let expandedIdleHeight: CGFloat = 7
    static let expandedMaxHeight: CGFloat = 22
    static let expandedFrameHeight: CGFloat = 22

    // MARK: - 收起态尺寸

    /// PRODUCT §5.2.1：柱条偏细。
    static let compactBarWidth: CGFloat = 1.8
    static let compactBarSpacing: CGFloat = 1.8
    static let compactIdleHeight: CGFloat = 5
    static let compactMaxHeight: CGFloat = 14
    static let compactFrameHeight: CGFloat = 14

    /// 展开播放包络（中间高、两侧低），长度须 = `expandedBarCount`。
    static let expandedPlayingEnvelope: [CGFloat] = [0.32, 0.52, 0.78, 1.0, 0.78, 0.52, 0.32]
    /// 展开各柱相位周期（秒）。
    static let expandedPeriods: [Double] = [0.72, 0.48, 0.90, 0.40, 0.85, 0.52, 0.68]

    /// 收起播放包络，长度须 = `compactBarCount`。
    static let compactPlayingEnvelope: [CGFloat] = [0.35, 0.62, 1.0, 0.62, 0.35]
    /// 收起各柱相位周期（秒）。
    static let compactPeriods: [Double] = [0.72, 0.48, 0.40, 0.52, 0.68]

    /// 兼容旧名。
    static var playingEnvelope: [CGFloat] { expandedPlayingEnvelope }
    static var periods: [Double] { expandedPeriods }

    /// 系统音量 → 律动幅度：静音仍有轻微起伏，满音量满幅。
    static let minAmplitudeScale: CGFloat = 0.28
    static let maxAmplitudeScale: CGFloat = 1.0
    /// 律动能量下限（相对包络），避免某柱完全塌平。
    static let minEnergy: CGFloat = 0.35

    static var expandedFrameWidth: CGFloat {
        frameWidth(
            barCount: expandedBarCount,
            barWidth: expandedBarWidth,
            spacing: expandedBarSpacing
        )
    }

    static var compactFrameWidth: CGFloat {
        frameWidth(
            barCount: compactBarCount,
            barWidth: compactBarWidth,
            spacing: compactBarSpacing
        )
    }

    static func frameWidth(barCount: Int, barWidth: CGFloat, spacing: CGFloat) -> CGFloat {
        CGFloat(barCount) * barWidth + CGFloat(max(0, barCount - 1)) * spacing
    }

    /// 兼容旧签名（按展开柱数）。
    static func frameWidth(barWidth: CGFloat, spacing: CGFloat) -> CGFloat {
        frameWidth(barCount: expandedBarCount, barWidth: barWidth, spacing: spacing)
    }

    static func amplitudeScale(volume: Double) -> CGFloat {
        let v = CGFloat(min(1, max(0, volume)))
        return minAmplitudeScale + (maxAmplitudeScale - minAmplitudeScale) * v
    }

    static func barCount(for styleIsExpanded: Bool) -> Int {
        styleIsExpanded ? expandedBarCount : compactBarCount
    }

    static func playingEnvelope(for styleIsExpanded: Bool) -> [CGFloat] {
        styleIsExpanded ? expandedPlayingEnvelope : compactPlayingEnvelope
    }

    static func periods(for styleIsExpanded: Bool) -> [Double] {
        styleIsExpanded ? expandedPeriods : compactPeriods
    }
}
