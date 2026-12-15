import CoreGraphics
import Foundation

/// 胶囊态定义：**无硬件刘海**（顶无遮挡）= 胶囊；**有硬件刘海** = 非胶囊贴合。
/// 与是否「外接屏」无关——只认系统刘海检测（`safeAreaInsets` + `auxiliaryTop*Area`）。
///
/// **空闲藏条 / 是否胶囊**等判决转发 `LockedInvariants.Capsule`；禁止在此再抄分支。
enum IslandCapsulePresentation {
    /// 胶囊顶边与屏幕顶的空隙（pt）。
    static let topGap = LockedInvariants.Capsule.topGap
    /// 合成收起热区宽（外接无真实刘海）。
    static let syntheticNotchWidth = LockedInvariants.Capsule.syntheticNotchWidth
    /// 合成收起热区高（与常驻小岛同量级）。
    static let syntheticNotchHeight = LockedInvariants.Capsule.syntheticNotchHeight
    /// 外接双翼半岛中缝（禁止用假刘海宽当中空）。
    static let dualWingCenterGap = LockedInvariants.Capsule.dualWingCenterGap

    static func dualFlushCenterWidth(
        isCapsulePresentation: Bool,
        hardwareOrSyntheticNotchWidth: CGFloat,
        rightIsOrb: Bool
    ) -> CGFloat {
        LockedInvariants.Capsule.dualFlushCenterWidth(
            isCapsulePresentation: isCapsulePresentation,
            hardwareOrSyntheticNotchWidth: hardwareOrSyntheticNotchWidth,
            rightIsOrb: rightIsOrb
        )
    }

    /// 胶囊态：单 tip 居中一颗；双 tip / `.dual` 才左右分。内置仍贴刘海左右翼。
    static func soloTipUsesCenteredCapsule(isCapsulePresentation: Bool) -> Bool {
        isCapsulePresentation
    }
    /// 展开 / 普通 tip：内容相对胶囊壳的边距（上下左右同值）。
    /// 比刘海态 `contentBottom`（7）更大，避免贴圆弧显得挤、切角。
    static let expandedContentInset: CGFloat = 16
    /// 胶囊四角半径下限（再经面板半高钳制）；比默认设置 18 更圆润。
    static let cornerRadiusFloor: CGFloat = 28
    /// 空闲隐藏时合成热区偏小：悬停判定相对 notchFrame 外扩，避免难命中。
    static let idleHoverOutsetX: CGFloat = 28
    static let idleHoverOutsetY: CGFloat = 10

    static func isActive(hasHardwareNotch: Bool) -> Bool {
        LockedInvariants.Capsule.isActive(hasHardwareNotch: hasHardwareNotch)
    }

    /// 胶囊顶距；调试可覆盖（把胶囊挪到真刘海下方便于目测）。
    private static var resolvedTopGap: CGFloat {
        #if DEBUG
        if let override = IslandDebugOverrides.capsuleTopGapOverride { return override }
        #endif
        return topGap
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
        LockedInvariants.Capsule.effectiveExpandedForIdleHide(
            isExpanded: isExpanded,
            hasNotice: hasNotice,
            hasCompactResident: hasCompactResident,
            pointerOverIsland: pointerOverIsland,
            settingsLivePreview: settingsLivePreview
        )
    }

    /// 收起且无 tip / 无媒体·下载·计时待命时：隐藏空黑岛（胶囊与有刘海屏一律）。
    /// 仍保留悬停热区：有控制台等可展开页时，移入可展开；纯空态悬停不展开（由既有 `allowsHoverExpand` 闸）。
    static func shouldHideIdleVisual(
        isCapsule: Bool,
        isExpanded: Bool,
        hasNotice: Bool,
        hasCompactResident: Bool
    ) -> Bool {
        LockedInvariants.Capsule.shouldHideIdleVisual(
            isCapsule: isCapsule,
            isExpanded: isExpanded,
            hasNotice: hasNotice,
            hasCompactResident: hasCompactResident
        )
    }

    /// 无刘海屏上的合成几何：热区贴在顶留白下方、水平居中。
    static func makeGeometry(
        screenID: CGDirectDisplayID,
        screenFrame: CGRect
    ) -> NotchGeometry {
        let height = syntheticNotchHeight
        let width = min(syntheticNotchWidth, max(80, screenFrame.width - 80))
        let gap = resolvedTopGap
        let notchFrame = CGRect(
            x: screenFrame.midX - width / 2,
            y: screenFrame.maxY - gap - height,
            width: width,
            height: height
        )
        return NotchGeometry(
            screenID: screenID,
            screenFrame: screenFrame,
            notchFrame: notchFrame,
            hasNotch: false,
            topGap: gap
        )
    }
}
