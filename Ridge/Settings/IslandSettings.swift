import AppKit
import Combine
import CoreGraphics
import Foundation

enum IslandDisplayStyle: String, CaseIterable, Identifiable {
    case notch
    case pillBelowMenuBar

    var id: String { rawValue }

    var title: String {
        switch self {
        case .notch: return L10n.Settings.styleNotch
        case .pillBelowMenuBar: return L10n.Settings.stylePill
        }
    }

    var subtitle: String {
        switch self {
        case .notch: return L10n.Settings.styleNotchSubtitle
        case .pillBelowMenuBar: return L10n.Settings.stylePillSubtitle
        }
    }
}

/// 灵动岛提示时间（秒）：瞬时 tip / 专注终局统一停留时长；设置页可输入。
/// 瞬时通知策略是 nonisolated 路径，直接读 UserDefaults，不经 `IslandSettings` 主线程实例。
enum IslandTipDuration {
    /// 首次安装 / 恢复默认：2 秒。
    static let defaultSeconds = 2
    static let range: ClosedRange<Int> = 1...10
    static let key = "island.tipDurationSeconds"

    static func clamped(_ seconds: Int) -> Int {
        min(max(seconds, range.lowerBound), range.upperBound)
    }

    static func resolvedSeconds() -> Int {
        // XCTest 进程固定用默认值，避免本机设置把套件里的时长断言打成非默认值。
        if NSClassFromString("XCTestCase") != nil { return defaultSeconds }
        return clamped(UserDefaults.standard.object(forKey: key) as? Int ?? defaultSeconds)
    }

    static func nanoseconds() -> UInt64 {
        UInt64(resolvedSeconds()) * 1_000_000_000
    }
}

/// 展开动画速度预设；倍率越大弹簧越快（response = 基线 / 倍率）。
enum IslandAnimationSpeedPreset: Double, CaseIterable, Identifiable {
    case smooth = 0.8
    case standard = 1.5
    case snap = 2.0

    var id: String { "\(rawValue)" }

    var title: String {
        switch self {
        case .smooth: return L10n.Settings.speedSmooth
        case .standard: return L10n.Settings.speedStandard
        case .snap: return L10n.Settings.speedSnap
        }
    }
}

/// 灵动岛窗口相关本地设置。
@MainActor
final class IslandSettings: ObservableObject {
    static let shared = IslandSettings()

    enum Defaults {
        /// 默认「标准」档；与设置页分段控件一致。
        static let animationSpeed = IslandAnimationSpeedPreset.standard.rawValue
        /// 全屏时禁用灵动岛；默认关闭。
        static let hideInFullscreen = false
        static let hapticIntensity = IslandHapticIntensity.medium
        /// 默认档：18 pt。
        static let bottomCornerRadius = 18.0
        /// 展开宽度（pt，逻辑像素）。
        static let expandedWidth: Double = 400
        static let theme = IslandTheme.midnight
        static let displayStyle = IslandDisplayStyle.notch
        /// 灵动岛提示时间（秒）：瞬时 tip / 专注终局统一停留时长。
        static let tipDurationSeconds = IslandTipDuration.defaultSeconds
    }

    /// 设置滑块范围（pt）；运行时还会按屏幕再钳制。
    static let expandedWidthRange: ClosedRange<Double> = 240...900

    /// 展开高度 = 刘海高 × 此倍率；固定不可调。
    static let fixedExpandedHeightScale: Double = 3.0

    private enum Key {
        static let animationSpeed = "island.animationSpeed"
        static let hideInFullscreen = "island.hideInFullscreen"
        static let hapticIntensity = "island.hapticIntensity"
        static let hapticFeedbackLegacy = "island.hapticFeedback"
        static let displayStyle = "island.displayStyle"
        static let selectedDisplayIDs = "island.selectedDisplayIDs"
        /// 一次性：空选（旧「自动」）与首装默认改为全选在线屏。
        static let displaySelectionAllDefault = "island.displaySelectionAllDefault.v1"
        static let bottomCornerRadius = "island.bottomCornerRadius"
        static let expandedWidth = "island.expandedWidth"
        static let theme = "island.theme"
        static let tipDurationSeconds = IslandTipDuration.key
        /// 旧版倍率 key，仅用于迁移。
        static let expandedWidthScaleLegacy = "island.expandedWidthScale"
        /// 一次性：全屏禁用曾改为默认关（历史）。
        static let hideFullscreenDefaultOff = "island.hideFullscreenDefaultOff.v1"
        /// 一次性：全屏禁用曾改为默认开（历史）。
        static let hideFullscreenDefaultOn = "island.hideFullscreenDefaultOn.v2"
        /// 一次性：全屏禁用改回默认关。
        static let hideFullscreenDefaultOffAgain = "island.hideFullscreenDefaultOff.v3"
        /// 一次性：默认动画从 1.0×/0.35s 提到 1.5×/更快基线。
        static let snappierMotionDefault = "island.snappierMotionDefault.v1"
        /// 一次性：旧预设「干脆=0.6 / 顺滑=1.6」与倍率含义反了，按档位映射到新预设。
        static let snappierMotionPresets = "island.snappierMotionPresets.v2"
        /// 一次性：展开速度默认改为「标准」档（覆盖曾停在疾速 2.0× 的安装）。
        static let standardMotionDefault = "island.standardMotionDefault.v1"
    }

    /// 动画速度倍率：越大越快。范围 0.5…2.0；默认「标准」1.5×。
    @Published var animationSpeed: Double {
        didSet { UserDefaults.standard.set(animationSpeed, forKey: Key.animationSpeed) }
    }

    /// 全屏时禁用灵动岛；默认关闭。
    @Published var hideInFullscreen: Bool {
        didSet { UserDefaults.standard.set(hideInFullscreen, forKey: Key.hideInFullscreen) }
    }

    /// 展开/收起震感档位。
    @Published var hapticIntensity: IslandHapticIntensity {
        didSet { UserDefaults.standard.set(hapticIntensity.rawValue, forKey: Key.hapticIntensity) }
    }

    /// 下圆角半径（pt）；上边两角固定直角。
    @Published var bottomCornerRadius: Double {
        didSet { UserDefaults.standard.set(bottomCornerRadius, forKey: Key.bottomCornerRadius) }
    }

    /// 展开宽度（pt）。
    @Published var expandedWidth: Double {
        didSet {
            let clamped = min(
                max(expandedWidth, Self.expandedWidthRange.lowerBound),
                Self.expandedWidthRange.upperBound
            )
            if clamped != expandedWidth {
                expandedWidth = clamped
                return
            }
            UserDefaults.standard.set(expandedWidth, forKey: Key.expandedWidth)
        }
    }

    /// 预设配色主题。
    @Published var theme: IslandTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: Key.theme) }
    }

    /// 灵动岛提示时间（秒）：瞬时 tip 与专注终局统一停留时长，到时自动收岛。
    @Published var tipDurationSeconds: Int {
        didSet {
            let clamped = IslandTipDuration.clamped(tipDurationSeconds)
            if clamped != tipDurationSeconds {
                tipDurationSeconds = clamped
                return
            }
            UserDefaults.standard.set(tipDurationSeconds, forKey: Key.tipDurationSeconds)
        }
    }

    /// 展示形态：刘海 / 菜单栏下方胶囊（历史字段；形态现由各屏是否有硬件刘海决定）。
    @Published var displayStyle: IslandDisplayStyle {
        didSet { UserDefaults.standard.set(displayStyle.rawValue, forKey: Key.displayStyle) }
    }

    /// 灵动岛出现在哪些显示器；默认全选在线物理屏。可多选，每块选中屏各挂一座。
    @Published var selectedDisplayIDs: [UInt32] {
        didSet {
            UserDefaults.standard.set(selectedDisplayIDs.map { Int($0) }, forKey: Key.selectedDisplayIDs)
        }
    }

    /// 兼容旧调用的弹簧 response；岛壳展开/形态请用 `IslandMotion`（按 animationSpeed 缩放）。
    var springDuration: Double {
        IslandMotion.expandResponseAt1x / max(animationSpeed, 0.25)
    }

    /// 兼容旧调用；岛壳以 `IslandMotion.expandDamping` 为准。
    var springDamping: Double { IslandMotion.expandDamping }

    func restoreDefaults() {
        animationSpeed = Defaults.animationSpeed
        hideInFullscreen = Defaults.hideInFullscreen
        hapticIntensity = Defaults.hapticIntensity
        bottomCornerRadius = Defaults.bottomCornerRadius
        expandedWidth = Defaults.expandedWidth
        theme = Defaults.theme
        tipDurationSeconds = Defaults.tipDurationSeconds
        displayStyle = Defaults.displayStyle
        selectedDisplayIDs = IslandDisplayPolicy.defaultSelectedDisplayIDs()
        AppLog.info("Settings", "已恢复默认设置", [
            "displayCount": selectedDisplayIDs.count
        ])
        // 恢复默认也要立刻按新勾选挂窗（不再依赖 Combine sink）。
        IslandController.shared?.applySelectedDisplays()
    }

    func toggleDisplaySelection(_ displayID: CGDirectDisplayID) {
        let connected = IslandDisplayPolicy.onlineDisplayIDs()
        let before = selectedDisplayIDs
        let next = IslandDisplayPolicy.selectionAfterToggle(
            displayID: displayID,
            current: before,
            connected: connected
        )
        guard next != before else {
            AppLog.warn("Settings", "岛显示器选择保持至少一块", [
                "id": Int(displayID),
                "count": before.count,
                "ids": before.map { Int($0) }
            ])
            return
        }
        selectedDisplayIDs = next
        AppLog.warn("Settings", "岛显示器选择已更新", [
            "count": next.count,
            "ids": next.map { Int($0) },
            "toggled": Int(displayID)
        ])
        // 同步挂窗：勾选开岛、取消关岛；禁止走 Combine 异步回调（会落后一拍乱套）。
        IslandController.shared?.applySelectedDisplays()
    }

    /// 拔插屏后：丢掉已断开；若勾选被清空则回退全选，避免岛消失。
    func reconcileSelectedDisplaysWithOnline() {
        let online = IslandDisplayPolicy.onlineDisplayIDs()
        switch IslandDisplayPolicy.reconcileSelection(current: selectedDisplayIDs, online: online) {
        case .unchanged:
            break
        case .fallbackAllOnline(let ids):
            selectedDisplayIDs = ids
            AppLog.warn("Settings", "显示器选择已回退为全选", [
                "count": ids.count,
                "ids": ids.map { Int($0) }
            ])
        case .replace(let ids):
            selectedDisplayIDs = ids
            AppLog.warn("Settings", "显示器选择已去掉断开屏", [
                "count": ids.count,
                "ids": ids.map { Int($0) }
            ])
        }
    }

    private init() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: Key.animationSpeed) == nil {
            defaults.set(Defaults.animationSpeed, forKey: Key.animationSpeed)
        }
        if defaults.object(forKey: Key.hideFullscreenDefaultOff) == nil {
            defaults.set(Defaults.hideInFullscreen, forKey: Key.hideInFullscreen)
            defaults.set(true, forKey: Key.hideFullscreenDefaultOff)
        }
        // 历史：曾短暂改为默认开。
        if defaults.object(forKey: Key.hideFullscreenDefaultOn) == nil {
            defaults.set(true, forKey: Key.hideFullscreenDefaultOn)
        }
        // 产品改回默认关：一次性写入 false（覆盖 v2 默认开；用户之后仍可手动开）。
        if defaults.object(forKey: Key.hideFullscreenDefaultOffAgain) == nil {
            defaults.set(false, forKey: Key.hideInFullscreen)
            defaults.set(true, forKey: Key.hideFullscreenDefaultOffAgain)
            AppLog.info("Settings", "全屏禁用已迁移为默认关")
        } else if defaults.object(forKey: Key.hideInFullscreen) == nil {
            defaults.set(Defaults.hideInFullscreen, forKey: Key.hideInFullscreen)
        }
        if defaults.object(forKey: Key.hapticIntensity) == nil {
            if defaults.object(forKey: Key.hapticFeedbackLegacy) != nil,
               defaults.bool(forKey: Key.hapticFeedbackLegacy) == false {
                defaults.set(IslandHapticIntensity.off.rawValue, forKey: Key.hapticIntensity)
            } else {
                defaults.set(Defaults.hapticIntensity.rawValue, forKey: Key.hapticIntensity)
            }
        }
        if defaults.object(forKey: Key.displayStyle) == nil {
            defaults.set(Defaults.displayStyle.rawValue, forKey: Key.displayStyle)
        }
        // 旧「外接胶囊」开关已废弃：无刘海屏一律胶囊。
        defaults.removeObject(forKey: "island.capsuleOnExternalDisplay")
        if defaults.object(forKey: Key.selectedDisplayIDs) == nil {
            let all = IslandDisplayPolicy.defaultSelectedDisplayIDs()
            defaults.set(all.map { Int($0) }, forKey: Key.selectedDisplayIDs)
        }
        // 旧版「截屏可见」开关已废弃：岛窗口固定可被截屏/录屏捕获。
        defaults.removeObject(forKey: "island.showInScreenRecordings")
        if defaults.object(forKey: Key.bottomCornerRadius) == nil {
            defaults.set(Defaults.bottomCornerRadius, forKey: Key.bottomCornerRadius)
        }
        if defaults.object(forKey: Key.expandedWidth) == nil {
            // 从旧倍率迁到绝对宽度：按约 200pt 刘海估算。
            if defaults.object(forKey: Key.expandedWidthScaleLegacy) != nil {
                let scale = defaults.double(forKey: Key.expandedWidthScaleLegacy)
                let migrated = (scale * 200).rounded()
                let clamped = min(
                    max(migrated, Self.expandedWidthRange.lowerBound),
                    Self.expandedWidthRange.upperBound
                )
                defaults.set(clamped, forKey: Key.expandedWidth)
                AppLog.info("Settings", "展开宽度已从倍率迁移为 pt", [
                    "scale": scale,
                    "width": clamped
                ])
            } else {
                defaults.set(Defaults.expandedWidth, forKey: Key.expandedWidth)
            }
        }
        if defaults.object(forKey: Key.theme) == nil {
            defaults.set(Defaults.theme.rawValue, forKey: Key.theme)
        }
        if defaults.object(forKey: Key.tipDurationSeconds) == nil {
            defaults.set(Defaults.tipDurationSeconds, forKey: Key.tipDurationSeconds)
        }

        var loadedSpeed = defaults.double(forKey: Key.animationSpeed)
        // 仍停在旧默认 1.0× 的用户一次提到 1.5×；已手动调过的保留。
        var migratedSpeed = false
        if defaults.object(forKey: Key.snappierMotionDefault) == nil {
            if abs(loadedSpeed - 1.0) < 0.05 {
                loadedSpeed = Defaults.animationSpeed
                migratedSpeed = true
            }
            defaults.set(true, forKey: Key.snappierMotionDefault)
            defaults.set(loadedSpeed, forKey: Key.animationSpeed)
        }
        // 旧 UI：干脆=0.6（实际更慢）、标准=1.0、顺滑=1.6（实际更快）。按档位语义映射。
        if defaults.object(forKey: Key.snappierMotionPresets) == nil {
            let previous = loadedSpeed
            if abs(loadedSpeed - 0.6) < 0.05 {
                loadedSpeed = IslandAnimationSpeedPreset.snap.rawValue
                migratedSpeed = true
            } else if abs(loadedSpeed - 1.0) < 0.05 {
                loadedSpeed = Defaults.animationSpeed
                migratedSpeed = true
            } else if abs(loadedSpeed - 1.6) < 0.05 {
                loadedSpeed = IslandAnimationSpeedPreset.smooth.rawValue
                migratedSpeed = true
            }
            defaults.set(true, forKey: Key.snappierMotionPresets)
            defaults.set(loadedSpeed, forKey: Key.animationSpeed)
            if abs(previous - loadedSpeed) > 0.01 {
                AppLog.info("Settings", "动画速度已按旧预设档位重映射", [
                    "from": previous,
                    "to": loadedSpeed
                ])
            }
        }
        // 产品默认改为「标准」：一次性写入（覆盖曾停在疾速等非标准档；之后仍可手动改）。
        if defaults.object(forKey: Key.standardMotionDefault) == nil {
            let previous = loadedSpeed
            loadedSpeed = Defaults.animationSpeed
            defaults.set(loadedSpeed, forKey: Key.animationSpeed)
            defaults.set(true, forKey: Key.standardMotionDefault)
            migratedSpeed = true
            AppLog.info("Settings", "展开速度已迁移为默认标准", [
                "from": previous,
                "to": loadedSpeed
            ])
        }
        animationSpeed = min(max(loadedSpeed, 0.5), 2.0)
        hideInFullscreen = defaults.bool(forKey: Key.hideInFullscreen)
        let hapticRaw = defaults.integer(forKey: Key.hapticIntensity)
        hapticIntensity = IslandHapticIntensity(rawValue: hapticRaw) ?? Defaults.hapticIntensity
        bottomCornerRadius = defaults.double(forKey: Key.bottomCornerRadius)
        let loadedWidth = defaults.double(forKey: Key.expandedWidth)
        expandedWidth = min(
            max(loadedWidth, Self.expandedWidthRange.lowerBound),
            Self.expandedWidthRange.upperBound
        )
        let themeRaw = defaults.string(forKey: Key.theme) ?? Defaults.theme.rawValue
        theme = IslandTheme(rawValue: themeRaw) ?? Defaults.theme
        let styleRaw = defaults.string(forKey: Key.displayStyle) ?? Defaults.displayStyle.rawValue
        displayStyle = IslandDisplayStyle(rawValue: styleRaw) ?? Defaults.displayStyle
        tipDurationSeconds = IslandTipDuration.clamped(
            defaults.object(forKey: Key.tipDurationSeconds) as? Int ?? Defaults.tipDurationSeconds
        )
        if let rawIDs = defaults.array(forKey: Key.selectedDisplayIDs) as? [Int] {
            selectedDisplayIDs = rawIDs.map { UInt32(truncatingIfNeeded: $0) }
        } else if let rawIDs = defaults.array(forKey: Key.selectedDisplayIDs) as? [UInt32] {
            selectedDisplayIDs = rawIDs
        } else {
            selectedDisplayIDs = IslandDisplayPolicy.defaultSelectedDisplayIDs()
        }
        // 旧空选 =「自动」：一次性改为全选在线屏。
        if defaults.object(forKey: Key.displaySelectionAllDefault) == nil {
            if selectedDisplayIDs.isEmpty {
                selectedDisplayIDs = IslandDisplayPolicy.defaultSelectedDisplayIDs()
                AppLog.info("Settings", "显示器选择已从自动迁移为全选", [
                    "count": selectedDisplayIDs.count
                ])
            }
            defaults.set(true, forKey: Key.displaySelectionAllDefault)
        }
        reconcileSelectedDisplaysWithOnline()

        if migratedSpeed {
            AppLog.info("Settings", "动画速度已迁移为更干脆的默认", [
                "speed": animationSpeed
            ])
        }
        AppLog.info("Settings", "已加载岛设置", [
            "speed": animationSpeed,
            "hideFullscreen": hideInFullscreen,
            "haptic": hapticIntensity.rawValue,
            "bottomRadius": bottomCornerRadius,
            "expandedWidth": expandedWidth,
            "theme": theme.rawValue,
            "tipSeconds": tipDurationSeconds,
            "heightScale": Self.fixedExpandedHeightScale,
            "style": displayStyle.rawValue,
            "displayCount": selectedDisplayIDs.count
        ])
    }
}
