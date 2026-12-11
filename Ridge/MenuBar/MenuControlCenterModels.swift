import Foundation

/// 控制中心磁贴 id（稳定，供日志 / 测试）。
enum MenuControlCenterTileID: String, CaseIterable, Identifiable {
    case ocrSelect
    case colorPick
    case screenshot
    case screenRecord
    case countUp
    case countdown
    case shelf
    case stocks
    case volume
    case projects

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .ocrSelect: return "text.viewfinder"
        case .colorPick: return "eyedropper"
        case .screenshot: return "camera.viewfinder"
        case .screenRecord: return "record.circle"
        case .countUp: return "stopwatch"
        case .countdown: return "timer"
        case .shelf: return "tray.full.fill"
        case .stocks: return "chart.line.uptrend.xyaxis"
        case .volume: return "speaker.wave.2.fill"
        case .projects: return "internaldrive.fill"
        }
    }

    /// 点按后升起屏底弹层的磁贴。
    var opensBottomSheet: Bool {
        switch self {
        case .shelf, .stocks, .volume, .projects: return true
        default: return false
        }
    }

    /// 点按会打开下一级面板（倒计时二级 / 屏底弹层）→ 悬停右侧出箭头。
    var showsNavigateChevronOnHover: Bool {
        self == .countdown || opensBottomSheet
    }
}

/// 控制中心底栏常驻模块（编辑控制可显隐；不参与磁贴拖排）。
/// 展示顺序：世界时钟 → 外设电量（PRODUCT §6.1）。
enum ControlCenterResidentID: String, CaseIterable, Identifiable {
    case worldClock
    case peripherals

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .worldClock: return "globe"
        case .peripherals: return "battery.100"
        }
    }
}

enum MenuControlCenterSheetKind: String, Identifiable {
    case shelf
    case stocks
    case volume
    case projects

    var id: String { rawValue }

    init?(tile: MenuControlCenterTileID) {
        switch tile {
        case .shelf: self = .shelf
        case .stocks: self = .stocks
        case .volume: self = .volume
        case .projects: self = .projects
        default: return nil
        }
    }
}
