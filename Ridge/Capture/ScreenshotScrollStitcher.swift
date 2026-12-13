import AppKit
import CoreGraphics
import Foundation
import ScreenCaptureKit

/// 长截屏：在选区内自动向下滚动并纵向拼接（PRODUCT §5.5.1）。
enum ScreenshotScrollStitcher {
    enum StitchError: Error {
        case captureFailed
        case empty
        case cancelled
    }

    /// 安全上限：帧数 / 拼接高度（像素）/ 单步等待（等平滑滚动落定）。
    static let maxFrames = 60
    static let maxHeightPx = 16_000
    /// 单步落定最多等这么久（毫秒）。
    static let settleMs: Int = 200
    /// 等落定期间分片轮询间隔：回车 / Esc 最多这么久就能打断，且每片试拍一张判断是否已到底。
    static let settleSliceNanoseconds: UInt64 = 20_000_000
    /// 至少要等这么久（平滑滚动已起步、页面已重绘）之后画面仍无变化，才算到底。
    static let bottomEarliestMs: Int = 60
    /// 到达最早判定点后，试拍都与「滚动前那一帧」一致 = 这一滚没动 = 已到底。
    static let bottomConfirmProbes = 1
    /// 平滑滚动：一整步拆成多段小滚轮投递，观感连贯但不拖沓。
    static let scrollChunkCount = 10
    static let scrollChunkIntervalNanoseconds: UInt64 = 10_000_000
    /// 每步滚动约占选区高度的比例：太小永远滚不到底，太大可缝合的重合不足。
    static let scrollStepRatio: CGFloat = 0.55
    /// 连续两次「画面确实停在原地」才判定到底：惯性滚动未停 / 丢一次滚轮事件都不误停。
    static let noProgressLimit = 2
    /// 少于此像素数视为这一步没滚出新内容。
    static let minNewContentPx = 6
    /// 整帧轮廓平均差低于该值 = 画面真的没动（排除重复纹理把重合搜索误导成满重合）。
    static let stationaryFrameDiff: Double = 4
    /// 画面在变却始终对不上重合时（首屏动画等）的兜底次数，超过按到底收尾。
    static let ambiguousRetryLimit = 3
    /// 顶部固定带（工具栏 / 粘性头 / 其投影）最大裁切像素：滚动后同屏位不变的行不算内容。
    static let maxFixedTopBandPx = 480
    /// 判「同屏位一行没变」的容差（0–255），略留抗锯齿余量。
    static let fixedBandRowTolerance: Double = 1.5

    private static let profileBands = 4

    struct OverlapAnalysis {
        /// 上一帧底部与当前帧顶部的重合行数（等于整帧高 = 完全没动）。
        let overlap: Int
        /// 整帧逐行轮廓平均差（0–255），越小越接近「没动」。
        let frameDiff: Double
        /// 当前帧顶部「两帧同屏位逐行一致」的行数：固定 UI 及其投影，拼接须一并裁掉。
        let fixedTopBand: Int
    }

    @MainActor
    static func captureScrollingRegion(
        appKitRect: CGRect,
        shouldContinue: @escaping () -> Bool,
        isCancelled: @escaping () -> Bool = { false }
    ) async throws -> CGImage {
        let cgRect = ScreenshotWindowHitTest.cgRect(fromAppKit: appKitRect).integral
        guard cgRect.width >= 4, cgRect.height >= 4 else {
            throw StitchError.empty
        }

        let scrollPoint = CGPoint(x: appKitRect.midX, y: appKitRect.midY)
        // 滚轮按指针所在窗口投递：先落指针并留一点时间，否则整段会滚到别的窗口。
        moveCursor(atAppKitPoint: scrollPoint)
        try? await Task.sleep(nanoseconds: 60_000_000)

        let stepPoints = max(40, appKitRect.height * scrollStepRatio)
        var frames: [CGImage] = []
        /// 与 frames 对齐：第 i 帧顶部需裁掉的与上一帧重合行数（首帧 0）。
        var trims: [Int] = []
        var stitchedHeight = 0
        var noProgressStreak = 0
        var ambiguousStreak = 0

        for index in 0..<maxFrames {
            // Esc 等取消：整段作废，交给会话侧收尾。
            if isCancelled() { throw StitchError.cancelled }
            // 回车 / 点岛「⏎ 结束」：已拍到帧就立即收尾拼接（不是丢弃）；
            // 一帧都没有时先拍一张再收尾，避免「选中后马上回车」产出空图。
            let stopRequested = !shouldContinue()
            if stopRequested, !frames.isEmpty {
                AppLog.warn("ScreenCapture", "长截屏按回车结束（保留已拍内容）", [
                    "frames": frames.count,
                    "h": stitchedHeight
                ])
                break
            }
            let frame = try await capture(cgRect: cgRect)

            if let previous = frames.last {
                let analysis = analyzeOverlap(previous: previous, current: frame)
                let newContent = frame.height - analysis.overlap

                if newContent >= minNewContentPx {
                    noProgressStreak = 0
                    ambiguousStreak = 0
                    // 固定顶带（工具栏/粘性头及其投影）不算滚动内容，须一并裁掉，否则接缝留一条横线。
                    let trim = trimRows(
                        overlap: analysis.overlap,
                        fixedTopBand: analysis.fixedTopBand,
                        frameHeight: frame.height
                    )
                    frames.append(frame)
                    trims.append(trim)
                    stitchedHeight += frame.height - trim
                    if analysis.fixedTopBand > analysis.overlap {
                        AppLog.info("ScreenCapture", "长截屏裁掉固定顶带", [
                            "frames": frames.count,
                            "fixedBand": analysis.fixedTopBand,
                            "overlap": analysis.overlap
                        ])
                    }
                } else if analysis.frameDiff < stationaryFrameDiff {
                    // 画面与上一帧几乎一致：这一滚确实没动，累计两次即到底。
                    noProgressStreak += 1
                    AppLog.info("ScreenCapture", "长截屏未滚出新内容", [
                        "frames": frames.count,
                        "streak": noProgressStreak,
                        "overlap": analysis.overlap,
                        "frameDiff": String(format: "%.1f", analysis.frameDiff)
                    ])
                    if noProgressStreak >= noProgressLimit {
                        AppLog.info("ScreenCapture", "长截屏滚动到底", [
                            "frames": frames.count,
                            "h": stitchedHeight
                        ])
                        break
                    }
                } else {
                    ambiguousStreak += 1
                    guard ambiguousStreak <= ambiguousRetryLimit else {
                        AppLog.warn("ScreenCapture", "长截屏重合持续失配，按到底收尾", ["frames": frames.count])
                        break
                    }
                    // 画面明显变了却搜到满重合：重复纹理误判，按一步滚动的期望新内容兜底。
                    let scale = CGFloat(frame.height) / max(1, appKitRect.height)
                    let expectedNew = max(minNewContentPx, Int((stepPoints * scale).rounded()))
                    let trim = max(
                        trimRows(
                            overlap: max(0, frame.height - expectedNew),
                            fixedTopBand: analysis.fixedTopBand,
                            frameHeight: frame.height
                        ),
                        0
                    )
                    noProgressStreak = 0
                    frames.append(frame)
                    trims.append(trim)
                    stitchedHeight += frame.height - trim
                }
            } else {
                frames.append(frame)
                trims.append(0)
                stitchedHeight = frame.height
                if index < maxFrames - 1, !stopRequested {
                    try await scrollDown(
                        byPoints: stepPoints,
                        atAppKitPoint: scrollPoint,
                        shouldContinue: shouldContinue,
                        isCancelled: isCancelled
                    )
                    if try await settleAfterScroll(
                        previous: frame,
                        cgRect: cgRect,
                        shouldContinue: shouldContinue,
                        isCancelled: isCancelled
                    ) {
                        AppLog.warn("ScreenCapture", "长截屏到底：落定即收尾", [
                            "frames": frames.count,
                            "h": stitchedHeight
                        ])
                        break
                    }
                }
                continue
            }

            if stitchedHeight >= maxHeightPx {
                AppLog.warn("ScreenCapture", "长截屏达高度上限", ["h": stitchedHeight])
                break
            }

            if index < maxFrames - 1, !stopRequested {
                try await scrollDown(
                    byPoints: stepPoints,
                    atAppKitPoint: scrollPoint,
                    shouldContinue: shouldContinue,
                    isCancelled: isCancelled
                )
                if try await settleAfterScroll(
                    previous: frame,
                    cgRect: cgRect,
                    shouldContinue: shouldContinue,
                    isCancelled: isCancelled
                ) {
                    AppLog.warn("ScreenCapture", "长截屏到底：落定即收尾", [
                        "frames": frames.count,
                        "h": stitchedHeight
                    ])
                    break
                }
            }
        }

        guard let first = frames.first else { throw StitchError.empty }
        if frames.count == 1 { return first }

        let stitchBegan = DispatchTime.now().uptimeNanoseconds
        let stitched = try stitch(frames, trims: trims)
        AppLog.warn("ScreenCapture", "长截屏拼接完成", [
            "frames": frames.count,
            "w": stitched.width,
            "h": stitched.height,
            "ms": Int((DispatchTime.now().uptimeNanoseconds - stitchBegan) / 1_000_000)
        ])
        return stitched
    }

    @MainActor
    private static func capture(cgRect: CGRect) async throws -> CGImage {
        do {
            return try await SCScreenshotManager.captureImage(in: cgRect)
        } catch {
            AppLog.warn("ScreenCapture", "长截屏单帧失败", ["error": "\(error)"])
            throw StitchError.captureFailed
        }
    }

    @MainActor
    private static func moveCursor(atAppKitPoint point: CGPoint) {
        let cgPoint = ScreenshotWindowHitTest.cgPoint(fromAppKit: point)
        let move = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: cgPoint,
            mouseButton: .left
        )
        move?.post(tap: .cghidEventTap)
    }

    /// 滚一步（只投滚轮，不等待）。期间按回车可立即停手，Esc 直接抛出取消。
    @MainActor
    private static func scrollDown(
        byPoints points: CGFloat,
        atAppKitPoint point: CGPoint,
        shouldContinue: () -> Bool,
        isCancelled: () -> Bool
    ) async throws {
        // 指针可能被用户挪走：每次滚动前先确认它落在选区内。
        moveCursor(atAppKitPoint: point)
        let total = max(1, Int(points.rounded()))
        let chunk = max(1, total / scrollChunkCount)
        var remaining = total
        while remaining > 0 {
            if isCancelled() { throw StitchError.cancelled }
            guard shouldContinue() else { return }
            postScrollPixels(min(chunk, remaining))
            remaining -= min(chunk, remaining)
            try? await Task.sleep(nanoseconds: scrollChunkIntervalNanoseconds)
        }
    }

    /// 等这一滚落定；边等边试拍。试拍与滚动前那一帧一模一样即说明这一滚没动 = 已到底，
    /// 立即返回 true，不再白滚一步、也不再等满整轮落定。
    /// 判定用真实经过时间（试拍本身也要耗时，不能只数 sleep）。
    @MainActor
    private static func settleAfterScroll(
        previous: CGImage,
        cgRect: CGRect,
        shouldContinue: () -> Bool,
        isCancelled: () -> Bool
    ) async throws -> Bool {
        var identicalProbes = 0
        let began = DispatchTime.now().uptimeNanoseconds
        while true {
            if isCancelled() { throw StitchError.cancelled }
            guard shouldContinue() else { return false }
            try? await Task.sleep(nanoseconds: settleSliceNanoseconds)
            let elapsedMs = (DispatchTime.now().uptimeNanoseconds - began) / 1_000_000

            let probe = try await capture(cgRect: cgRect)
            let diff = analyzeOverlap(previous: previous, current: probe).frameDiff
            if diff < stationaryFrameDiff {
                // 刚滚完的一小段时间内画面还没起步 / 还没重绘，先不判定；过点后仍一致才算到底。
                if elapsedMs >= bottomEarliestMs {
                    identicalProbes += 1
                    if identicalProbes >= bottomConfirmProbes {
                        let ms = Int((DispatchTime.now().uptimeNanoseconds - began) / 1_000_000)
                        AppLog.warn("ScreenCapture", "到底判定耗时", ["ms": ms])
                        return true
                    }
                }
            } else {
                // 画面在动（仍在滚动 / 惯性 / 动画）：重新计数，照常等满落定。
                identicalProbes = 0
            }

            let nowMs = (DispatchTime.now().uptimeNanoseconds - began) / 1_000_000
            if nowMs >= settleMs { return false }
        }
    }

    @MainActor
    private static func postScrollPixels(_ pixels: Int) {
        guard let scroll = CGEvent(
            scrollWheelEvent2Source: nil,
            units: .pixel,
            wheelCount: 1,
            wheel1: Int32(clamping: -max(1, pixels)),
            wheel2: 0,
            wheel3: 0
        ) else {
            AppLog.warn("ScreenCapture", "无法创建滚轮事件")
            return
        }
        scroll.post(tap: .cghidEventTap)
    }

    /// 实际裁掉的行数：内容重合与顶部固定带取更大者（固定带宽于重合时说明重合搜到了固定 UI，
    /// 只按重合裁会把固定带末尾的投影残留成接缝横线）。
    static func trimRows(overlap: Int, fixedTopBand: Int, frameHeight: Int) -> Int {
        min(frameHeight - minNewContentPx, max(overlap, fixedTopBand + 2))
    }

    private static func stitch(_ frames: [CGImage], trims: [Int]) throws -> CGImage {
        guard let first = frames.first, trims.count == frames.count else {
            throw StitchError.empty
        }
        let width = first.width
        var strips: [(image: CGImage, trimTop: Int)] = []
        strips.reserveCapacity(frames.count)
        for (index, image) in frames.enumerated() {
            let trim = min(max(0, trims[index]), image.height - 1)
            strips.append((image, trim))
        }

        let totalHeight = strips.reduce(0) { partial, item in
            partial + item.image.height - item.trimTop
        }
        guard totalHeight > 0 else { throw StitchError.empty }

        guard let context = CGContext(
            data: nil,
            width: width,
            height: totalHeight,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw StitchError.captureFailed
        }

        var y = totalHeight
        for item in strips {
            let h = item.image.height - item.trimTop
            y -= h
            guard let cropped = item.image.cropping(
                to: CGRect(
                    x: 0,
                    y: item.trimTop,
                    width: width,
                    height: h
                )
            ) else { continue }
            context.draw(cropped, in: CGRect(x: 0, y: y, width: width, height: h))
        }

        guard let result = context.makeImage() else { throw StitchError.captureFailed }
        return result
    }

    /// 在上一帧底部与当前帧顶部找最佳纵向重合行数（全范围粗到细），并给整帧差异。
    static func analyzeOverlap(previous: CGImage, current: CGImage) -> OverlapAnalysis {
        let prev = rowProfile(previous)
        let curr = rowProfile(current)
        let bands = min(prev.bands, curr.bands)
        let hPrev = previous.height
        let hCurr = current.height
        let maxOverlap = min(hPrev, hCurr)
        guard bands > 0, maxOverlap > 12 else {
            return OverlapAnalysis(overlap: min(40, hCurr / 5), frameDiff: 0, fixedTopBand: 0)
        }

        // 顶部固定带：两帧同一屏位逐行一致 = 贴在视口顶的工具栏 / 粘性头及其投影；
        // 只按重叠行数裁会把它残留成一条横线，故单独量出来一起裁掉。
        var fixedTopBand = 0
        if hPrev == hCurr {
            let limit = min(hCurr / 2, maxFixedTopBandPx)
            var y = 0
            while y < limit {
                var sum = 0.0
                for band in 0..<bands {
                    sum += abs(prev.rows[y * bands + band] - curr.rows[y * bands + band])
                }
                if sum / Double(bands) > fixedBandRowTolerance { break }
                fixedTopBand = y + 1
                y += 1
            }
        }

        // 整帧平均差：同高时逐行比，用来确认「画面真的停在原地」。
        var frameDiff = 0.0
        if hPrev == hCurr {
            let rowStep = max(1, hCurr / 128)
            var sum = 0.0
            var count = 0.0
            var y = 0
            while y < hCurr {
                for band in 0..<bands {
                    sum += abs(prev.rows[y * bands + band] - curr.rows[y * bands + band])
                }
                count += Double(bands)
                y += rowStep
            }
            frameDiff = count > 0 ? sum / count : 0
        }

        // 密采样：逐行差异，采样够密才不会让行距 / 表格之类的重复纹理把错误偏移采成近似满分。
        // 顶部固定带两帧同一屏位，永远「对得上」，必须跳过，否则会把重合搜歪（接缝留横线）。
        func denseCost(_ overlap: Int) -> Double {
            let rowStep = max(1, overlap / 256)
            var sum = 0.0
            var count = 0.0
            var k = min(fixedTopBand, overlap)
            while k < overlap {
                let pBase = (hPrev - overlap + k) * bands
                let cBase = k * bands
                for band in 0..<bands {
                    sum += abs(prev.rows[pBase + band] - curr.rows[cBase + band])
                }
                count += Double(bands)
                k += rowStep
            }
            return count > 0 ? sum / count : .greatestFiniteMagnitude
        }

        // 粗采样：便宜地扫全范围候选，先定位真重合大致落点（同样跳过顶部固定带）。
        func coarseCost(_ overlap: Int) -> Double {
            let rowStep = max(1, overlap / 24)
            var sum = 0.0
            var count = 0.0
            var k = min(fixedTopBand, overlap)
            while k < overlap {
                let pBase = (hPrev - overlap + k) * bands
                let cBase = k * bands
                for band in 0..<bands {
                    sum += abs(prev.rows[pBase + band] - curr.rows[cBase + band])
                }
                count += Double(bands)
                k += rowStep
            }
            return count > 0 ? sum / count : .greatestFiniteMagnitude
        }

        // 全范围粗搜：候选步长小（真实重合不会被跳过），等分时保留更大的重合，避免叠出双份。
        let coarseStride = max(2, maxOverlap / 512)
        var best = maxOverlap
        var bestCost = Double.greatestFiniteMagnitude
        var overlap = maxOverlap
        while overlap >= 8 {
            let value = coarseCost(overlap)
            if value < bestCost {
                bestCost = value
                best = overlap
            }
            overlap -= coarseStride
        }
        // 细搜：在粗定位邻域用密采样逐行确认。
        let lower = max(8, best - coarseStride)
        let upper = min(maxOverlap, best + coarseStride)
        var refinedBest = best
        var refinedCost = Double.greatestFiniteMagnitude
        if lower <= upper {
            for candidate in lower...upper {
                let value = denseCost(candidate)
                if value < refinedCost {
                    refinedCost = value
                    refinedBest = candidate
                }
            }
        }
        return OverlapAnalysis(overlap: refinedBest, frameDiff: frameDiff, fixedTopBand: fixedTopBand)
    }

    /// 逐行分带亮度轮廓：每行 `profileBands` 个横向均值，避免纯色 / 重复行造成歧义。
    private static func rowProfile(_ image: CGImage) -> (bands: Int, rows: [Double]) {
        let h = image.height
        let pw = min(64, image.width)
        guard pw > 0, h > 0 else { return (0, []) }
        let bytesPerRow = pw * 4
        var buffer = [UInt8](repeating: 0, count: bytesPerRow * h)
        buffer.withUnsafeMutableBytes { raw in
            guard let context = CGContext(
                data: raw.baseAddress,
                width: pw,
                height: h,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return }
            context.interpolationQuality = .low
            context.draw(image, in: CGRect(x: 0, y: 0, width: pw, height: h))
        }

        var rows = [Double](repeating: 0, count: h * profileBands)
        for y in 0..<h {
            let rowOffset = y * bytesPerRow
            for band in 0..<profileBands {
                let x0 = pw * band / profileBands
                let x1 = max(x0 + 1, pw * (band + 1) / profileBands)
                var sum = 0.0
                for x in x0..<x1 {
                    let i = rowOffset + x * 4
                    sum += (Double(buffer[i]) + Double(buffer[i + 1]) + Double(buffer[i + 2])) / 3
                }
                rows[y * profileBands + band] = sum / Double(x1 - x0)
            }
        }
        return (profileBands, rows)
    }
}
