import CoreGraphics

/// 媒体展开面板易漂令牌。胶囊顶栏（封面/字号）与两侧底栏角钮、运输键共用；有刘海顶行仍用贴刘海尺寸。
/// 改长相须同步 `test_uiStyleLock_mediaExpandedPanel`。
enum MediaExpandedMetrics {
    static let artworkSide: CGFloat = 56
    static let artworkCornerRatio: CGFloat = 0.22
    static let titleFontSize: CGFloat = 15
    static let artistFontSize: CGFloat = 12
    static let metaSpacing: CGFloat = 10
    static let stackSpacing: CGFloat = 10
    static let progressTrackHeight: CGFloat = 4
    static let progressThumb: CGFloat = 10
    /// 中间播放/暂停外框（明显大于切歌/角钮，图标跟 canvas 画）。
    static let transportDiameter: CGFloat = 58
    /// 切歌钮外框。
    static let skipDiameter: CGFloat = 42
    /// 左列表 / 右路由角钮外框。
    static let cornerControlDiameter: CGFloat = 42
    static let cornerControlCornerRadius: CGFloat = 12
    /// 中间播放钮 pointSize 令牌（自绘 play/pause 主要跟 diameter）。
    static let transportIconPointSize: CGFloat = 28
    static let skipIconPointSize: CGFloat = 17
    static let cornerIconPointSize: CGFloat = 17
    /// 切歌 / 列表 / 路由图标灰阶。
    static let secondaryControlAlpha: CGFloat = 0.55
    /// 切歌与中间播放钮间距（收紧，避免中间放大后显得空）。
    static let transportClusterSpacing: CGFloat = 8
    /// 设备/列表同时可见行数上限；超出无滚动条滚动。
    static let sheetMaxVisibleRows: Int = 3
    static let sheetRowHeight: CGFloat = 36
    static let sheetRowSpacing: CGFloat = 8
    static let sheetRowCornerRadius: CGFloat = 12
    /// 空态文案区高度（无设备时）。
    static let sheetEmptyContentHeight: CGFloat = 28
    /// 列表内容区底垫（贴齐行，勿再加厚空白）。
    static let sheetListBottomPadding: CGFloat = 2
    /// 底栏下分隔细线：矮、窄、淡；禁止再铺灰底。
    static let sheetHairlineHeight: CGFloat = 0.5
    static let sheetHairlineOpacity: CGFloat = 0.16
    /// 左右内缩加大 → 线长约为内容宽一半（相对旧 inset 48 再收一半）。
    static let sheetHairlineHorizontalInset: CGFloat = 104
    static let sheetHairlineBottomPadding: CGFloat = 8

    /// 可见行数对应的列表区高度（不含 hairline）。
    static func sheetListHeight(visibleRows: Int) -> CGFloat {
        let rows = max(0, min(visibleRows, sheetMaxVisibleRows))
        guard rows > 0 else { return sheetEmptyContentHeight }
        return CGFloat(rows) * sheetRowHeight
            + CGFloat(rows - 1) * sheetRowSpacing
    }

    /// 内嵌 sheet 总高：hairline + 列表（或空态）+ 底垫。
    static func sheetContentHeight(visibleRows: Int) -> CGFloat {
        let hairline = sheetHairlineHeight + sheetHairlineBottomPadding
        let body: CGFloat
        if visibleRows <= 0 {
            body = sheetEmptyContentHeight
        } else {
            body = sheetListHeight(visibleRows: visibleRows) + sheetListBottomPadding
        }
        return hairline + body
    }

    /// 三行上限时的 sheet 高（队列等仍可按上限预抬）。
    static var sheetMaxHeight: CGFloat {
        sheetContentHeight(visibleRows: sheetMaxVisibleRows)
    }
    /// 内嵌区不再铺 chrome 灰底（历史误用会显成白线下灰带）。
    static let sheetChromeOpacity: CGFloat = 0
    /// 列表行在整岛 Liquid Glass 上的半透底（勿再铺实心灰底）。
    static let sheetRowFillOpacity: CGFloat = 0.08
    static let routeButtonFillOpacity: CGFloat = 0.18
    /// 下半用 regular 玻璃（比 clear 少透一点，仍有玻璃感）。
    static let expandedGlassUsesClearVariant: Bool = false
    /// 顶段刘海级实心黑（相对面板高）；透明区不要太大。
    static let expandedGlassTopSolidRatio: CGFloat = 0.28
    /// 实心黑下方长羽化：占大半高度，过渡更平、纯玻璃区更小。
    static let expandedGlassTopFeatherRatio: CGFloat = 0.50
    /// 羽化带内均匀缓出（步进小，避免中间断层或陡降）。
    static let expandedGlassTopFeatherStopOpacities: [CGFloat] = [
        1.0, 0.96, 0.90, 0.82, 0.72, 0.60, 0.46, 0.32, 0.20, 0.10, 0.04, 0
    ]
    static let expandedGlassTopFeatherStopLocations: [CGFloat] = [
        0, 0.08, 0.16, 0.24, 0.33, 0.42, 0.52, 0.62, 0.72, 0.82, 0.91, 1.0
    ]
}
