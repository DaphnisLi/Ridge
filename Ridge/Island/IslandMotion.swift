import SwiftUI

/// 岛壳级动效令牌：展开/收起、全岛↔半岛 / 单↔双颗；禁止各 widget 再抄一套弹簧。
/// `animationSpeed` 为设置倍率（标准 1.5×）；数值按 **1.0×** 标定。
/// PRODUCT：展开/收起无壳层动画（瞬时）；待命形态 morph 仍可开。
enum IslandMotion {
    /// 展开/收起是否做壳宽高插值。当前关闭。
    static let expandAnimationEnabled: Bool = false

    /// 历史令牌（展开动画关闭后不驱动壳层）。
    static let expandResponseAt1x: Double = 0.90
    static let expandDamping: Double = 0.90
    static let expandCapsuleDamping: Double = 0.88

    /// 全岛↔半岛 / 单颗↔双颗（收起待命形态）response（1.0×）。
    static let morphResponseAt1x: Double = 0.70
    static let morphDamping: Double = 0.92

    /// 收起内容保活：展开动画关闭后为 0（内容与壳同帧切待命）。
    static let collapseContentHoldAt1x: Double = 0

    static let capsuleCollapsedScale: CGFloat = 0.988
    static let notchCollapsedScale: CGFloat = 1.0

    static let contentFadeAt1x: Double = 0.32

    /// 冷启动壳 morph 抑制：避开 Now Playing 首轮「窄刘海 → 播放岛」横向生长（约 1.5s）。
    static let launchShellMorphSuppressNanoseconds: UInt64 = 1_500_000_000

    /// 展开/收起壳层动画；关闭时返回 nil（瞬时）。
    static func expandSpring(animationSpeed: Double, isCapsule: Bool) -> Animation? {
        guard expandAnimationEnabled else { return nil }
        let response = expandResponseAt1x / max(animationSpeed, 0.25)
        let damping = isCapsule ? expandCapsuleDamping : expandDamping
        return .spring(response: response, dampingFraction: damping)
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
        let seconds = collapseContentHoldAt1x / max(animationSpeed, 0.25)
        return UInt64(max(0.05, seconds) * 1_000_000_000)
    }

    static func shellScale(isExpanded: Bool, isCapsule: Bool) -> CGFloat {
        if isCapsule {
            return isExpanded ? 1.0 : capsuleCollapsedScale
        }
        return isExpanded ? 1.0 : notchCollapsedScale
    }
}

/// 冷启动壳 morph 门闩：进程级 `ObservableObject`，避免 `refreshRoot` 重建 View 时再滑一次。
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
