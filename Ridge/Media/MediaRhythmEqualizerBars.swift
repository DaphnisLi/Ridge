import AppKit
import SwiftUI

/// 媒体律动条：播放时中间高两侧低并跟系统音量调幅度；暂停齐平静止；颜色取封面最多 3 主色。
struct MediaRhythmEqualizerBars: View {
    enum Style {
        case expanded
        case compact
    }

    let isPlaying: Bool
    /// 封面占比主色（1…3）；按色相已排好时左→右渐变更顺。
    let colors: [NSColor]
    var animated: Bool = true
    var style: Style = .compact

    private var isExpanded: Bool { style == .expanded }

    private var barCount: Int {
        MediaRhythmEqualizerMetrics.barCount(for: isExpanded)
    }

    private var barWidth: CGFloat {
        isExpanded
            ? MediaRhythmEqualizerMetrics.expandedBarWidth
            : MediaRhythmEqualizerMetrics.compactBarWidth
    }

    private var spacing: CGFloat {
        isExpanded
            ? MediaRhythmEqualizerMetrics.expandedBarSpacing
            : MediaRhythmEqualizerMetrics.compactBarSpacing
    }

    private var idleHeight: CGFloat {
        isExpanded
            ? MediaRhythmEqualizerMetrics.expandedIdleHeight
            : MediaRhythmEqualizerMetrics.compactIdleHeight
    }

    private var maxHeight: CGFloat {
        isExpanded
            ? MediaRhythmEqualizerMetrics.expandedMaxHeight
            : MediaRhythmEqualizerMetrics.compactMaxHeight
    }

    private var frameWidth: CGFloat {
        isExpanded
            ? MediaRhythmEqualizerMetrics.expandedFrameWidth
            : MediaRhythmEqualizerMetrics.compactFrameWidth
    }

    private var frameHeight: CGFloat {
        isExpanded
            ? MediaRhythmEqualizerMetrics.expandedFrameHeight
            : MediaRhythmEqualizerMetrics.compactFrameHeight
    }

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 24.0,
                paused: !isPlaying || !animated
            )
        ) { context in
            let volume = SoundDeviceService.masterOutputVolume()
            let amplitude = MediaRhythmEqualizerMetrics.amplitudeScale(volume: volume)
            HStack(alignment: .center, spacing: spacing) {
                ForEach(0..<barCount, id: \.self) { index in
                    Capsule()
                        .fill(barColor(at: index))
                        .frame(
                            width: barWidth,
                            height: height(for: index, at: context.date, amplitude: amplitude)
                        )
                }
            }
            .frame(width: frameWidth, height: frameHeight, alignment: .center)
        }
        .accessibilityHidden(true)
    }

    private func barColor(at index: Int) -> Color {
        let palette = colors.isEmpty ? [MediaArtworkAccent.fallback] : colors
        if palette.count == 1 {
            return Color(nsColor: palette[0])
        }
        let t = CGFloat(index) / CGFloat(max(barCount - 1, 1))
        let scaled = t * CGFloat(palette.count - 1)
        let i = Int(floor(scaled))
        let j = min(i + 1, palette.count - 1)
        let local = scaled - CGFloat(i)
        return Color(nsColor: blend(palette[i], palette[j], t: local))
    }

    private func blend(_ a: NSColor, _ b: NSColor, t: CGFloat) -> NSColor {
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
        (a.usingColorSpace(.deviceRGB) ?? a).getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        (b.usingColorSpace(.deviceRGB) ?? b).getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        return NSColor(
            calibratedRed: ar + (br - ar) * t,
            green: ag + (bg - ag) * t,
            blue: ab + (bb - ab) * t,
            alpha: 1
        )
    }

    private func height(for index: Int, at date: Date, amplitude: CGFloat) -> CGFloat {
        // 样张 / 暂停：齐平短柱（图 2）。
        if !animated || !isPlaying {
            return idleHeight
        }
        let envelope = MediaRhythmEqualizerMetrics.playingEnvelope(for: isExpanded)
        let periods = MediaRhythmEqualizerMetrics.periods(for: isExpanded)
        let envelopeValue = envelope[index]
        let period = periods[index]
        let t = date.timeIntervalSinceReferenceDate
        let phase = sin(t * (.pi * 2 / period) + Double(index) * 1.17)
        let energy = MediaRhythmEqualizerMetrics.minEnergy
            + (1 - MediaRhythmEqualizerMetrics.minEnergy) * CGFloat((phase + 1) * 0.5)
        let span = max(0, maxHeight - idleHeight)
        return idleHeight + span * envelopeValue * amplitude * energy
    }
}
