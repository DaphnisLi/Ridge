import AppKit
import CoreGraphics
import Foundation

/// 某块屏幕上的刘海 / 胶囊几何（AppKit 屏幕坐标，原点在左下）。
struct NotchGeometry: Equatable {
    let screenID: CGDirectDisplayID
    let screenFrame: CGRect
    /// 刘海（或胶囊收起热区）在屏幕坐标系中的矩形；胶囊态已含顶留白下移。
    let notchFrame: CGRect
    let hasNotch: Bool
    /// 胶囊态与屏幕顶边的空隙；刘海态为 0。
    let topGap: CGFloat

    var notchWidth: CGFloat { notchFrame.width }
    var notchHeight: CGFloat { notchFrame.height }
    var notchCenterX: CGFloat { notchFrame.midX }
    /// 外接无刘海且走胶囊展示（顶留白 + 四角圆）。
    /// 有硬件刘海 → 非胶囊（贴刘海）；无刘海 / 顶无遮挡 → 胶囊。与 `hasNotch` 互斥，勿再靠 topGap 猜。
    var isCapsulePresentation: Bool { !hasNotch }

    /// 常驻态宽度相对刘海略缩，避免溢出菜单栏左右；高度不用此倍率。
    static let compactScale: CGFloat = 0.96
    /// 无真刘海时的预览 / 测试参考高（≈典型 `safeAreaInsets.top`，不含收起加高）。
    /// 全岛收起用 `compactPanelHeight`；半岛双翼用 `compactPeninsulaPanelHeight`。
    static let compactIslandHeight: CGFloat = 32
    /// 全岛收起相对刘海再加高（PRODUCT：0 = 与刘海齐平；禁再 −1 / +1）。
    static let compactHeightExtra: CGFloat = 0
    /// 半岛收起相对刘海再加高（0 = 齐平；PRODUCT）。
    static let compactPeninsulaHeightExtra: CGFloat = 0
    /// 番茄倒计时收起待命（+5m 档）最小宽度（含左右内边距、进度环、暂停/结束，躲开下圆角裁切）。
    static let focusTimerCompactWidth: CGFloat = 360
    static var focusTimerCompactHeight: CGFloat { compactIslandHeight }
    /// 待命左内边距：与媒体收起 `padding(.horizontal, 10)` 对齐，避免左环离边过远。
    static let focusTimerStandbyLeadingPadding: CGFloat = 10
    /// 待命右内边距：略大于左，躲开下圆角弦 + 结束圆钮实心外缘（曾对称 14 仍显右贴边）。
    static let focusTimerStandbyTrailingPadding: CGFloat = 16
    /// 兼容旧名：取左右较大值，避免其它调用方低估右缘余量。
    static var focusTimerStandbyHorizontalPadding: CGFloat { focusTimerStandbyTrailingPadding }
    /// 正计时待命基准宽：不再复用倒计时待命宽（360）。
    /// 正计时只有「左环 / 右时长」，悬停才把时长换成暂停 + 结束；
    /// 宽度 = 刘海 + 两翼各自所需，避免刘海两侧留大片黑边。
    static func focusTimerCountUpStandbyWidth(
        elapsedSeconds: Int,
        notchWidth: CGFloat
    ) -> CGFloat {
        let clock = focusTimerCountUpClockMinWidth(elapsedSeconds: elapsedSeconds)
        let sideNeed = max(
            // 左翼：留白 + 进度环 + 间距 + 悬停暂停钮
            focusTimerStandbyLeadingPadding
                + FocusTimerCompactMetrics.progressRingDiameter
                + 10
                + IslandStandbyControlChrome.visualDiameter,
            // 右翼：时长列 + 右留白（悬停换成结束钮更窄，不另算）
            focusTimerStandbyTrailingPadding + clock
        )
        return notchWidth + sideNeed * 2
    }
    /// 正计时分秒文案最小占位（15pt mono `00:00`）。
    static let focusTimerCountUpClockMinWidthMMSS: CGFloat = 52
    /// 正计时时分秒文案最小占位（`00:00:00`）。
    static let focusTimerCountUpClockMinWidthHHMMSS: CGFloat = 88

    /// 待命岛宽随顺延芯片变：`+10m` / `+15m` 比 `+5m` 多一位数字，加宽避免右簇被裁。
    static func focusTimerStandbyWidth(extendStepMinutes: Int) -> CGFloat {
        let extraDigits = max(0, String(max(extendStepMinutes, 0)).count - 1)
        return focusTimerCompactWidth + CGFloat(extraDigits) * 24
    }

    /// 正计时左侧时钟列最小宽：分秒档 / 时分秒档。
    static func focusTimerCountUpClockMinWidth(elapsedSeconds: Int) -> CGFloat {
        FocusTimerFormatting.countUpShowsHours(elapsedSeconds)
            ? focusTimerCountUpClockMinWidthHHMMSS
            : focusTimerCountUpClockMinWidthMMSS
    }
    /// 正在播放收起地板宽（仅封面+律动；胶囊态直接用此宽）。
    static let mediaCompactWidth: CGFloat = 88
    /// 刘海屏左右各留一翼放下封面 / 律动（总宽 = 刘海 + 2×本值）。
    static let mediaCompactSideExtra: CGFloat = 34
    static var mediaCompactHeight: CGFloat { compactIslandHeight }
    /// 下载收起待命宽（文件名+进度，仍用旧档，勿与音乐窄岛混用）。
    static let downloadCompactWidth: CGFloat = 380

    /// 播放收起面板宽：胶囊用地板；刘海屏 = 硬件宽 + 两侧翼。
    static func mediaCompactPanelWidth(notchWidth: CGFloat) -> CGFloat {
        max(mediaCompactWidth, notchWidth + mediaCompactSideExtra * 2)
    }

    /// 全岛收起面板高：刘海高 + `compactHeightExtra`。
    static func compactPanelHeight(notchHeight: CGFloat) -> CGFloat {
        pixelAlign(max(notchHeight, 1) + compactHeightExtra)
    }

    /// 半岛（左右双翼）收起面板高：刘海 + `compactPeninsulaHeightExtra`（不加全岛 +1）。
    static func compactPeninsulaPanelHeight(notchHeight: CGFloat) -> CGFloat {
        pixelAlign(max(notchHeight, 1) + compactPeninsulaHeightExtra)
    }
    /// 以下常量为各内容模块的**画布参考**（控制台等 GeometryReader 页自报尺寸用），
    /// 不再由壳层按 ExpandedLayout 写死可见面板宽高；展开面板由内容测量 + IslandChrome 撑开。
    static let fixedExpandedHeightMultiplier: CGFloat = 6
    static let noticeHeightMultiplier: CGFloat = 2.65
    /// 控制台混音台：内容模块参考面板约 660×300（含壳层 chrome 时）。
    static let controlDeckPreferredWidth: CGFloat = 660
    static let controlDeckHeightMultiplier: CGFloat = 8.5
    static let controlDeckMinHeight: CGFloat = 300
    /// 电量页：每行最多 3 台，最多 2 行；一行时岛高只撑一行，避免空出第二行。
    static let batteryDeckColumns: Int = 3
    static let batteryDeckMaxRows: Int = 2
    /// 电量一行 / 两行面板参考高（约等于内容贴合 + 典型刘海 chrome）；真高由 `ControlDeckContentSize.batteryPanelHeight` 算。
    static let controlDeckBatterySingleRowMinHeight: CGFloat = 168
    static let controlDeckBatteryDualRowMinHeight: CGFloat = 292

    var compactSize: CGSize {
        CGSize(
            width: notchWidth * Self.compactScale,
            height: Self.compactPanelHeight(notchHeight: notchHeight)
        )
    }

    /// 展开宽度上限：不可超出屏幕，否则左右被裁切。
    var maxExpandedWidth: CGFloat {
        max(notchWidth, screenFrame.width - Self.expandedHorizontalInset * 2)
    }

    static let expandedHorizontalInset: CGFloat = 16

    /// 普通页展开高度。
    var standardExpandedHeight: CGFloat {
        notchHeight * Self.fixedExpandedHeightMultiplier
    }

    /// 组合页展开高度（普通页的两倍）。
    var comboExpandedHeight: CGFloat {
        standardExpandedHeight * 2
    }

    /// 控制台混音台高度。
    var controlDeckExpandedHeight: CGFloat {
        max(notchHeight * Self.controlDeckHeightMultiplier, Self.controlDeckMinHeight)
    }

    /// 电量页一行（≤3 台）高度。
    var controlDeckBatterySingleRowHeight: CGFloat {
        max(notchHeight * 5.0, Self.controlDeckBatterySingleRowMinHeight)
    }

    /// 电量页两行（>3 台）高度。
    var controlDeckBatteryDualRowHeight: CGFloat {
        max(
            notchHeight * Self.controlDeckHeightMultiplier,
            Self.controlDeckBatteryDualRowMinHeight
        )
    }

    /// 进程结束等瞬时通知高度（贴刘海）。
    var noticeExpandedHeight: CGFloat {
        max(notchHeight * Self.noticeHeightMultiplier, notchHeight + 34)
    }

    /// 窗口占位与旧调用方仍可能用到的布局枚举；可见面板以内容测量为准。
    enum ExpandedLayout {
        case standard
        case combo
        case controlDeck
        /// 电量外设：仅一行卡片。
        case controlDeckBatterySingle
        /// 电量外设：两行卡片。
        case controlDeckBatteryDual
        case notice
        /// 番茄倒计时内容页。
        case focusTimer
    }

    /// 按已连接外设台数选择电量页岛高（每行 3 台，最多两行）。
    static func controlDeckBatteryLayout(deviceCount: Int) -> ExpandedLayout {
        deviceCount > batteryDeckColumns
            ? .controlDeckBatteryDual
            : .controlDeckBatterySingle
    }

    /// 可见岛面板尺寸。
    func expandedSize(width: CGFloat, combo: Bool = false) -> CGSize {
        expandedSize(width: width, layout: combo ? .combo : .standard)
    }

    func expandedSize(width: CGFloat, layout: ExpandedLayout) -> CGSize {
        let preferredWidth: CGFloat = {
            switch layout {
            case .controlDeck:
                return max(width, Self.controlDeckPreferredWidth)
            case .controlDeckBatterySingle, .controlDeckBatteryDual:
                // 电量页宽随台数收缩，勿强行满宽 660 留下右侧黑空。
                return width
            case .standard, .combo, .notice, .focusTimer:
                return width
            }
        }()
        let clamped = min(preferredWidth, maxExpandedWidth)
        // 仅作窗口占位 / 兜底；真面板尺寸由 IslandContentView 测量。
        let height: CGFloat = {
            switch layout {
            case .standard: return standardExpandedHeight
            case .combo: return comboExpandedHeight
            case .controlDeck: return controlDeckExpandedHeight
            case .controlDeckBatterySingle: return controlDeckBatterySingleRowHeight
            case .controlDeckBatteryDual: return controlDeckBatteryDualRowHeight
            case .notice: return noticeExpandedHeight
            case .focusTimer: return noticeExpandedHeight
            }
        }()
        return CGSize(
            width: Self.pixelAlign(clamped),
            height: Self.pixelAlign(height)
        )
    }

    /// 浮层窗口占位：按控制台最大高度，避免翻页裁切。
    var windowSize: CGSize {
        let deck = expandedSize(width: maxExpandedWidth, layout: .controlDeck)
        let batteryTall = expandedSize(width: maxExpandedWidth, layout: .controlDeckBatteryDual)
        let combo = expandedSize(width: maxExpandedWidth, layout: .combo)
        return CGSize(
            width: max(deck.width, batteryTall.width, combo.width),
            height: max(deck.height, batteryTall.height, combo.height)
        )
    }

    /// 展开态面板在屏幕坐标中的矩形（顶边对齐屏幕顶，水平以刘海居中）。
    func expandedFrameOnScreen(width: CGFloat, layout: ExpandedLayout = .standard) -> CGRect {
        centeredTopFrame(size: expandedSize(width: width, layout: layout))
    }

    /// 按实测面板尺寸贴顶居中（悬停热区 / 可点区与内容撑开一致）。
    /// - Parameter horizontalOffset: 相对刘海中心的水平偏移（「已复制」圆岛贴右用正值）。
    func panelFrameOnScreen(size: CGSize, horizontalOffset: CGFloat = 0) -> CGRect {
        var frame = centeredTopFrame(size: size)
        if abs(horizontalOffset) > 0.5 {
            frame.origin.x += horizontalOffset
        }
        return frame
    }

    /// 窗口在屏幕上的矩形（最大宽度占位）。
    func windowFrameOnScreen() -> CGRect {
        centeredTopFrame(size: windowSize)
    }

    private func centeredTopFrame(size: CGSize) -> CGRect {
        // 刘海：贴屏顶；胶囊：整体下移 topGap，水平仍以热区中心扩散。
        var frame = CGRect(
            x: notchCenterX - size.width / 2,
            y: screenFrame.maxY - topGap - size.height,
            width: size.width,
            height: size.height
        )
        if frame.minX < screenFrame.minX + Self.expandedHorizontalInset {
            frame.origin.x = screenFrame.minX + Self.expandedHorizontalInset
        }
        if frame.maxX > screenFrame.maxX - Self.expandedHorizontalInset {
            frame.origin.x = screenFrame.maxX - Self.expandedHorizontalInset - frame.width
        }
        return frame
    }

    static func pixelAlign(_ value: CGFloat) -> CGFloat {
        (value * 2).rounded() / 2
    }
}

enum NotchGeometryResolver {
    /// 从 `auxiliaryTopLeft/RightArea` 推算真实刘海宽度；无刘海则返回 nil。
    static func resolve(screen: NSScreen) -> NotchGeometry? {
        let displayID = screen.displayID
        let frame = screen.frame
        let topInset = screen.safeAreaInsets.top

        guard topInset > 0,
              let left = screen.auxiliaryTopLeftArea,
              let right = screen.auxiliaryTopRightArea
        else {
            return nil
        }

        let notchWidth = right.minX - left.maxX
        guard notchWidth > 40, notchWidth < 400 else {
            AppLog.warn("Notch", "刘海宽度异常，跳过该屏", [
                "display": Int(displayID),
                "width": notchWidth
            ])
            return nil
        }

        let notchHeight = max(topInset, 32)
        let notchFrame = CGRect(
            x: left.maxX,
            y: frame.maxY - notchHeight,
            width: notchWidth,
            height: notchHeight
        )

        return NotchGeometry(
            screenID: displayID,
            screenFrame: frame,
            notchFrame: notchFrame,
            hasNotch: true,
            topGap: 0
        )
    }

    static func notchScreens() -> [(NSScreen, NotchGeometry)] {
        NSScreen.screens.compactMap { screen in
            guard let geometry = resolve(screen: screen) else { return nil }
            return (screen, geometry)
        }
    }

    /// 优先真刘海；否则用无刘海屏合成胶囊几何。
    static func preferred() -> (NSScreen, NotchGeometry)? {
        if let main = NSScreen.main, let geometry = resolve(screen: main) {
            return (main, geometry)
        }
        if let notched = notchScreens().first {
            return notched
        }
        if let main = NSScreen.main {
            let geometry = IslandCapsulePresentation.makeGeometry(
                screenID: main.displayID,
                screenFrame: main.frame
            )
            return (main, geometry)
        }
        if let screen = NSScreen.screens.first {
            let geometry = IslandCapsulePresentation.makeGeometry(
                screenID: screen.displayID,
                screenFrame: screen.frame
            )
            return (screen, geometry)
        }
        return nil
    }

    /// 系统公开 API：顶安全区 + 左右 accessory 区间，用于判定硬件刘海。
    static func hasHardwareNotch(screen: NSScreen) -> Bool {
        resolve(screen: screen) != nil
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
