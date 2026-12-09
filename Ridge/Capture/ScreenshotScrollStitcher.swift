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

    private static let maxFrames = 36
    private static let maxHeightPx = 16_000
    private static let settleNanoseconds: UInt64 = 180_000_000
    private static let scrollWheelTicks: Int32 = -4
    private static let overlapSearchMax = 180
    private static let stopSimilarity: Double = 0.992

    @MainActor
    static func captureScrollingRegion(
        appKitRect: CGRect,
        shouldContinue: @escaping () -> Bool
    ) async throws -> CGImage {
        let cgRect = ScreenshotWindowHitTest.cgRect(fromAppKit: appKitRect).integral
        guard cgRect.width >= 4, cgRect.height >= 4 else {
            throw StitchError.empty
        }

        var frames: [CGImage] = []
        var previous: CGImage?

        for index in 0..<maxFrames {
            guard shouldContinue() else { throw StitchError.cancelled }

            let frame = try await capture(cgRect: cgRect)
            if let previous, similarity(previous, frame) >= stopSimilarity {
                AppLog.info("ScreenCapture", "长截屏到达底部（帧近似）", ["frames": frames.count])
                break
            }
            frames.append(frame)
            previous = frame

            let stitchedH = frames.reduce(0) { $0 + $1.height } - max(0, frames.count - 1) * 40
            if stitchedH >= maxHeightPx {
                AppLog.warn("ScreenCapture", "长截屏达高度上限", ["h": stitchedH])
                break
            }

            if index == maxFrames - 1 { break }

            scrollDown(atAppKitPoint: CGPoint(x: appKitRect.midX, y: appKitRect.midY))
            try await Task.sleep(nanoseconds: settleNanoseconds)
        }

        guard let first = frames.first else { throw StitchError.empty }
        if frames.count == 1 { return first }

        let stitched = try stitch(frames)
        AppLog.info("ScreenCapture", "长截屏拼接完成", [
            "frames": frames.count,
            "w": stitched.width,
            "h": stitched.height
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
    private static func scrollDown(atAppKitPoint point: CGPoint) {
        let cgPoint = ScreenshotWindowHitTest.cgPoint(fromAppKit: point)
        let move = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: cgPoint,
            mouseButton: .left
        )
        move?.post(tap: .cghidEventTap)

        guard let scroll = CGEvent(
            scrollWheelEvent2Source: nil,
            units: .line,
            wheelCount: 1,
            wheel1: scrollWheelTicks,
            wheel2: 0,
            wheel3: 0
        ) else {
            AppLog.warn("ScreenCapture", "无法创建滚轮事件")
            return
        }
        scroll.post(tap: .cghidEventTap)
    }

    private static func stitch(_ frames: [CGImage]) throws -> CGImage {
        guard let first = frames.first else { throw StitchError.empty }
        let width = first.width
        var strips: [(image: CGImage, trimTop: Int)] = [(first, 0)]

        for index in 1..<frames.count {
            let prev = frames[index - 1]
            let curr = frames[index]
            let overlap = bestOverlap(previous: prev, current: curr)
            let trim = min(overlap, curr.height - 1)
            strips.append((curr, trim))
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

    /// 在 previous 底部与 current 顶部找最佳纵向重合行数。
    private static func bestOverlap(previous: CGImage, current: CGImage) -> Int {
        let w = min(previous.width, current.width)
        let maxSearch = min(overlapSearchMax, previous.height / 2, current.height / 2)
        guard w > 8, maxSearch > 8 else { return min(40, current.height / 5) }

        var best = min(40, maxSearch)
        var bestScore = Double.greatestFiniteMagnitude

        for overlap in stride(from: maxSearch, through: 12, by: -4) {
            guard let prevStrip = previous.cropping(
                to: CGRect(x: 0, y: previous.height - overlap, width: w, height: overlap)
            ),
            let currStrip = current.cropping(
                to: CGRect(x: 0, y: 0, width: w, height: overlap)
            ) else { continue }

            let score = meanAbsoluteDiff(prevStrip, currStrip)
            if score < bestScore {
                bestScore = score
                best = overlap
            }
        }
        return best
    }

    private static func similarity(_ a: CGImage, _ b: CGImage) -> Double {
        let w = min(a.width, b.width)
        let h = min(a.height, b.height)
        let sampleH = min(48, h)
        guard let aa = a.cropping(to: CGRect(x: 0, y: h - sampleH, width: w, height: sampleH)),
              let bb = b.cropping(to: CGRect(x: 0, y: h - sampleH, width: w, height: sampleH))
        else { return 0 }
        let mad = meanAbsoluteDiff(aa, bb)
        return max(0, 1 - mad / 255)
    }

    private static func meanAbsoluteDiff(_ a: CGImage, _ b: CGImage) -> Double {
        let w = min(a.width, b.width)
        let h = min(a.height, b.height)
        guard w > 0, h > 0 else { return 255 }

        let bytesPerRow = w * 4
        var bufA = [UInt8](repeating: 0, count: bytesPerRow * h)
        var bufB = [UInt8](repeating: 0, count: bytesPerRow * h)
        guard let ctxA = CGContext(
            data: &bufA,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ),
        let ctxB = CGContext(
            data: &bufB,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return 255 }

        ctxA.draw(a, in: CGRect(x: 0, y: 0, width: w, height: h))
        ctxB.draw(b, in: CGRect(x: 0, y: 0, width: w, height: h))

        // 降采样比较，避免卡顿。
        var sum = 0.0
        var count = 0.0
        let step = max(1, min(w, h) / 64)
        var y = 0
        while y < h {
            var x = 0
            while x < w {
                let i = (y * bytesPerRow) + x * 4
                let dr = abs(Int(bufA[i]) - Int(bufB[i]))
                let dg = abs(Int(bufA[i + 1]) - Int(bufB[i + 1]))
                let db = abs(Int(bufA[i + 2]) - Int(bufB[i + 2]))
                sum += Double(dr + dg + db) / 3.0
                count += 1
                x += step
            }
            y += step
        }
        return count > 0 ? sum / count : 255
    }
}
