import SwiftUI

/// 岛壳级动效令牌：展开/收起撑开、全岛↔半岛 / 单↔双颗生长共用；禁止各 widget 再抄一套弹簧。
/// `animationSpeed` 为设置倍率（标准 1.5×）；数值按 **1.0×** 标定。
/// 取向：壳尺寸偏长近临界；内容/磨砂切换禁交叉淡入（PRODUCT：平缓但无幻影）。
enum IslandMotion {
    /// 展开/收起弹簧 response（1.0× 下约 0.62s，标准 1.5× ≈ 0.41s）。
    static let expandResponseAt1x: Double = 0.62
    /// 展开/收起阻尼（刘海）；近临界，收回不甩。
    static let expandDamping: Double = 0.96
    /// 胶囊展开同向略软一点。
    static let expandCapsuleDamping: Double = 0.95

    /// 全岛↔半岛 / 单颗↔双颗 / 面板尺寸 等形态切换 response（1.0×，长于展开）。
    static let morphResponseAt1x: Double = 0.80
    /// 形态阻尼：近临界，宽高插值几乎无弹。
    static let morphDamping: Double = 0.98

    /// 胶囊收起态相对展开的极轻缩小（顶锚）；过大易「弹出感」。
    static let capsuleCollapsedScale: CGFloat = 0.988
    /// 刘海收起相对展开：几乎不缩，避免离缝。
    static let notchCollapsedScale: CGFloat = 1.0

    /// 形态内容淡（仅非展开切换场景）；展开/收起内容换页勿用，会叠影。
    static let contentFadeAt1x: Double = 0.32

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

    /// 壳层 scale：胶囊收起略小；刘海保持 1。锚点须用顶心（见 ContentView）。
    static func shellScale(isExpanded: Bool, isCapsule: Bool) -> CGFloat {
        if isCapsule {
            return isExpanded ? 1.0 : capsuleCollapsedScale
        }
        return isExpanded ? 1.0 : notchCollapsedScale
    }
}
