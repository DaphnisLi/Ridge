import SwiftUI

/// 岛壳级动效令牌：展开/收起撑开、全岛↔半岛 / 单↔双颗生长共用；禁止各 widget 再抄一套弹簧。
/// `animationSpeed` 为设置倍率（标准 1.5×）；数值按 **1.0×** 标定。
/// 取向：展开/收起一条弹簧、收起时内容随壳裁切；内容/磨砂禁交叉淡入（PRODUCT：平缓无幻影）。
enum IslandMotion {
    /// 展开/收起弹簧 response（1.0× ≈0.72s；标准 1.5× ≈0.48s）。偏长，过渡更顺。
    static let expandResponseAt1x: Double = 0.72
    /// 展开/收起阻尼：略低于临界，收得干净但不发死。
    static let expandDamping: Double = 0.90
    /// 胶囊展开同向略软一点。
    static let expandCapsuleDamping: Double = 0.88

    /// 全岛↔半岛 / 单颗↔双颗（收起待命形态）response（1.0×）。
    static let morphResponseAt1x: Double = 0.70
    /// 形态阻尼。
    static let morphDamping: Double = 0.92

    /// 收起：展开内容随壳裁切保留时长（1.0× 秒）；到点再瞬时切待命，避免空黑。
    static let collapseContentHoldAt1x: Double = 0.42

    /// 胶囊收起态相对展开的极轻缩小（顶锚）；过大易「弹出感」。
    static let capsuleCollapsedScale: CGFloat = 0.988
    /// 刘海收起相对展开：几乎不缩，避免离缝。
    static let notchCollapsedScale: CGFloat = 1.0

    /// 形态内容淡（仅非展开切换场景）；展开/收起内容换页勿用，会叠影。
    static let contentFadeAt1x: Double = 0.32

    /// 冷启动壳 morph 抑制：避开 Now Playing 首轮「窄刘海 → 播放岛」横向生长（约 1.5s）。
    static let launchShellMorphSuppressNanoseconds: UInt64 = 1_500_000_000

    static func expandSpring(animationSpeed: Double, isCapsule: Bool) -> Animation {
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

    /// 收起时展开内容保留时长（纳秒），随动画速度缩放。
    static func collapseContentHoldNanoseconds(animationSpeed: Double) -> UInt64 {
        let seconds = collapseContentHoldAt1x / max(animationSpeed, 0.25)
        return UInt64(max(0.05, seconds) * 1_000_000_000)
    }

    /// 壳层 scale：胶囊收起略小；刘海保持 1。锚点须用顶心（见 ContentView）。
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
