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

    /// 绿钮原生全屏：窗几乎贴齐 `CGDisplayBounds`（`sizeSlop`）。
    static let nativeCoverSizeSlop: CGFloat = 4
    /// 影视 / 沉浸全屏常留菜单栏带（实测约 28–37pt；再加余量）。
    /// 过小会漏判（如 1470×923 对 1470×956）；过大易把普通最大化窗当成全屏。
    static let menuBarCoverAllowance: CGFloat = 48

    /// 窗矩形（Quartz）是否铺满该显示屏的 `CGDisplayBounds`。
    /// 含：① 原生全屏贴齐整屏；② 贴顶并盖住「整屏减菜单栏」的沉浸/影视全屏。
    /// 仍须与该屏 bounds **相交盖满**，禁止只比宽高误伤外接屏。
    static func windowCoversDisplay(
        windowBounds: CGRect,
        displayBounds: CGRect,
        sizeSlop: CGFloat = nativeCoverSizeSlop,
        menuBarAllowance: CGFloat = menuBarCoverAllowance
    ) -> Bool {
        guard displayBounds.width > 0, displayBounds.height > 0 else { return false }
        let overlap = windowBounds.intersection(displayBounds)
        guard !overlap.isNull, !overlap.isEmpty else { return false }
        let wideEnough = overlap.width >= displayBounds.width - sizeSlop
        guard wideEnough else { return false }
        // 原生：几乎整屏高。
        if overlap.height >= displayBounds.height - sizeSlop {
            return true
        }
        // 沉浸：贴显示屏顶缘（Quartz Y 向下），高度盖住菜单栏以下区域。
        let nearTop = windowBounds.minY <= menuBarAllowance + sizeSlop
        let tallPastMenuBar = overlap.height >= displayBounds.height - menuBarAllowance
        return nearTop && tallPastMenuBar
    }
}
