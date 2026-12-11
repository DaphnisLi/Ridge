import Carbon.HIToolbox
import Foundation

/// 系统级保留快捷键：本地 `keyDown` monitor 往往收不到，须 CGEvent tap 才能拦截并闪红。
enum HotKeySystemReserved {
    /// 系统会吃掉、无法用作 Ridge 全局热键的组合（如 ⌃⌘D 查词）。
    static func isReserved(_ chord: HotKeyChord) -> Bool {
        // ⌃⌘D：系统「查词 / Look Up」。
        chord.keyCode == UInt32(kVK_ANSI_D)
            && chord.carbonModifiers == UInt32(controlKey | cmdKey)
    }
}
