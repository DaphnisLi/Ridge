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
    /// 底栏控件统一外框（播放 / 切歌 / 列表 / 路由同径）。
    static let transportDiameter: CGFloat = 36
    /// 与 `transportDiameter` 对齐，禁止再缩切歌钮。
    static let skipDiameter: CGFloat = 36
    /// 左列表 / 右路由角钮外框，与运输键同径。
    static let cornerControlDiameter: CGFloat = 36
    static let cornerControlCornerRadius: CGFloat = 10
    static let transportIconPointSize: CGFloat = 16
    static let skipIconPointSize: CGFloat = 15
    static let cornerIconPointSize: CGFloat = 15
    /// 切歌 / 列表 / 路由图标灰阶。
    static let secondaryControlAlpha: CGFloat = 0.55
    static let transportClusterSpacing: CGFloat = 26
    /// 点开列表/设备后的内嵌面板高度（固定预留，防二次撑高跳动）。
    static let sheetMaxHeight: CGFloat = 120
    static let sheetRowHeight: CGFloat = 36
    static let sheetRowSpacing: CGFloat = 8
    static let sheetRowCornerRadius: CGFloat = 12
    static let sheetHairlineOpacity: CGFloat = 0.14
    static let sheetChromeOpacity: CGFloat = 0.10
    static let sheetRowFillOpacity: CGFloat = 0.14
    static let routeButtonFillOpacity: CGFloat = 0.18
}
