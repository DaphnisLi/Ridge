import SwiftUI

/// 岛壳级动效令牌。
/// PRODUCT / 实验室「Apple Fluid Spring」：
/// - 宽：620ms + bounce≈0.18（对应实验室横向轻过冲；壳宽用 spring，timingCurve 过冲在布局上几乎不可见）
/// - 高：`cubic-bezier(0.22, 1, 0.36, 1)` @ 620ms（竖向零回弹）
/// - 壳贴顶水平居中；禁逐帧改 NSWindow.frame；禁同帧双 withAnimation 并轨
enum IslandMotion {
    static let expandAnimationEnabled: Bool = true

    /// 与实验室一致：620ms 绝对值。
    static let expandDurationAt1x: Double = 0.62

    /// 实验室宽曲线控制点（文档锚点）；运行时宽轴改用 spring(bounce:)。
    static let expandWidthCurveX1: Double = 0.2
    static let expandWidthCurveY1: Double = 0.9
    static let expandWidthCurveX2: Double = 0.32
    static let expandWidthCurveY2: Double = 1.08

    /// 横向跳动强度（0…1）；对齐实验室「轻过冲」，略抬以便壳宽可感。
    static let expandWidthBounce: Double = 0.18

    static let expandHeightCurveX1: Double = 0.22
    static let expandHeightCurveY1: Double = 1.0
    static let expandHeightCurveX2: Double = 0.36
    static let expandHeightCurveY2: Double = 1.0

    /// 兼容旧读数。
    static let expandResponseAt1x: Double = expandDurationAt1x
    static let expandDamping: Double = 0.80
    static let expandCapsuleDamping: Double = 0.80
    static let expandHeightDurationAt1x: Double = expandDurationAt1x

    static let morphResponseAt1x: Double = 0.70
    static let morphDamping: Double = 0.92

    static let collapseContentHoldAt1x: Double = expandDurationAt1x

    static let capsuleCollapsedScale: CGFloat = 0.988
    static let notchCollapsedScale: CGFloat = 1.0

    static let contentFadeAt1x: Double = 0.32

    static let launchShellMorphSuppressNanoseconds: UInt64 = 1_500_000_000

    static func expandSpring(animationSpeed: Double, isCapsule: Bool) -> Animation? {
        expandWidthAnimation(animationSpeed: animationSpeed, isCapsule: isCapsule)
    }

    /// 横向轻跳动（绝对值，不跟 animationSpeed）。
    static func expandWidthAnimation(animationSpeed: Double, isCapsule: Bool = false) -> Animation? {
        guard expandAnimationEnabled else { return nil }
        _ = animationSpeed
        _ = isCapsule
        return .spring(duration: expandDurationAt1x, bounce: expandWidthBounce)
    }

    /// 竖向零回弹贝塞尔。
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
