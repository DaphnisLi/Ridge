#if DEBUG
import CoreGraphics
import Foundation

/// 实机验收用调试开关（仅 DEBUG；Release 不编译）。
/// - `ridge.debug.forceCapsule`：有刘海机上强制走胶囊态，逐态核对胶囊布局。
/// - `ridge.debug.capsuleTopGap`：强制胶囊时的顶距覆盖；把胶囊挪到硬件刘海下方，避免被真刘海挡住无法目测。
/// - `ridge.debug.testLabAction`：按名触发 `IslandTestHarness`，供脚本逐态上岛后截图量测。
enum IslandDebugOverrides {
    static let forceCapsuleKey = "ridge.debug.forceCapsule"
    static let capsuleTopGapKey = "ridge.debug.capsuleTopGap"
    static let testLabActionKey = "ridge.debug.testLabAction"

    static var forcesCapsulePresentation: Bool {
        UserDefaults.standard.bool(forKey: forceCapsuleKey)
    }

    /// > 0 才生效；0 / 未设 = 用产品顶距。
    static var capsuleTopGapOverride: CGFloat? {
        let raw = UserDefaults.standard.double(forKey: capsuleTopGapKey)
        return raw > 0 ? CGFloat(raw) : nil
    }
}
#endif
