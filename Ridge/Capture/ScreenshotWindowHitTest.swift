import AppKit
import CoreGraphics
import Foundation

/// 指针下可截取的窗口目标（CG 坐标为显示空间：原点左上）。
struct ScreenshotWindowTarget: Equatable {
    var windowID: CGWindowID
    var boundsCG: CGRect
    var ownerPID: pid_t
    var ownerName: String
}

enum ScreenshotWindowHitTest {
    /// 在 AppKit 全局点下找最前可截窗口（排除本进程、菜单栏层）。
    static func window(atAppKitPoint point: CGPoint) -> ScreenshotWindowTarget? {
        let cgPoint = cgPoint(fromAppKit: point)
        guard let infoList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return nil
        }

        let selfPID = ProcessInfo.processInfo.processIdentifier
        for info in infoList {
            guard let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t,
                  ownerPID != selfPID
            else { continue }

            let layer = info[kCGWindowLayer as String] as? Int ?? 0
            guard layer == 0 else { continue }

            let alpha = info[kCGWindowAlpha as String] as? CGFloat ?? 1
            guard alpha > 0.05 else { continue }

            guard let windowNumber = info[kCGWindowNumber as String] as? NSNumber else { continue }
            let windowID = CGWindowID(windowNumber.uint32Value)

            guard let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                  rect.width >= 32,
                  rect.height >= 32
            else { continue }

            guard rect.contains(cgPoint) else { continue }

            let ownerName = info[kCGWindowOwnerName as String] as? String ?? ""
            return ScreenshotWindowTarget(
                windowID: windowID,
                boundsCG: rect,
                ownerPID: ownerPID,
                ownerName: ownerName
            )
        }
        return nil
    }

    /// AppKit 全局点 → CG 显示空间点。
    static func cgPoint(fromAppKit point: CGPoint) -> CGPoint {
        guard let primary = NSScreen.screens.first else { return point }
        let cgY = primary.frame.height - point.y
        return CGPoint(x: point.x, y: cgY)
    }

    /// CG 显示矩形 → AppKit 全局矩形。
    static func appKitRect(fromCG rect: CGRect) -> CGRect {
        guard let primary = NSScreen.screens.first else { return rect }
        let bottomY = primary.frame.height - (rect.origin.y + rect.height)
        return CGRect(x: rect.origin.x, y: bottomY, width: rect.width, height: rect.height)
    }

    /// AppKit 全局矩形 → CG 显示矩形（供 ScreenCaptureKit）。
    static func cgRect(fromAppKit rect: CGRect) -> CGRect {
        guard let primary = NSScreen.screens.first else { return rect }
        let topFromBottom = rect.origin.y + rect.height
        let cgY = primary.frame.height - topFromBottom
        return CGRect(x: rect.origin.x, y: cgY, width: rect.width, height: rect.height)
    }
}
