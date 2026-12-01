import SwiftUI

/// 岛壳级动效令牌：展开/收起撑开、全岛↔半岛 / 单↔双颗生长共用；禁止各 widget 再抄一套弹簧。
/// `animationSpeed` 为设置倍率（标准 1.5×）；数值按 **1.0×** 标定。
/// 取向：偏长、近临界阻尼，过渡平缓、少回弹（尤其全岛↔半岛宽变）。
enum IslandMotion {
    /// 展开/收起弹簧 response（1.0× 下约 0.54s，标准 1.5× ≈ 0.36s）。
    static let expandResponseAt1x: Double = 0.54
    /// 展开/收起阻尼（刘海）；近临界，收回不甩。
    static let expandDamping: Double = 0.94
    /// 胶囊展开同向略软一点。
    static let expandCapsuleDamping: Double = 0.92

    /// 全岛↔半岛 / 单颗↔双颗 等形态切换 response（1.0×，明显长于展开）。
    static let morphResponseAt1x: Double = 0.74
    /// 形态阻尼：近临界，宽高插值几乎无弹。
    static let morphDamping: Double = 0.98

    /// 胶囊收起态相对展开的极轻缩小（顶锚）；过大易「弹出感」。
    static let capsuleCollapsedScale: CGFloat = 0.988
    /// 刘海收起相对展开：几乎不缩，避免离缝。
    static let notchCollapsedScale: CGFloat = 1.0

    /// 形态切换时内容交叉淡的参考时长（秒，1.0×）；跟 morph 同量级。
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
