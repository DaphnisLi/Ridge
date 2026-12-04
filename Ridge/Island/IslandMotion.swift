import SwiftUI

/// 岛壳级动效令牌（分轴，逐帧驱动）。
/// - 宽：参考页「Apple Fluid Spring」阻尼振子（m=1, k=100, c=11.0，ζ≈0.55）
///   → 水平方向带可见回弹/抖动；再降刚度让收起后摆动更慢，高轴落定后仍会左右摆几下
/// - 高：展开 `timingCurve(0.22, 1, 0.36, 1)` @450ms；收起 300ms（更快，缩短空黑壳窗口）
/// - 由 `IslandShellSpringDriver` 逐帧写 shellWidth/Height：`.animation(value:)` 在本 App 的
///   NSHostingView 根视图替换路径下不生效；两条 `withAnimation` 同帧又并轨
/// - 壳必须 **双 `.frame`**（先高后宽）；同 frame 写宽高会并轨
/// - 壳底子树**禁止** `transaction { animation = nil }`，否则黑底瞬移只剩内容在动
/// - 壳贴顶水平居中；禁逐帧改 NSWindow.frame
enum IslandMotion {
    static let expandAnimationEnabled: Bool = true

    /// 壳高轴时长：展开 450ms、收起 300ms（更快；宽度回弹幅度不变）。
    static let expandDurationAt1x: Double = 0.45
    static let collapseDurationAt1x: Double = 0.30

    /// 宽轴弹簧：response 对齐展开时长，阻尼 0.80 → 轻弹（兼容旧读数）。
    static let expandWidthResponseAt1x: Double = expandDurationAt1x
    static let expandWidthDamping: Double = 0.80

    /// 参考页 SwiftUI 物理弹簧：ζ≈0.55 → 可见回弹/抖动；再降刚度让收起后左右摆动更慢。
    static let expandSpringMass: Double = 1.0
    static let expandSpringStiffness: Double = 100.0
    static let expandSpringDamping: Double = 11.0

    /// 宽轴贝塞尔控制点（与 HTML 参考 1:1）：末端 1.08 → 轻过冲。
    static let expandWidthCurveX1: Double = 0.2
    static let expandWidthCurveY1: Double = 0.9
    static let expandWidthCurveX2: Double = 0.32
    static let expandWidthCurveY2: Double = 1.08

    static let expandHeightCurveX1: Double = 0.22
    static let expandHeightCurveY1: Double = 1.0
    static let expandHeightCurveX2: Double = 0.36
    static let expandHeightCurveY2: Double = 1.0

    /// 兼容旧读数。
    static let expandResponseAt1x: Double = expandWidthResponseAt1x
    static let expandDamping: Double = expandWidthDamping
    static let expandCapsuleDamping: Double = expandWidthDamping
    static let expandHeightDurationAt1x: Double = expandDurationAt1x

    static let morphResponseAt1x: Double = 0.70
    static let morphDamping: Double = 0.92

    static let collapseContentHoldAt1x: Double = 0.02

    static let capsuleCollapsedScale: CGFloat = 0.988
    static let notchCollapsedScale: CGFloat = 1.0

    static let contentFadeAt1x: Double = 0.32

    /// 内容分支入场：淡入 + 自上沿轻微缩放。
    /// 旧分支瞬时移除（不做交叉淡入 / 叠影），只给新内容做单向入场。
    static let contentRevealScale: CGFloat = 0.975

    static let launchShellMorphSuppressNanoseconds: UInt64 = 1_500_000_000

    static func expandSpring(animationSpeed: Double, isCapsule: Bool) -> Animation? {
        expandWidthAnimation(animationSpeed: animationSpeed, isCapsule: isCapsule)
    }

    /// 壳弹簧（绝对值，不跟 animationSpeed）：轻微欠阻尼，带一次可见回弹。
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

    /// 展开/收起内容入场动画（略快于壳，壳还在生长时内容先落位）。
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
