import AppKit
import Carbon.HIToolbox
import CoreGraphics
import Foundation

/// 可持久化的全局快捷键和弦（Carbon keyCode + modifiers）。
struct HotKeyChord: Codable, Equatable, Hashable {
    var keyCode: UInt32
    /// Carbon：`cmdKey` / `optionKey` / `shiftKey` / `controlKey` 位或。
    var carbonModifiers: UInt32

    /// 取色默认：⌥⌘C。
    static let colorPickDefault = HotKeyChord(
        keyCode: UInt32(kVK_ANSI_C),
        carbonModifiers: UInt32(cmdKey | optionKey)
    )

    /// 框选文字提取默认：⌥⌘T。
    static let ocrSelectDefault = HotKeyChord(
        keyCode: UInt32(kVK_ANSI_T),
        carbonModifiers: UInt32(cmdKey | optionKey)
    )

    /// 下载完成「打开」默认：⌘O。
    static let downloadCompleteDefault = HotKeyChord(
        keyCode: UInt32(kVK_ANSI_O),
        carbonModifiers: UInt32(cmdKey)
    )

    /// 截屏默认：⌥⌘S。
    static let screenshotShortDefault = HotKeyChord(
        keyCode: UInt32(kVK_ANSI_S),
        carbonModifiers: UInt32(cmdKey | optionKey)
    )

    /// 长截屏默认：⌥⌘L。
    static let screenshotLongDefault = HotKeyChord(
        keyCode: UInt32(kVK_ANSI_L),
        carbonModifiers: UInt32(cmdKey | optionKey)
    )

    /// 录屏默认：⌥⌘R。
    static let screenRecordDefault = HotKeyChord(
        keyCode: UInt32(kVK_ANSI_R),
        carbonModifiers: UInt32(cmdKey | optionKey)
    )

    var hasModifiers: Bool {
        carbonModifiers & UInt32(cmdKey | optionKey | shiftKey | controlKey) != 0
    }

    /// 与本地 `NSEvent.keyDown` 比对（忽略 Caps Lock 等非设备独立位）。
    func matches(_ event: NSEvent) -> Bool {
        guard UInt32(event.keyCode) == keyCode else { return false }
        var carbon: UInt32 = 0
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags.contains(.control) { carbon |= UInt32(controlKey) }
        if flags.contains(.option) { carbon |= UInt32(optionKey) }
        if flags.contains(.shift) { carbon |= UInt32(shiftKey) }
        if flags.contains(.command) { carbon |= UInt32(cmdKey) }
        return carbon == carbonModifiers
    }

    /// 展示串，如 `⌥⌘C`。
    var displayString: String {
        var parts: [String] = []
        if carbonModifiers & UInt32(controlKey) != 0 { parts.append("⌃") }
        if carbonModifiers & UInt32(optionKey) != 0 { parts.append("⌥") }
        if carbonModifiers & UInt32(shiftKey) != 0 { parts.append("⇧") }
        if carbonModifiers & UInt32(cmdKey) != 0 { parts.append("⌘") }
        parts.append(Self.keyLabel(keyCode: keyCode))
        return parts.joined()
    }

    static func from(nsEvent event: NSEvent) -> HotKeyChord? {
        // 忽略纯修饰键。
        let pureModifiers: Set<UInt16> = [
            UInt16(kVK_Shift), UInt16(kVK_RightShift),
            UInt16(kVK_Control), UInt16(kVK_RightControl),
            UInt16(kVK_Option), UInt16(kVK_RightOption),
            UInt16(kVK_Command), UInt16(kVK_RightCommand),
            UInt16(kVK_Function)
        ]
        guard !pureModifiers.contains(event.keyCode) else { return nil }

        var carbon: UInt32 = 0
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags.contains(.control) { carbon |= UInt32(controlKey) }
        if flags.contains(.option) { carbon |= UInt32(optionKey) }
        if flags.contains(.shift) { carbon |= UInt32(shiftKey) }
        if flags.contains(.command) { carbon |= UInt32(cmdKey) }

        return HotKeyChord(keyCode: UInt32(event.keyCode), carbonModifiers: carbon)
    }

    /// 从 CGEvent 解析（录制时 HID tap 用，可看见系统保留键如 ⌃⌘D）。
    static func from(cgEvent event: CGEvent) -> HotKeyChord? {
        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let pureModifiers: Set<UInt16> = [
            UInt16(kVK_Shift), UInt16(kVK_RightShift),
            UInt16(kVK_Control), UInt16(kVK_RightControl),
            UInt16(kVK_Option), UInt16(kVK_RightOption),
            UInt16(kVK_Command), UInt16(kVK_RightCommand),
            UInt16(kVK_Function)
        ]
        guard !pureModifiers.contains(keyCode) else { return nil }

        var carbon: UInt32 = 0
        let flags = event.flags
        if flags.contains(.maskControl) { carbon |= UInt32(controlKey) }
        if flags.contains(.maskAlternate) { carbon |= UInt32(optionKey) }
        if flags.contains(.maskShift) { carbon |= UInt32(shiftKey) }
        if flags.contains(.maskCommand) { carbon |= UInt32(cmdKey) }

        return HotKeyChord(keyCode: UInt32(keyCode), carbonModifiers: carbon)
    }

    private static func keyLabel(keyCode: UInt32) -> String {
        switch Int(keyCode) {
        case kVK_ANSI_A: return "A"
        case kVK_ANSI_B: return "B"
        case kVK_ANSI_C: return "C"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_H: return "H"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_L: return "L"
        case kVK_ANSI_M: return "M"
        case kVK_ANSI_N: return "N"
        case kVK_ANSI_O: return "O"
        case kVK_ANSI_P: return "P"
        case kVK_ANSI_Q: return "Q"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_S: return "S"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_V: return "V"
        case kVK_ANSI_W: return "W"
        case kVK_ANSI_X: return "X"
        case kVK_ANSI_Y: return "Y"
        case kVK_ANSI_Z: return "Z"
        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"
        case kVK_Space: return "Space"
        case kVK_Return: return "↩"
        case kVK_Escape: return "⎋"
        case kVK_Tab: return "⇥"
        case kVK_Delete: return "⌫"
        case kVK_ForwardDelete: return "⌦"
        case kVK_LeftArrow: return "←"
        case kVK_RightArrow: return "→"
        case kVK_UpArrow: return "↑"
        case kVK_DownArrow: return "↓"
        case kVK_F1: return "F1"
        case kVK_F2: return "F2"
        case kVK_F3: return "F3"
        case kVK_F4: return "F4"
        case kVK_F5: return "F5"
        case kVK_F6: return "F6"
        case kVK_F7: return "F7"
        case kVK_F8: return "F8"
        case kVK_F9: return "F9"
        case kVK_F10: return "F10"
        case kVK_F11: return "F11"
        case kVK_F12: return "F12"
        default:
            return "#\(keyCode)"
        }
    }
}
