import SwiftUI

/// 岛壳级动效令牌。
/// PRODUCT / 实验室「Apple Fluid Spring」分轴：
/// - 宽：`spring(response: 0.62, dampingFraction: 0.80)`（横向轻弹）
/// - 高：`timingCurve(0.22, 1, 0.36, 1)` @ 620ms（竖向零回弹）
/// - 壳必须 **双 `.frame`**（先高后宽）各自绑曲线；同 frame 写宽高会并轨
/// - 壳贴顶水平居中；禁逐帧改 NSWindow.frame；禁同帧双 withAnimation
enum IslandMotion {
    static let expandAnimationEnabled: Bool = true

    /// 与实验室一致：620ms 绝对值。
    static let expandDurationAt1x: Double = 0.62

    /// 宽轴弹簧：response 对齐 620ms，阻尼 0.80 → 轻弹。
    static let expandWidthResponseAt1x: Double = expandDurationAt1x
    static let expandWidthDamping: Double = 0.80

    /// 实验室宽曲线控制点（文档锚点；运行时宽轴用 spring）。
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

    static let collapseContentHoldAt1x: Double = expandDurationAt1x

    static let capsuleCollapsedScale: CGFloat = 0.988
    static let notchCollapsedScale: CGFloat = 1.0

    static let contentFadeAt1x: Double = 0.32

    static let launchShellMorphSuppressNanoseconds: UInt64 = 1_500_000_000

    static func expandSpring(animationSpeed: Double, isCapsule: Bool) -> Animation? {
        expandWidthAnimation(animationSpeed: animationSpeed, isCapsule: isCapsule)
    }

    /// 横向轻弹弹簧（绝对值，不跟 animationSpeed）。
    static func expandWidthAnimation(animationSpeed: Double, isCapsule: Bool = false) -> Animation? {
        guard expandAnimationEnabled else { return nil }
        _ = animationSpeed
        _ = isCapsule
        return .spring(
            response: expandWidthResponseAt1x,
            dampingFraction: expandWidthDamping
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
