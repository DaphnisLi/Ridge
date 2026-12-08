import AppKit
import CoreGraphics

/// 媒体展开面板易漂令牌。刘海：封面/律动分列刘海左右；胶囊：同行左封面右文案。
/// 改长相须同步 `test_uiStyleLock_mediaExpandedPanel`。
enum MediaExpandedMetrics {
    /// 展开封面边长（禁为「齐底」擅自缩小）。
    static let artworkSide: CGFloat = 52
    static let artworkCornerRatio: CGFloat = 0.22
    static let titleFontSize: CGFloat = 13
    static let artistFontSize: CGFloat = 11
    /// 歌名与歌手间距：必须为 0，禁止 Spacer 拉开。
    static let titleArtistSpacing: CGFloat = 0
    /// 紧贴歌名+歌手块的约高（用于底对齐后把封面高出的部分上探，歌名仍靠近刘海）。
    static let titleArtistBlockHeight: CGFloat = 30
    static let metaSpacing: CGFloat = 10
    /// 封面与刘海占位之间的空隙（贴刘海，勿再往中心挤进刘海）。
    static let notchSideGap: CGFloat = 8
    /// 歌名顶相对刘海下沿的小缝（略大于 0；禁贴死、也禁大块空）。
    static let notchTitleTopGap: CGFloat = 3
    /// 顶栏与进度行间距（收紧，禁叠外圈 padding 冒充底距）。
    static let stackSpacing: CGFloat = 6
    /// 进度行与运输键间距（PRODUCT §5.2.1：收紧为 0）。
    static let progressToTransportSpacing: CGFloat = 0
    /// 进度条轨高。
    static let progressTrackHeight: CGFloat = 10
    /// 进度条命中高度（须 ≥ track）。
    static let progressHitHeight: CGFloat = 14
    /// 进度轨底（无彩色）。
    static let progressTrackFillOpacity: CGFloat = 0.18
    /// 进度已走段（无彩色，灰白）。
    static let progressValueFillOpacity: CGFloat = 0.55
    /// 时间与进度条间距。
    static let progressTimeSpacing: CGFloat = 8
    /// 中间播放/暂停外框（明显大于切歌/角钮，图标跟 canvas 画）。
    static let transportDiameter: CGFloat = 64
    /// 切歌钮外框。
    static let skipDiameter: CGFloat = 50
    /// 左列表 / 右路由角钮外框（路由图标尺寸不动）。
    static let cornerControlDiameter: CGFloat = 42
    static let cornerControlCornerRadius: CGFloat = 12
    /// 中间播放钮 SF Symbol 备用令牌（自绘 play/pause 跟下方 ratio）。
    static let transportIconPointSize: CGFloat = 32
    /// 暂停双杠 / 播放三角相对 `transportDiameter` 的比例（外框不变，只放大图标）。
    static let transportPauseBarWidthRatio: CGFloat = 0.135
    static let transportPauseBarHeightRatio: CGFloat = 0.44
    static let transportPauseGapRatio: CGFloat = 0.08
    static let transportPlayWidthRatio: CGFloat = 0.37
    static let transportPlayHeightRatio: CGFloat = 0.44
    static let transportPlayOpticalOffsetRatio: CGFloat = 0.03
    /// 切歌图标略小于播放；外框仍用 `skipDiameter`。
    static let skipIconPointSize: CGFloat = 14
    static let cornerIconPointSize: CGFloat = 17
    /// 切歌 / 列表 / 路由图标灰阶。
    /// 切歌 / 角钮图标 alpha：与播放·暂停同款不透明白（PRODUCT：统一以暂停色为准）。
    static let secondaryControlAlpha: CGFloat = 1.0
    /// 切歌与中间播放钮间距（收紧，避免中间放大后显得空）。
    static let transportClusterSpacing: CGFloat = 8
    /// 运输键按下缩放（正方形 canvas，可安全 scale）。
    static let transportPressScale: CGFloat = 0.84
    static let transportPressAlpha: CGFloat = 0.72
    /// 按下缩进 / 抬起回弹时长。
    static let transportPressInDuration: TimeInterval = 0.06
    static let transportPressOutDuration: TimeInterval = 0.26
    /// 抬起时短暂过冲（再回 1.0）。
    static let transportPressOvershootScale: CGFloat = 1.08
    static let transportPressOvershootDuration: TimeInterval = 0.14
    /// 播放 ↔ 暂停图标交叉淡入时长。
    static let transportIconMorphDuration: TimeInterval = 0.30
    /// 切换图标时轻微缩放到此再弹回。
    static let transportIconMorphScale: CGFloat = 0.86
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
    /// 列表行在整岛黑磨砂上的半透底（勿再铺实心灰底）；液态玻璃行改用 tint，本值作回退/对照。
    static let sheetRowFillOpacity: CGFloat = 0.08
    static let routeButtonFillOpacity: CGFloat = 0.18

    // MARK: - 展开岛底（仅音乐；26+ smoked clear glass / 15.2 实心黑）

    /// 产品开关：希望音乐展开走 clear 玻璃 + 正片叠底熏黑（仍受系统版本门闩）。
    static let prefersExpandedSmokedGlassEffect: Bool = true
    /// 运行时是否启用 SwiftUI `.glassEffect`（需 macOS 26+ 且 `prefersExpandedSmokedGlassEffect`）。
    static var expandedFrostedUsesSwiftUIGlassEffect: Bool {
        guard prefersExpandedSmokedGlassEffect else { return false }
        if #available(macOS 26.0, *) { return true }
        return false
    }
    /// 玻璃不交互（点按仍走上层控件）；禁止 interactive glass 抢击。
    static let expandedFrostedGlassInteractive: Bool = false
    /// 禁止 `.tint(.black.opacity)`——熏黑只走下层纯色 + multiply。
    static let expandedFrostedTintAlpha: CGFloat = 0
    /// 上段纯黑高度占比（自上而下）；其下开始过渡到底缘 amount。
    static let smokedGlassSolidHeightFraction: CGFloat = 1.0 / 3.0
    /// 底缘熏黑 amount（滑条语义；须保持 0.8，禁止为「更透」改淡）。
    static let smokedGlassBottomAmount: Double = 0.80
    /// 遮罩曲线：`pow(amount, smokedGlassVeilPower)`，与 demo 一致。
    static let smokedGlassVeilPower: Double = 2.4
    /// amount ≥ 此值时用 `.normal`（全黑不透）；否则 `.multiply`。
    static let smokedGlassNormalBlendAmountFloor: Double = 0.995

    static func smokedGlassVeilOpacity(from amount: Double) -> Double {
        let a = min(1, max(0, amount))
        return pow(a, smokedGlassVeilPower)
    }

    /// 展开态底缘：透明无色（禁白色/有色描边；PRODUCT §5.2.1）。
    static let expandedBottomHairlineColorless = true
    /// 有色描边已关闭；钉 0 防回退成白线。
    static let expandedBottomHairlineOpacity: CGFloat = 0
    static let expandedBottomHairlineWidth: CGFloat = 0.75
    static let expandedBottomHairlineCornerCoverage: CGFloat = 1.0
    static let expandedBottomHairlineTapersOnlyOnArc = true

    /// 遗留令牌（已不用渐变 tint / idle 纱；钉 0 防回退洗灰）。
    static let expandedFrostedGradientTopAlpha: CGFloat = 0
    static let expandedFrostedGradientBottomAlpha: CGFloat = 0
    static let expandedFrostedIdleVeilAlpha: CGFloat = 0
}
