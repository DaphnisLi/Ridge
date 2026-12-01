import CoreGraphics
import Foundation

/// 全屏 / 系统启动台遮罩时是否隐藏岛。
///
/// Dock「App」（`Apps.app` / 旧 Launchpad）与 Siri 启动台层级低于 Ridge 岛窗；
/// 若不让路，用户会感觉点 Dock「App」没反应。此路径**不受**「全屏时禁用灵动岛」开关影响。
///
/// 多屏：绿钮 / 铺满全屏只藏**被盖住的那几块屏**的岛，其它勾选屏照常（外接镜像 / 媒体待命）。
enum IslandFullscreenHidePolicy {
    /// 全局（旧接口）：任一块屏被前台铺满且开关开 → 视为应藏（单测 / 无屏列表时）。
    /// 多屏运行时请用 `shouldHideOverlay`。
    static func shouldHideIsland(
        appFullscreen: Bool,
        systemOverlay: Bool,
        hideInFullscreenSetting: Bool
    ) -> Bool {
        if systemOverlay { return true }
        return appFullscreen && hideInFullscreenSetting
    }

    /// 单块浮层：系统遮罩仍全局藏；普通铺满只藏本屏。
    static func shouldHideOverlay(
        displayIsFullscreenCovered: Bool,
        systemOverlay: Bool,
        hideInFullscreenSetting: Bool
    ) -> Bool {
        if systemOverlay { return true }
        return displayIsFullscreenCovered && hideInFullscreenSetting
    }

    /// 窗矩形（Quartz）是否铺满该显示屏的 `CGDisplayBounds`。
    static func windowCoversDisplay(
        windowBounds: CGRect,
        displayBounds: CGRect,
        sizeSlop: CGFloat = 4
    ) -> Bool {
        guard displayBounds.width > 0, displayBounds.height > 0 else { return false }
        let overlap = windowBounds.intersection(displayBounds)
        guard !overlap.isNull, !overlap.isEmpty else { return false }
        return overlap.width >= displayBounds.width - sizeSlop
            && overlap.height >= displayBounds.height - sizeSlop
    }
}
