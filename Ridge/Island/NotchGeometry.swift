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
    /// 收起待命统一口径：壳宽 = 外边距×2 + 左内容 + 间距 + 中空（刘海）+ 间距 + 右内容。
    /// 与 `IslandNotchWingTipRow` 贴内容排布同源：左右内容按固有宽贴刘海侧，间距 2pt。
    static func standbyPanelWidth(
        left: CGFloat,
        right: CGFloat,
        notchWidth: CGFloat,
        isCapsulePresentation: Bool = false
    ) -> CGFloat {
        let clear = IslandChrome.wingTipCenterClearWidth(
            notchWidth: notchWidth,
            isCapsulePresentation: isCapsulePresentation
        )
        // 与 `IslandNotchWingTipRow.centerSpacer` 同构：刘海态两侧各 2pt；胶囊态只留一道中缝。
        let centerTotal = clear > 0.5
            ? clear + IslandChrome.wingTipNotchSideGap * 2
            : IslandChrome.capsuleWingTipCenterGap
        return pixelAlign(left + right + centerTotal + IslandChrome.contentHorizontal * 2)
    }

    /// 倒计时 / 加时待命宽：收缩 = 左环 | 右时长；展开（指针在岛上）= 左环 + 时长 | 右 `+Nm` 芯片 + 结束钮。
    /// 两侧内容贴刘海 2pt；按钮只在展开态出现，壳随内容加宽。
    static func focusTimerStandbyWidth(
        remainingSeconds: Int,
        extendStepMinutes: Int,
        notchWidth: CGFloat,
        showsActions: Bool = false,
        isCapsulePresentation: Bool = false
    ) -> CGFloat {
        let clock = IslandTextMetrics.width(
            of: FocusTimerFormatting.clock(remainingSeconds),
            fontSize: 15,
            weight: .semibold,
            design: .monospaced
        )
        let ring = FocusTimerCompactMetrics.progressRingDiameter
        let left = showsActions ? ring + focusTimerStandbyClusterSpacing + clock : ring
        let right: CGFloat = {
            guard showsActions else { return clock }
            let chip = focusTimerExtendChipWidth(minutes: extendStepMinutes)
            return chip + focusTimerStandbyClusterSpacing + IslandStandbyControlChrome.visualDiameter
        }()
        return standbyPanelWidth(
            left: left,
            right: right,
            notchWidth: notchWidth,
            isCapsulePresentation: isCapsulePresentation
        )
    }

    /// 待命簇内间距（环↔时长、芯片↔结束钮）。
    static let focusTimerStandbyClusterSpacing: CGFloat = 8
    /// 顺延芯片左右内边距（`FocusTimerStandbyExtendButton`）。
    static let focusTimerStandbyChipHorizontalPadding: CGFloat = 10

    /// 顺延芯片宽（`+Nm` 文案 + 左右内边距）；壳宽公式与按钮排布同源。
    static func focusTimerExtendChipWidth(minutes: Int) -> CGFloat {
        IslandTextMetrics.width(
            of: L10n.FocusTimer.extendChip(minutes),
            fontSize: 12,
            weight: .semibold,
            design: .monospaced
        ) + focusTimerStandbyChipHorizontalPadding * 2
    }

    /// 正计时待命宽：收缩 = 左环 | 右时长；展开（指针在岛上）= 左环 + 时长 + 暂停 | 右结束钮。
    /// 展开态保留时长信息，按钮追加在信息簇外侧，岛宽跟内容变。
    static func focusTimerCountUpStandbyWidth(
        elapsedSeconds: Int,
        notchWidth: CGFloat,
        showsActions: Bool = false,
        isCapsulePresentation: Bool = false
    ) -> CGFloat {
        let ring = FocusTimerCompactMetrics.progressRingDiameter
        let control = IslandStandbyControlChrome.visualDiameter
        let clock = IslandTextMetrics.width(
            of: FocusTimerFormatting.countUpClock(elapsedSeconds),
            fontSize: 15,
            weight: .semibold,
            design: .monospaced
        )
        let left: CGFloat = showsActions
            ? ring + focusTimerStandbyClusterSpacing + clock + focusTimerCountUpActionSpacing + control
            : ring
        let right: CGFloat = showsActions ? control : clock
        return standbyPanelWidth(
            left: left,
            right: right,
            notchWidth: notchWidth,
            isCapsulePresentation: isCapsulePresentation
        )
    }

    /// 正计时悬停：环 ↔ 暂停钮间距。
    static let focusTimerCountUpActionSpacing: CGFloat = 10

    /// 播放收起：左封面 | 右律动。
    static func mediaCompactPanelWidth(notchWidth: CGFloat, isCapsulePresentation: Bool = false) -> CGFloat {
        standbyPanelWidth(
            left: MediaCompactStandbyMetrics.artworkSide,
            right: MediaRhythmEqualizerMetrics.compactFrameWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: isCapsulePresentation
        )
    }

    /// 播放收起胶囊态宽（无刘海：封面 + 中缝 + 律动 + 外边距）。
    static var mediaCompactWidth: CGFloat {
        mediaCompactPanelWidth(notchWidth: 0, isCapsulePresentation: true)
    }

    /// 下载收起待命：进行中 = 左图标 + 标签 | 右进度条 + 百分比；
    /// 完成：收缩 = 左标签 | 右绿勾；展开（指针在岛上）= 左标签 | 右「打开」。
    static func downloadStandbyWidth(
        phase: DownloadIslandPhase,
        showsOpenShortcutChip: Bool,
        shortcutLabel: String,
        notchWidth: CGFloat,
        showsOpenActions: Bool = false,
        isCapsulePresentation: Bool = false
    ) -> CGFloat {
        let label = IslandTextMetrics.width(
            of: phase == .completed
                ? L10n.DownloadComplete.doneBadge
                : L10n.DownloadComplete.downloadingLabel,
            fontSize: 13,
            weight: .semibold
        )
        let left: CGFloat = {
            if phase == .completed {
                // 完成态左簇只留标签；状态绿勾放右簇（收缩态）→ 「打开」钮（展开态）。
                return label
            }
            return DownloadCompactStandbyMetrics.iconSide
                + IslandFlushWingStyle.iconLabelSpacing
                + label
        }()
        let right: CGFloat = {
            switch phase {
            case .downloading:
                // 进度条槽定宽 + 间距 + 百分比（定宽按「100」占位，避免进位时岛宽跳）。
                return DownloadCompactStandbyMetrics.progressBarSlotWidth
                    + DownloadCompactStandbyMetrics.trailingClusterSpacing
                    + DownloadCompactStandbyMetrics.percentLabelWidth
            case .completed:
                guard showsOpenActions else {
                    return DownloadCompactStandbyMetrics.doneGlyphSide
                }
                // 真岛用 AppKit 按钮（`DownloadOpenNSButton.intrinsicContentSize` 同口径）。
                return DownloadCompactStandbyMetrics.openBadgeWidth(
                    showsShortcutChip: showsOpenShortcutChip,
                    shortcutLabel: shortcutLabel
                )
            }
        }()
        return standbyPanelWidth(
            left: left,
            right: right,
            notchWidth: notchWidth,
            isCapsulePresentation: isCapsulePresentation
        )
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
        #if DEBUG
        // 调试：强制按「无硬件刘海」走胶囊态（实机核对胶囊布局用）。
        if IslandDebugOverrides.forcesCapsulePresentation { return nil }
        #endif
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
