import SwiftUI

/// 岛壳级动效（分轴，逐帧驱动）。
/// **令牌真相源**：`LockedInvariants.ShellMotion`（用户强制锁定；未授权禁改数值）。
/// 本文件只转发 + 组装 `Animation` / 启动门闩。
enum IslandMotion {
    static var expandAnimationEnabled: Bool { LockedInvariants.ShellMotion.expandAnimationEnabled }

    static var expandDurationAt1x: Double { LockedInvariants.ShellMotion.expandDurationAt1x }
    static var collapseDurationAt1x: Double { LockedInvariants.ShellMotion.collapseDurationAt1x }

    static var expandWidthResponseAt1x: Double { expandDurationAt1x }
    static var expandWidthDamping: Double { LockedInvariants.ShellMotion.expandWidthDamping }

    static var expandSpringMass: Double { LockedInvariants.ShellMotion.expandSpringMass }
    static var expandSpringStiffness: Double { LockedInvariants.ShellMotion.expandSpringStiffness }
    static var expandSpringDamping: Double { LockedInvariants.ShellMotion.expandSpringDamping }

    static var expandWidthCurveX1: Double { LockedInvariants.ShellMotion.expandWidthCurveX1 }
    static var expandWidthCurveY1: Double { LockedInvariants.ShellMotion.expandWidthCurveY1 }
    static var expandWidthCurveX2: Double { LockedInvariants.ShellMotion.expandWidthCurveX2 }
    static var expandWidthCurveY2: Double { LockedInvariants.ShellMotion.expandWidthCurveY2 }

    static var expandHeightCurveX1: Double { LockedInvariants.ShellMotion.expandHeightCurveX1 }
    static var expandHeightCurveY1: Double { LockedInvariants.ShellMotion.expandHeightCurveY1 }
    static var expandHeightCurveX2: Double { LockedInvariants.ShellMotion.expandHeightCurveX2 }
    static var expandHeightCurveY2: Double { LockedInvariants.ShellMotion.expandHeightCurveY2 }

    static var expandResponseAt1x: Double { expandWidthResponseAt1x }
    static var expandDamping: Double { expandWidthDamping }
    static var expandCapsuleDamping: Double { expandWidthDamping }
    static var expandHeightDurationAt1x: Double { expandDurationAt1x }

    static var morphResponseAt1x: Double { LockedInvariants.ShellMotion.morphResponseAt1x }
    static var morphDamping: Double { LockedInvariants.ShellMotion.morphDamping }

    static var collapseContentHoldAt1x: Double { LockedInvariants.ShellMotion.collapseContentHoldAt1x }

    static var capsuleCollapsedScale: CGFloat { LockedInvariants.ShellMotion.capsuleCollapsedScale }
    static var notchCollapsedScale: CGFloat { LockedInvariants.ShellMotion.notchCollapsedScale }

    static var contentFadeAt1x: Double { LockedInvariants.ShellMotion.contentFadeAt1x }
    static var contentRevealScale: CGFloat { LockedInvariants.ShellMotion.contentRevealScale }

    static var launchShellMorphSuppressNanoseconds: UInt64 {
        LockedInvariants.ShellMotion.launchShellMorphSuppressNanoseconds
    }

    static func expandSpring(animationSpeed: Double, isCapsule: Bool) -> Animation? {
        expandWidthAnimation(animationSpeed: animationSpeed, isCapsule: isCapsule)
    }

    /// 壳宽轴弹簧（绝对值）：轻微欠阻尼，**仅水平**可见回弹。
    static func expandWidthAnimation(animationSpeed: Double, isCapsule: Bool = false) -> Animation? {
        guard expandAnimationEnabled else { return nil }
        _ = animationSpeed
        _ = isCapsule
        return .interpolatingSpring(
            mass: expandSpringMass,
            stiffness: expandSpringStiffness,
            damping: expandSpringDamping,
            initialVelocity: 0
        )
    }

    /// 竖向零回弹贝塞尔（驱动侧再夹紧起止高）。
    static func expandHeightAnimation(animationSpeed: Double) -> Animation? {
        guard expandAnimationEnabled else { return nil }
        _ = animationSpeed
        return .timingCurve(
            expandHeightCurveX1,
            expandHeightCurveY1,
            expandHeightCurveX2,
            expandHeightCurveY2,
            duration: expandDurationAt1x
        )
    }

    static func morphSpring(animationSpeed: Double) -> Animation {
        let response = morphResponseAt1x / max(animationSpeed, 0.25)
        return .spring(response: response, dampingFraction: morphDamping)
    }

    static func contentFade(animationSpeed: Double) -> Animation {
        .easeInOut(duration: contentFadeAt1x / max(animationSpeed, 0.25))
    }

    /// 展开内容入场：只淡入（竖向缩放恒 1）。
    static func contentReveal(animationSpeed: Double) -> Animation {
        .easeOut(duration: contentFadeAt1x / max(animationSpeed, 0.25))
    }

    static func collapseContentHoldNanoseconds(animationSpeed: Double) -> UInt64 {
        guard collapseContentHoldAt1x > 0 else { return 0 }
        _ = animationSpeed
        return UInt64(collapseContentHoldAt1x * 1_000_000_000)
    }

    static func shellScale(isExpanded: Bool, isCapsule: Bool) -> CGFloat {
        if isCapsule {
            return isExpanded ? 1.0 : capsuleCollapsedScale
        }
        return isExpanded ? 1.0 : notchCollapsedScale
    }
}

@MainActor
final class IslandLaunchShellMorphGate: ObservableObject {
    static let shared = IslandLaunchShellMorphGate()

    @Published private(set) var allowsMorph = false
    private var unlockTask: Task<Void, Never>?

    private init() {}

    func scheduleUnlockIfNeeded() {
        if allowsMorph { return }
        if unlockTask != nil { return }
        let suppressNs = IslandMotion.launchShellMorphSuppressNanoseconds
        AppLog.info("Island", "冷启动抑制壳 morph", [
            "suppressMs": Int(suppressNs / 1_000_000)
        ])
        unlockTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: suppressNs)
            guard !Task.isCancelled else { return }
            allowsMorph = true
            unlockTask = nil
            AppLog.info("Island", "冷启动壳 morph 已解禁")
        }
    }

    func resetForTests() {
        unlockTask?.cancel()
        unlockTask = nil
        allowsMorph = false
    }
}
