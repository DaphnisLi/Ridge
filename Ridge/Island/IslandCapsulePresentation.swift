import CoreGraphics
import Foundation

/// 外接（无硬件刘海）屏幕上的胶囊态：顶留白、四角圆、合成收起热区。
/// 有刘海时永远不启用；开关关时无刘海屏不展示岛（与历史行为一致）。
enum IslandCapsulePresentation {
    /// 胶囊顶边与屏幕顶的空隙（pt）。
    static let topGap: CGFloat = 10
    /// 合成收起热区宽（外接无真实刘海）。
    static let syntheticNotchWidth: CGFloat = 200
    /// 合成收起热区高（与常驻小岛同量级）。
    static let syntheticNotchHeight: CGFloat = 36

    static func isActive(hasHardwareNotch: Bool, settingEnabled: Bool) -> Bool {
        !hasHardwareNotch && settingEnabled
    }

    /// 无刘海屏上的合成几何：热区贴在顶留白下方、水平居中。
    static func makeGeometry(
        screenID: CGDirectDisplayID,
        screenFrame: CGRect
    ) -> NotchGeometry {
        let height = syntheticNotchHeight
        let width = min(syntheticNotchWidth, max(80, screenFrame.width - 80))
        let notchFrame = CGRect(
            x: screenFrame.midX - width / 2,
            y: screenFrame.maxY - topGap - height,
            width: width,
            height: height
        )
        return NotchGeometry(
            screenID: screenID,
            screenFrame: screenFrame,
            notchFrame: notchFrame,
            hasNotch: false,
            topGap: topGap
        )
    }
}
