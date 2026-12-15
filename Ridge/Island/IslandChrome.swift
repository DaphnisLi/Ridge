import CoreGraphics
import Foundation
import SwiftUI

/// 灵动岛壳层统一内边距。小组件 / 通知卡只排内部内容，**禁止**再加与岛边之间的外圈间距。
/// 下边距过大的常见原因：内容根视图又写了 `.padding(.vertical)` 或照搬 HTML `py-*`，与 `contentBottom` 叠层。
///
/// 左右 / 底边是**固定令牌**；改数值须同步 `RidgeTests`（`island-chrome-double-padding`）。
enum IslandChrome {
    /// 内容区相对面板左右边（展开页 / tip / 短提示统一；原 14，收为半档）。
    /// 令牌来自 `LockedInvariants.Chrome`（未授权禁止改锁定文件）。
    static let contentHorizontal: CGFloat = LockedInvariants.Chrome.contentHorizontal
    /// 内容区相对面板底边；与左右边距一致。
    static let contentBottom: CGFloat = contentHorizontal

    /// 刘海态贴屏顶封口高：盖住磨砂软边 / CAShapeLayer AA 露出的发丝缝（胶囊有 topGap，不封）。
    static let topEdgeSealHeight: CGFloat = 2

    /// 左右内边距合计（从内容宽反推面板宽时用）。
    static var horizontalInsetTotal: CGFloat { contentHorizontal * 2 }

    /// 展开态统一顶距：躲开刘海 / 摄像头盲区；各页（含控制台）共用，勿再按 layout 减一截。
    static func expandedTopInset(notchHeight: CGFloat) -> CGFloat {
        max(16, notchHeight + 6)
    }

    /// 设置预览用：真岛顶距含刘海盲区，贴顶时被硬件挡住；预览无刘海，若照搬会留下大块空黑、整体发暗。
    /// 只保留「刘海下沿 → 内容」的可见间隙，左右/底与卡片样式仍与真岛一致。
    static func previewExpandedVisibleTopInset(notchHeight: CGFloat = 32) -> CGFloat {
        max(contentBottom, expandedTopInset(notchHeight: notchHeight) - notchHeight)
    }

    /// 瞬时通知顶距（无标题行，略抬高整块内容）。
    static func noticeTopInset(notchHeight: CGFloat) -> CGFloat {
        max(expandedTopInset(notchHeight: notchHeight), (notchHeight * 0.5 + 4) * 2)
    }

    /// 遗留左右翼 tip 令牌（已无业务使用；测试仍锁定数值防回退）。
    static let compactTipTopInset: CGFloat = 0
    static let compactTipBottom: CGFloat = LockedInvariants.Chrome.compactTipBottom

    /// 矮胶囊短提示（「已复制」等）：躲开刘海后落在正下方。取色 / 框选 / 会议 / 久坐走翼 tip。
    static func shortTipTopInset(notchHeight: CGFloat) -> CGFloat {
        max(10, notchHeight)
    }

    /// 短提示底距：仍明显小于展开页默认 contentBottom。
    static let shortTipBottom: CGFloat = 6

    /// 「已复制」等内容区估算高度（不含 chrome 顶/底）；遗留短条契约仍保留给测试 / 旧路径。
    static let shortTipContentHeight: CGFloat = 30

    /// 「已复制」圆形微岛直径（刘海右侧 Ø32）。
    static let notchRightOrbDiameter: CGFloat = LockedInvariants.Chrome.notchRightOrbDiameter
    /// 微岛相对刘海右缘的空隙（略贴刘海，比稿面 8px 更靠左）。
    static let notchRightOrbGap: CGFloat = LockedInvariants.Chrome.notchRightOrbGap
    /// 方案 02 入场时长（流光→坍缩→板夹→绿勾），约 0.9s。
    static let notchRightOrbEntranceNanoseconds: UInt64 = LockedInvariants.Chrome.notchRightOrbEntranceNanoseconds
    /// 入场结束后定格再消失的时长。
    static let notchRightOrbLingerNanoseconds: UInt64 = LockedInvariants.Chrome.notchRightOrbLingerNanoseconds
    /// 「已复制」圆岛自动收起总时长 = 入场 + 定格。
    static var notchRightOrbAutoDismissNanoseconds: UInt64 {
        LockedInvariants.Chrome.notchRightOrbAutoDismissNanoseconds
    }

    /// 翼 tip 默认单侧翼宽（本机电 / 系统专注等）。
    static let preparedWingWidth: CGFloat = LockedInvariants.Chrome.preparedWingWidth
    /// 会议满岛：比默认翼再收窄；右翼会议名滚动（PRODUCT §5.1）。
    static let preparedMeetingWingWidth: CGFloat = 56
    /// 外设满岛 tip 单侧翼宽：比默认翼收一档；长设备名在左翼内滚动。
    static let preparedPeripheralWingWidth: CGFloat = LockedInvariants.Chrome.preparedPeripheralWingWidth
    /// 网络 tip 单侧翼宽：比会议略收；SSID / VPN 名放不下则左翼滚动。
    static let preparedNetworkLinkWingWidth: CGFloat = LockedInvariants.Chrome.preparedNetworkLinkWingWidth
    /// 专注终局翼 tip：右翼要装备注+回车，比会议略宽。
    static let preparedFocusCompletedWingWidth: CGFloat = LockedInvariants.Chrome.preparedFocusCompletedWingWidth
    /// AI 额度：仅图标 + 圆环，极窄；禁套会议翼宽。
    static let preparedAIUsageWingWidth: CGFloat = 28
    /// 久坐：左环规 / 右`30m`↔悬停免打扰；贴刘海 1pt，翼宽贴内容（勿再 44 外缘空黑）。
    static let preparedMoveReminderWingWidth: CGFloat = 28
    /// RAM 高压：左图标 / 右%（悬停双方钮）；翼宽够装 Ø28 图标。
    static let preparedRAMPressureWingWidth: CGFloat = 40

    /// 短 tip 上岛前强制面板尺寸（遗留；「已复制」已改圆岛）。
    static func preparedShortTipPanelSize(notchWidth: CGFloat, notchHeight: CGFloat) -> CGSize {
        let height = shortTipTopInset(notchHeight: notchHeight)
            + shortTipContentHeight
            + shortTipBottom
        let width = max(notchWidth + 96, 260)
        return CGSize(width: width, height: height)
    }

    /// 展开态通知大面板（外设接入 / 本机电量 / 下载完成）内容区高度：
    /// 大图标或缩略图 + 两行文案（标题 + 副标题）一排。
    static let expandedNoticeContentHeight: CGFloat = 52
    /// 展开态通知大面板的最小内容宽（图标 + 文案 + 右侧环 / 图标）。
    static let expandedNoticeMinContentWidth: CGFloat = 300

    /// 展开态通知大面板上岛前预备尺寸：内容自撑后由 `reportIslandPanelSize` 覆盖；
    /// 此处只防 Preference 未到时壳卡在刘海宽 / 刘海高。
    static func preparedExpandedNoticePanelSize(
        notchWidth: CGFloat,
        notchHeight: CGFloat
    ) -> CGSize {
        let height = noticeTopInset(notchHeight: notchHeight)
            + expandedNoticeContentHeight
            + contentBottom
        let width = max(notchWidth, expandedNoticeMinContentWidth) + horizontalInsetTotal
        return CGSize(width: width, height: height)
    }

    /// 「已复制」圆岛上岛前强制尺寸（Ø32）；须先于换皮写入。
    static func preparedNotchRightOrbPanelSize() -> CGSize {
        CGSize(width: notchRightOrbDiameter, height: notchRightOrbDiameter)
    }

    /// 相对刘海中心的水平偏移：把圆岛中心放到「刘海右缘 + gap + 半径」。
    static func notchRightOrbCenterOffsetX(notchWidth: CGFloat) -> CGFloat {
        notchWidth / 2 + notchRightOrbGap + notchRightOrbDiameter / 2
    }

    static func isNotchRightOrbPanelSize(_ size: CGSize, slop: CGFloat = 1) -> Bool {
        abs(size.width - notchRightOrbDiameter) <= slop
            && abs(size.height - notchRightOrbDiameter) <= slop
    }

    /// 翼 tip / 半岛内容相对刘海左右缘的空隙（PRODUCT：翼内 padding，勿贴死硬件圆角）。
    static let wingTipNotchSideGap: CGFloat = 2

    /// 胶囊态翼 tip 左右内容之间的中缝（无刘海，两簇并成一颗时用）。
    /// 原 8 → 16 → 现按用户要求扩大二倍至 32。
    static let capsuleWingTipCenterGap: CGFloat = 32

    /// 翼 tip / 终局满岛中空：内置=刘海宽；外接胶囊单 tip=0（左右翼并成一颗居中）。
    /// 内容与刘海的 1pt 缝由 `IslandNotchWingTipRow` / `IslandDualNotchWingRow` 翼内 padding 承担，勿再把中空抬宽。
    static func wingTipCenterClearWidth(
        notchWidth: CGFloat,
        isCapsulePresentation: Bool
    ) -> CGFloat {
        if isCapsulePresentation { return 0 }
        return max(notchWidth, 110)
    }

    /// 翼 tip 内容总宽（两翼 + 中空）。
    static func wingTipContentWidth(
        wingWidth: CGFloat,
        notchWidth: CGFloat,
        isCapsulePresentation: Bool
    ) -> CGFloat {
        wingWidth * 2 + wingTipCenterClearWidth(
            notchWidth: notchWidth,
            isCapsulePresentation: isCapsulePresentation
        )
    }

    /// 翼 tip 上岛前强制面板尺寸。外设满岛用更窄 `preparedPeripheralWingWidth`。
    /// 外接胶囊：无假刘海中空，单 tip 一颗居中。
    /// 高=音乐全岛收起高（`compactPanelHeight`）；禁止再叠 `compactTipBottom` 把壳抬高。
    static func preparedWingTipPanelSize(
        notchWidth: CGFloat,
        notchHeight: CGFloat,
        wingWidth: CGFloat = preparedWingWidth,
        isCapsulePresentation: Bool = false
    ) -> CGSize {
        let height = NotchGeometry.compactPanelHeight(notchHeight: notchHeight)
        let width = wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: isCapsulePresentation
        ) + horizontalInsetTotal
        return CGSize(width: width, height: height)
    }

    /// 专注终局（双翼半岛）：高=刘海齐平，禁止再叠 `compactTipBottom` / 全岛 +1pt。
    static func preparedFocusCompletedPanelSize(
        notchWidth: CGFloat,
        notchHeight: CGFloat,
        isCapsulePresentation: Bool = false
    ) -> CGSize {
        let height = NotchGeometry.compactPeninsulaPanelHeight(notchHeight: notchHeight)
        let width = wingTipContentWidth(
            wingWidth: preparedFocusCompletedWingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: isCapsulePresentation
        ) + horizontalInsetTotal
        return CGSize(width: width, height: height)
    }

    /// 双槽左翼**内容**宽（音乐/专注）；过宽会让音符与时长之间空洞过大。
    static let dualFlushLeftWingWidth: CGFloat = LockedInvariants.Chrome.dualFlushLeftWingWidth
    /// 进程结束 tip 单独上岛：内容更短，翼宽收一档（稿 ~86–104）。
    static let dualFlushCompactWingWidth: CGFloat = LockedInvariants.Chrome.dualFlushCompactWingWidth

    /// 左右翼黑底伸进刘海弧度的空宽（只铺黑、禁止放图标/文案）；过小会在刘海圆角处露缺口。
    static let dualFlushNotchUnderlap: CGFloat = LockedInvariants.Chrome.dualFlushNotchUnderlap

    /// 兼容旧名：同 `dualFlushNotchUnderlap`。
    static var dualFlushLeftNotchBleed: CGFloat { dualFlushNotchUnderlap }

    /// 双槽右侧内容宽（圆岛或与左翼同宽的 flush）。
    /// 内置：「已复制」圆岛与刘海外缘留 `notchRightOrbGap`；外接胶囊中缝已由 `dualWingCenterGap` 承担，右槽只计 Ø。
    /// 非圆岛右侧与左翼同宽（音乐标准），禁止再用窄胶囊 112 造成左右不对称。
    /// `trailingWingWidth`：右翼悬停展开（出按钮）时的翼宽覆盖；nil = 与左翼同宽。
    static func dualFlushRightSideWidth(
        rightIsOrb: Bool,
        wingWidth: CGFloat = dualFlushLeftWingWidth,
        trailingWingWidth: CGFloat? = nil,
        isCapsulePresentation: Bool = false
    ) -> CGFloat {
        if rightIsOrb {
            if isCapsulePresentation {
                return notchRightOrbDiameter
            }
            return notchRightOrbGap + notchRightOrbDiameter
        }
        return trailingWingWidth ?? wingWidth
    }

    /// 双槽贴刘海：高=半岛刘海齐平；右为「已复制」圆岛时左宽右窄，勿整条黑底包住圆岛。
    /// 总宽不含 underlap（underlap 吃进 notch 槽，由黑底铺进弧度）。
    /// 外接胶囊：中缝用 `Capsule.dualWingCenterGap`，禁止把假刘海宽当两翼空隙。
    static func preparedDualFlushPanelSize(
        notchWidth: CGFloat,
        notchHeight: CGFloat,
        rightIsOrb: Bool = false,
        wingWidth: CGFloat = dualFlushLeftWingWidth,
        trailingWingWidth: CGFloat? = nil,
        isCapsulePresentation: Bool = false
    ) -> CGSize {
        let height = NotchGeometry.compactPeninsulaPanelHeight(notchHeight: notchHeight)
        let center = IslandCapsulePresentation.dualFlushCenterWidth(
            isCapsulePresentation: isCapsulePresentation,
            hardwareOrSyntheticNotchWidth: notchWidth,
            rightIsOrb: rightIsOrb
        )
        let width = wingWidth + center + dualFlushRightSideWidth(
            rightIsOrb: rightIsOrb,
            wingWidth: wingWidth,
            trailingWingWidth: trailingWingWidth,
            isCapsulePresentation: isCapsulePresentation
        )
        return CGSize(width: width, height: height)
    }

    /// 双翼黑底铺开宽：必须等于 dual body / `DualNotchWingRow`，**禁止**跟滞后的 `shellWidth`。
    /// 壳弹簧从音乐全岛 247 弹到半岛 419 时，若黑底绑 shell 会只盖住中间，左右图标透出壁纸。
    static func dualFlushFillSpanWidth(dualBodyWidth: CGFloat) -> CGFloat {
        max(dualBodyWidth, 1)
    }

    /// 双翼黑底铺开高：必须等于 dual body（刘海齐平），**禁止**跟滞后的 `shellHeight`。
    /// 壳常从全岛 33 弹到半岛 32；若取 max(shell, dual) 翼会比硬件刘海探出 1pt。
    static func dualFlushFillSpanHeight(shellHeight: CGFloat, dualBodyHeight: CGFloat) -> CGFloat {
        _ = shellHeight
        return max(dualBodyHeight, 1)
    }

    /// 非对称双槽水平偏移：让内容中的刘海空隙对准硬件刘海，多出来的左翼往左伸（勿往右顶进刘海）。
    /// 公式：`(rightSide - leftWing) / 2`；左更宽时为负。
    static func dualFlushHorizontalOffsetX(
        rightIsOrb: Bool,
        wingWidth: CGFloat = dualFlushLeftWingWidth,
        trailingWingWidth: CGFloat? = nil,
        isCapsulePresentation: Bool = false
    ) -> CGFloat {
        (
            dualFlushRightSideWidth(
                rightIsOrb: rightIsOrb,
                wingWidth: wingWidth,
                trailingWingWidth: trailingWingWidth,
                isCapsulePresentation: isCapsulePresentation
            ) - wingWidth
        ) / 2
    }

    /// 壳层表面类型：决定顶/底/左右 inset；`IslandBody` 与测试共用。
    /// 外形裁切另见 `IslandOutlineStyle`（提示胶囊 / 常驻上直角）。
    enum Surface: String, CaseIterable {
        /// 展开内容页（控制台 / 面板类 widget）。
        case expanded
        /// 遗留左右翼 tip inset（会议 tip 等）。
        case notchWingTip
        /// 音乐/专注 + 短 C：贴刘海左右翼，高=刘海；内容自撑，零 inset。
        case dualFlush
        /// 刘海正下方矮胶囊（遗留短 tip）。
        case shortBelowNotchTip
        /// 刘海右侧圆形微岛（「已复制」方案 02）；内容自撑 Ø32，无外圈 inset。
        case notchRightOrb
        /// 其它瞬时通知（普通通知顶距 + 默认底距；外形仍为胶囊）。
        case notice
    }

    struct Insets: Equatable {
        var top: CGFloat
        var bottom: CGFloat
        var horizontal: CGFloat
    }

    /// 唯一边距解析入口；禁止在 View 里再抄一套 magic。
    static func insets(for surface: Surface, notchHeight: CGFloat) -> Insets {
        switch surface {
        case .notchWingTip:
            // 高=compactPanelHeight（与音乐收起同）；底距 0，禁叠 compactTipBottom 把真岛抬出刘海。
            return Insets(
                top: compactTipTopInset,
                bottom: 0,
                horizontal: contentHorizontal
            )
        case .dualFlush:
            // 与刘海同高；左右翼贴边，禁止再叠 tip/notice 边距把内容挤没。
            return Insets(
                top: LockedInvariants.Chrome.dualFlushInsetTop,
                bottom: LockedInvariants.Chrome.dualFlushInsetBottom,
                horizontal: LockedInvariants.Chrome.dualFlushInsetHorizontal
            )
        case .shortBelowNotchTip:
            return Insets(
                top: shortTipTopInset(notchHeight: notchHeight),
                bottom: shortTipBottom,
                horizontal: contentHorizontal
            )
        case .notchRightOrb:
            return Insets(
                top: LockedInvariants.Chrome.dualFlushInsetTop,
                bottom: LockedInvariants.Chrome.dualFlushInsetBottom,
                horizontal: LockedInvariants.Chrome.dualFlushInsetHorizontal
            )
        case .notice:
            return Insets(
                top: noticeTopInset(notchHeight: notchHeight),
                bottom: contentBottom,
                horizontal: contentHorizontal
            )
        case .expanded:
            return Insets(
                top: expandedTopInset(notchHeight: notchHeight),
                bottom: contentBottom,
                horizontal: contentHorizontal
            )
        }
    }
}

/// 展开态面板尺寸由内容测量上报；壳层只负责 clamp，不按 layout 写死宽高。
struct IslandPanelSizeKey: PreferenceKey {
    static var defaultValue: CGSize = .zero

    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next.width > 0.5, next.height > 0.5 {
            value = next
        }
    }
}

/// 翼排布左 / 右内容实测宽（`IslandNotchWingTipRow` 上报）：
/// 壳据此水平偏移 `(右 − 左) / 2`，让行内中空正对硬件刘海（只居中会让宽侧伸进刘海被挡）。
struct IslandWingLeftWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        if next > 0.5 { value = next }
    }
}

struct IslandWingRightWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        if next > 0.5 { value = next }
    }
}

extension View {
    /// 把自身布局尺寸上报给岛壳（用于自适应面板）。
    func reportIslandPanelSize() -> some View {
        background(
            GeometryReader { geo in
                Color.clear.preference(key: IslandPanelSizeKey.self, value: geo.size)
            }
        )
    }
}

enum IslandPanelSizing {
    /// 将内容测得尺寸钳到刘海下限与屏宽上限。
    /// 「已复制」圆岛 Ø32 不得抬到刘海宽高，否则贴右锚点错位。
    static func clamp(
        _ size: CGSize,
        notchWidth: CGFloat,
        notchHeight: CGFloat,
        maxWidth: CGFloat
    ) -> CGSize {
        if IslandChrome.isNotchRightOrbPanelSize(size) {
            let d = IslandChrome.notchRightOrbDiameter
            return CGSize(
                width: NotchGeometry.pixelAlign(d),
                height: NotchGeometry.pixelAlign(d)
            )
        }
        let minH = max(notchHeight, 1)
        // 外接双槽（翼+小中缝+翼/圆岛）总宽常小于合成假刘海；禁止抬到 notchWidth，
        // 否则 body 比 DualNotchWingRow 更宽 → 内容居中、黑底贴左，律动条漂在缝外。
        let preserveNarrowCompact =
            size.width + 0.5 < notchWidth
            && size.height <= minH + 8
            && size.width + 0.5 >= IslandChrome.notchRightOrbDiameter
        let minW = preserveNarrowCompact ? max(size.width, 1) : max(notchWidth, 1)
        let width = min(max(size.width, minW), max(maxWidth, minW))
        let height = max(size.height, minH)
        return CGSize(
            width: NotchGeometry.pixelAlign(width),
            height: NotchGeometry.pixelAlign(height)
        )
    }

    /// 展开态可见面板：优先 live Preference/`viewModel.panelSize`，禁止死盯 refreshRoot 快照。
    /// 否则媒体等 hugs 缩高后黑底仍停在预备下限，控件下留下大块空边。
    static func resolvedExpandedBodySize(
        livePanelSize: CGSize,
        overlaySnapshot: CGSize
    ) -> CGSize? {
        if livePanelSize.width > 1, livePanelSize.height > 1 {
            return livePanelSize
        }
        if overlaySnapshot.width > 1, overlaySnapshot.height > 1 {
            return overlaySnapshot
        }
        return nil
    }
}

/// 当前屏刘海高度，供控制台等内容按 chrome 反推画布高。
private struct IslandNotchHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat = 32
}

private struct IslandNotchWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 160
}

private struct IslandUsesCapsulePresentationKey: EnvironmentKey {
    static let defaultValue = false
}

/// 指针是否落在本屏岛壳上（收缩待命 / 程序展开 tip 皆算）→ 展开态唯一入口。
private struct IslandPointerInsideKey: EnvironmentKey {
    static let defaultValue = false
}

/// 双翼半岛：指针落在哪一侧（该侧加宽出钮）；未落在任一侧为 nil。
private struct IslandHoverWingSideKey: EnvironmentKey {
    static let defaultValue: IslandFlushWingStyle.Side? = nil
}

/// 库卡预览翼行宽：只由 `SettingsIslandPreviewWidth.libraryPreviewContentWidth` 注入（203 − 左右留白）。
/// 设置后翼行/下载全岛按此宽重算中空 —— **只收宽，字号与高度不变**，避免整体缩放把岛压扁。
private struct IslandLibraryRowWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

extension EnvironmentValues {
    var islandNotchHeight: CGFloat {
        get { self[IslandNotchHeightKey.self] }
        set { self[IslandNotchHeightKey.self] = newValue }
    }

    var islandNotchWidth: CGFloat {
        get { self[IslandNotchWidthKey.self] }
        set { self[IslandNotchWidthKey.self] = newValue }
    }

    /// 外接胶囊态：内容应垂直居中，媒体待命勿再为刘海留中空。
    var islandUsesCapsulePresentation: Bool {
        get { self[IslandUsesCapsulePresentationKey.self] }
        set { self[IslandUsesCapsulePresentationKey.self] = newValue }
    }

    /// 指针是否落在本屏岛壳上：待命小岛 / tip 的展开态判据（按钮只在展开态出现）。
    var islandPointerInside: Bool {
        get { self[IslandPointerInsideKey.self] }
        set { self[IslandPointerInsideKey.self] = newValue }
    }

    /// 双翼半岛：指针所在侧（该侧翼加宽并露出操作按钮）。
    var islandHoverWingSide: IslandFlushWingStyle.Side? {
        get { self[IslandHoverWingSideKey.self] }
        set { self[IslandHoverWingSideKey.self] = newValue }
    }

    /// 库卡预览翼行宽（`nil` = 真岛 / 详情页，按刘海算中空）。
    var islandLibraryRowWidth: CGFloat? {
        get { self[IslandLibraryRowWidthKey.self] }
        set { self[IslandLibraryRowWidthKey.self] = newValue }
    }
}
