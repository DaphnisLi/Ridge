import AppKit
import CoreGraphics
import Foundation

/// 悬停展开态的附加宽度（PRODUCT §2.1「按钮只属于展开态」）。
///
/// 收缩态只展示信息；指针落在岛上 → 壳加宽（必要时同时加高）并露出操作按钮，信息簇保持不动。
/// 壳宽公式（`NotchGeometry` / `IslandChrome` / `IslandController` 镜像）必须与内容排布同源，故集中在此。
enum IslandHoverExpandedMetrics {
    /// 信息簇与操作按钮之间的间距。
    static let actionsSpacing: CGFloat = 8

    /// 双翼悬停加宽所需的当前内容状态（各调用方按本屏 / 本页现状填充）。
    struct Context {
        var focusIsCountUp: Bool
        var extendStepMinutes: Int
        var downloadCompleted: Bool
        var meetingShowJoin: Bool
        var meetingShowAuth: Bool

        /// 从当前会话状态取一份（壳层 / 控制器镜像共用）。
        @MainActor
        static func current() -> Context {
            Context(
                focusIsCountUp: FocusTimerSession.shared.snapshot.isCountUp,
                extendStepMinutes: FocusTimerSettings.shared.extendStepMinutes,
                downloadCompleted: DownloadCompleteSession.shared.pending?.phase == .completed,
                meetingShowJoin: MeetingLeadSession.shared.snapshot?.showJoin ?? false,
                meetingShowAuth: MeetingLeadSession.shared.snapshot?.showAuth ?? false
            )
        }
    }

    /// 专注操作区宽：倒计时 = `+Nm` 芯片 + 结束钮；正计时 = 暂停钮 + 结束钮。
    static func focusActionsWidth(isCountUp: Bool, extendStepMinutes: Int) -> CGFloat {
        let control = IslandStandbyControlChrome.visualDiameter
        if isCountUp {
            return control + actionsSpacing + control
        }
        let chip = NotchGeometry.focusTimerExtendChipWidth(minutes: extendStepMinutes)
        return chip + actionsSpacing + control
    }

    /// 会议半翼操作区宽：「入会 →」/「授权 →」（文案 + 4pt + 箭头）。
    static func meetingActionsWidth(showAuth: Bool) -> CGFloat {
        let title = showAuth ? L10n.Common.authorize : L10n.Meeting.joinEnter
        return IslandTextMetrics.width(of: title, fontSize: 13, weight: .semibold) + 4 + 12
    }

    /// 双翼某侧悬停展开后的翼宽：信息簇贴刘海不动，操作按钮加在外缘。
    static func dualWingWidth(
        base: CGFloat,
        side: IslandNoticeLayoutSide,
        context: Context
    ) -> CGFloat {
        switch side {
        case .focus:
            return base
                + actionsSpacing
                + focusActionsWidth(
                    isCountUp: context.focusIsCountUp,
                    extendStepMinutes: context.extendStepMinutes
                )
        case .download:
            guard context.downloadCompleted else { return base }
            return base
                + actionsSpacing
                + DownloadCompactStandbyMetrics.openBadgeWidth(showsShortcutChip: false, shortcutLabel: "")
        case .notice(let payload):
            switch payload {
            case .meetingLead:
                guard context.meetingShowJoin || context.meetingShowAuth else { return base }
                return base
                    + actionsSpacing
                    + meetingActionsWidth(showAuth: context.meetingShowAuth)
            case .ramPressure:
                // 半翼内信息簇 + 免打扰钮 + 进程树钮（两侧各 28）。
                return base + actionsSpacing + 28 + actionsSpacing + 28
            default:
                return base
            }
        case .media:
            return base
        }
    }

    /// 双翼左右翼宽（按指针所在侧加宽）；非 `.dual` 时两翼同宽。
    static func dualWingWidths(
        base: CGFloat,
        layout: IslandNoticeLayout,
        hoverSide: IslandFlushWingStyle.Side?,
        context: Context
    ) -> (leading: CGFloat, trailing: CGFloat) {
        guard case .dual(let left, let right) = layout else { return (base, base) }
        let leading = hoverSide == .leading
            ? dualWingWidth(base: base, side: left, context: context)
            : base
        let trailing = hoverSide == .trailing
            ? dualWingWidth(base: base, side: right, context: context)
            : base
        return (leading, trailing)
    }
}
