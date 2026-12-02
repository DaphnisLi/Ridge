import AppKit

/// 从封面抽主色，供律动条 / 进度条着色；失败回退珊瑚。
enum MediaArtworkAccent {
    static let fallback = NSColor(calibratedRed: 1.0, green: 0.42, blue: 0.29, alpha: 1)
    /// 缩略采样边长：64 仍轻量（切歌才抽一次），明显高于旧 24。
    static let sampleSide: Int = 64
    /// 中心加权半径占比：距中心越近权重越高，减弱边框黑边干扰。
    static let centerWeightRadiusRatio: CGFloat = 0.55
    /// 饱和度在打分中的权重（相对亮度偏好）；偏大 → 更鲜。
    static let saturationScoreWeight: CGFloat = 2.4
    /// 打分偏好的目标亮度（偏亮，岛上黑底要够亮才看得见）。
    static let preferredLuminance: CGFloat = 0.62
    /// 采样下限：过暗像素不参与，避免抽到封面阴影。
    static let minSampleLuminance: CGFloat = 0.18
    /// 展示用 HSB 亮度地板：再暗也抬到此值，保色相/饱和。
    static let displayBrightnessFloor: CGFloat = 0.78
    /// 饱和最佳点 → 中心加权均值的混合量；过大易发灰，故压低。
    static let averageBlendTowardAvg: CGFloat = 0.12
    /// 进度条软端混白比例；过大整条偏淡。
    static let progressSoftWhiteBlend: CGFloat = 0.12

    /// 最近一次从封面抽到的主色；切歌封面未到时继续用，禁止闪回 fallback。
    private static var lastResolved = fallback
    /// 律动用调色板（最多 3 色，按占比）；封面暂缺时沿用上一首。
    private static var lastPalette: [NSColor] = [fallback]
    /// 直方图量化位数（每通道）；5 → 32³ 桶，兼顾占比统计与性能。
    static let histogramBitsPerChannel: Int = 5
    /// 两主色最小色相差（度），过近则合并，避免三色几乎一样。
    static let paletteMinHueSeparationDegrees: CGFloat = 18

    /// 量化 RGB 作 SwiftUI `animation(nil, value:)` 令牌，切歌换色瞬间切换、不插值。
    static func token(for color: NSColor) -> Int {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        (color.usingColorSpace(.deviceRGB) ?? color)
            .getRed(&r, green: &g, blue: &b, alpha: &a)
        let ri = Int((r * 255).rounded())
        let gi = Int((g * 255).rounded())
        let bi = Int((b * 255).rounded())
        return (ri << 16) | (gi << 8) | bi
    }

    /// 调色板令牌：任一主色变了就换，供律动 `.id` 用。
    static func paletteToken(for colors: [NSColor]) -> Int {
        colors.reduce(0) { partial, color in
            partial &* 31 &+ token(for: color)
        }
    }

    /// 进度条软端：轻微混白保留渐变层次，但不过度冲淡主色。
    static func softProgressColor(from accent: NSColor) -> NSColor {
        accent.blended(withFraction: progressSoftWhiteBlend, of: .white) ?? accent
    }

    /// 展示用主色：有封面则抽色并记住；封面暂缺则沿用上一首，不插值、不回退珊瑚。
    static func stickyColor(from image: NSImage?) -> NSColor {
        guard let image else {
            return lastResolved
        }
        let next = color(from: image)
        if MediaArtworkAccent.token(for: next) != MediaArtworkAccent.token(for: lastResolved) {
            AppLog.debug("Media", "封面主色已更新", [
                "token": MediaArtworkAccent.token(for: next),
                "sample": sampleSide,
                "avgBlend": averageBlendTowardAvg
            ])
        }
        lastResolved = next
        return next
    }

    /// 律动调色板：占比最高的至多 `maxCount` 色；封面暂缺沿用上一组。
    static func stickyPalette(
        from image: NSImage?,
        maxCount: Int = MediaRhythmEqualizerMetrics.paletteMaxColors
    ) -> [NSColor] {
        guard let image else { return lastPalette }
        let next = dominantColors(from: image, maxCount: maxCount)
        let resolved = next.isEmpty ? [fallback] : next
        if paletteToken(for: resolved) != paletteToken(for: lastPalette) {
            AppLog.debug("Media", "封面律动调色板已更新", [
                "count": resolved.count,
                "token": paletteToken(for: resolved)
            ])
        }
        lastPalette = resolved
        return lastPalette
    }

    /// 测试用：复位粘性主色与调色板。
    static func resetStickyAccentForTesting() {
        lastResolved = fallback
        lastPalette = [fallback]
    }

    /// 按像素占比取最多 `maxCount` 个主色，再按色相排序便于左右渐变。
    static func dominantColors(from image: NSImage, maxCount: Int) -> [NSColor] {
        let limit = max(1, maxCount)
        guard let samples = samplePixels(image) else { return [fallback] }

        let bits = histogramBitsPerChannel
        let shift = 8 - bits
        var buckets: [Int: (count: CGFloat, r: CGFloat, g: CGFloat, b: CGFloat)] = [:]
        buckets.reserveCapacity(64)

        for sample in samples {
            let qi = (Int(sample.r * 255) >> shift)
            let qj = (Int(sample.g * 255) >> shift)
            let qk = (Int(sample.b * 255) >> shift)
            let key = (qi << (bits * 2)) | (qj << bits) | qk
            var entry = buckets[key] ?? (0, 0, 0, 0)
            entry.count += sample.weight
            entry.r += sample.r * sample.weight
            entry.g += sample.g * sample.weight
            entry.b += sample.b * sample.weight
            buckets[key] = entry
        }

        let ranked = buckets.values
            .sorted { $0.count > $1.count }
            .compactMap { entry -> (NSColor, CGFloat, CGFloat)? in
                guard entry.count > 0.001 else { return nil }
                let color = liftForDisplay(
                    NSColor(
                        calibratedRed: entry.r / entry.count,
                        green: entry.g / entry.count,
                        blue: entry.b / entry.count,
                        alpha: 1
                    )
                )
                var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                (color.usingColorSpace(.deviceRGB) ?? color)
                    .getHue(&h, saturation: &s, brightness: &b, alpha: &a)
                return (color, entry.count, h)
            }

        var picked: [(NSColor, CGFloat)] = []
        for item in ranked {
            let tooClose = picked.contains {
                hueDistanceDegrees(item.2, $0.1) < paletteMinHueSeparationDegrees
            }
            if tooClose { continue }
            picked.append((item.0, item.2))
            if picked.count >= limit { break }
        }

        if picked.isEmpty {
            return [liftForDisplay(fallback)]
        }
        // 按色相排，左→右渐变更顺（对照参考稿绿→黄→粉）。
        return picked.sorted { $0.1 < $1.1 }.map(\.0)
    }

    private struct SamplePixel {
        let r: CGFloat
        let g: CGFloat
        let b: CGFloat
        let weight: CGFloat
    }

    private static func samplePixels(_ image: NSImage) -> [SamplePixel]? {
        let side = sampleSide
        let size = NSSize(width: side, height: side)
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: side,
            pixelsHigh: side,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        guard let rep else { return nil }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.current = ctx
        image.draw(
            in: NSRect(origin: .zero, size: size),
            from: .zero,
            operation: .copy,
            fraction: 1
        )

        let mid = CGFloat(side - 1) * 0.5
        let radius = max(mid * centerWeightRadiusRatio, 1)
        var samples: [SamplePixel] = []
        samples.reserveCapacity(side * side / 2)

        for y in 0..<side {
            for x in 0..<side {
                guard let c = rep.colorAt(x: x, y: y) else { continue }
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                c.getRed(&r, green: &g, blue: &b, alpha: &a)
                guard a > 0.2 else { continue }
                let maxC = max(r, g, b)
                let minC = min(r, g, b)
                let sat = maxC <= 0.001 ? 0 : (maxC - minC) / maxC
                let lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
                guard lum >= minSampleLuminance, lum < 0.90 else { continue }
                guard sat >= 0.12 else { continue }

                let dx = CGFloat(x) - mid
                let dy = CGFloat(y) - mid
                let dist = sqrt(dx * dx + dy * dy)
                let centerWeight = max(0.25, 1 - dist / radius * 0.75)
                samples.append(SamplePixel(r: r, g: g, b: b, weight: centerWeight))
            }
        }
        return samples.isEmpty ? nil : samples
    }

    private static func hueDistanceDegrees(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
        let d = abs(a - b)
        return min(d, 1 - d) * 360
    }

    static func color(from image: NSImage?) -> NSColor {
        guard let image else { return fallback }
        let side = sampleSide
        let size = NSSize(width: side, height: side)
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: side,
            pixelsHigh: side,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        guard let rep else { return fallback }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return fallback }
        NSGraphicsContext.current = ctx
        image.draw(
            in: NSRect(origin: .zero, size: size),
            from: .zero,
            operation: .copy,
            fraction: 1
        )

        let mid = CGFloat(side - 1) * 0.5
        let radius = max(mid * centerWeightRadiusRatio, 1)

        var best = fallback
        var bestScore: CGFloat = -1
        var rSum: CGFloat = 0
        var gSum: CGFloat = 0
        var bSum: CGFloat = 0
        var weightSum: CGFloat = 0
        var hitCount = 0

        for y in 0..<side {
            for x in 0..<side {
                guard let c = rep.colorAt(x: x, y: y) else { continue }
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                c.getRed(&r, green: &g, blue: &b, alpha: &a)
                guard a > 0.2 else { continue }
                let maxC = max(r, g, b)
                let minC = min(r, g, b)
                let sat = maxC <= 0.001 ? 0 : (maxC - minC) / maxC
                let lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
                // 丢掉过暗 / 近白；暗像素会把岛上主色拉乌。
                guard lum >= minSampleLuminance, lum < 0.90 else { continue }
                // 弱饱和像素不参与均值，避免整体发灰。
                guard sat >= 0.12 else { continue }

                let dx = CGFloat(x) - mid
                let dy = CGFloat(y) - mid
                let dist = sqrt(dx * dx + dy * dy)
                // 中心 1.0 → 半径外约 0.25，减弱边框干扰。
                let centerWeight = max(0.25, 1 - dist / radius * 0.75)
                let score = (sat * saturationScoreWeight + (1 - abs(lum - preferredLuminance))) * centerWeight

                rSum += r * centerWeight
                gSum += g * centerWeight
                bSum += b * centerWeight
                weightSum += centerWeight
                hitCount += 1

                if score > bestScore {
                    bestScore = score
                    best = NSColor(calibratedRed: r, green: g, blue: b, alpha: 1)
                }
            }
        }

        let raw: NSColor
        if hitCount >= 8, weightSum > 0.001 {
            let avg = NSColor(
                calibratedRed: rSum / weightSum,
                green: gSum / weightSum,
                blue: bSum / weightSum,
                alpha: 1
            )
            // 以饱和最佳点为主，仅轻微混入中心加权均值压噪点。
            raw = blend(best, avg, t: averageBlendTowardAvg)
        } else if bestScore > 0 {
            raw = best
        } else {
            return fallback
        }
        return liftForDisplay(raw)
    }

    /// 抬 HSB 亮度到地板，色相/饱和不变，黑底上更亮。
    private static func liftForDisplay(_ color: NSColor) -> NSColor {
        let rgb = color.usingColorSpace(.deviceRGB) ?? color
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        rgb.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        let lifted = max(b, displayBrightnessFloor)
        guard lifted > b + 0.001 else { return color }
        return NSColor(calibratedHue: h, saturation: s, brightness: lifted, alpha: 1)
    }

    private static func blend(_ a: NSColor, _ b: NSColor, t: CGFloat) -> NSColor {
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
        a.getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        b.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        return NSColor(
            calibratedRed: ar + (br - ar) * t,
            green: ag + (bg - ag) * t,
            blue: ab + (bb - ab) * t,
            alpha: 1
        )
    }
}
