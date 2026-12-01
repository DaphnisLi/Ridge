import CoreGraphics
import Foundation

/// 无硬件刘海屏幕上的胶囊态：顶留白、四角圆、合成收起热区。
/// 刘海检测走系统 API（`safeAreaInsets` + `auxiliaryTop*Area`）；有刘海永远不启用。
enum IslandCapsulePresentation {
    /// 胶囊顶边与屏幕顶的空隙（pt）。
    static let topGap: CGFloat = 12
    /// 合成收起热区宽（外接无真实刘海）。
    static let syntheticNotchWidth: CGFloat = 200
    /// 合成收起热区高（与常驻小岛同量级）。
    static let syntheticNotchHeight: CGFloat = 36
    /// 展开 / 普通 tip：内容相对胶囊壳的边距（上下左右同值）。
    /// 比刘海态 `contentBottom`（7）更大，避免贴圆弧显得挤、切角。
    static let expandedContentInset: CGFloat = 16
    /// 胶囊四角半径下限（再经面板半高钳制）；比默认设置 18 更圆润。
    static let cornerRadiusFloor: CGFloat = 28
    /// 空闲隐藏时合成热区偏小：悬停判定相对 notchFrame 外扩，避免难命中。
    static let idleHoverOutsetX: CGFloat = 28
    static let idleHoverOutsetY: CGFloat = 10

    static func isActive(hasHardwareNotch: Bool) -> Bool {
        !hasHardwareNotch
    }

    /// 悬停 / 可点判定用的热区（胶囊略外扩；刘海原样）。
    static func hoverNotchFrame(for geometry: NotchGeometry) -> CGRect {
        let frame = geometry.notchFrame
        guard geometry.isCapsulePresentation else { return frame }
        return frame.insetBy(dx: -idleHoverOutsetX, dy: -idleHoverOutsetY)
    }

    /// 展开页 / 普通通知：用胶囊对称边距；翼 tip / 双槽 / 圆岛仍走各自 chrome。
    static func usesExpandedContentInsets(surface: IslandChrome.Surface) -> Bool {
        switch surface {
        case .expanded, .notice, .shortBelowNotchTip:
            return true
        case .notchWingTip, .dualFlush, .notchRightOrb:
            return false
        }
    }

    /// 是否按「展开」参与空闲隐藏结算。
    /// 展开中一律视为展开（悬停控制台 / 媒体大面板必须能显形）；tip 收起闪空黑由通知侧先 collapse 再撤页兜住，勿用指针旗把展开态又藏回去。
    static func effectiveExpandedForIdleHide(
        isExpanded: Bool,
        hasNotice: Bool,
        hasCompactResident: Bool,
        pointerOverIsland: Bool,
        settingsLivePreview: Bool
    ) -> Bool {
        _ = hasNotice
        _ = hasCompactResident
        _ = pointerOverIsland
        _ = settingsLivePreview
        return isExpanded
    }

    /// 胶囊收起且无 tip / 无媒体·下载·计时待命时：隐藏空黑胶囊。
    /// 仍保留悬停热区：有控制台等可展开页时，移入可展开；纯空态悬停不展开（由既有 `allowsHoverExpand` 闸）。
    static func shouldHideIdleVisual(
        isCapsule: Bool,
        isExpanded: Bool,
        hasNotice: Bool,
        hasCompactResident: Bool
    ) -> Bool {
        guard isCapsule, !isExpanded else { return false }
        if hasNotice || hasCompactResident { return false }
        return true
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
