import CoreGraphics
import Foundation

/// 展开态面板尺寸与悬停保展开的**调用入口**。
///
/// 固定契约实现在 `LockedInvariants`（未经用户授权禁止改）。本类型只转发 + 保留仍依赖壳层几何的辅助（翼 tip 等）。
///
/// 改 `IslandController` 悬停 / `IslandViewModel.panelSize` / Preference 上报前必读
/// `.cursor/rules/island-hover-retention.mdc` 与 `.cursor/rules/locked-invariants.mdc`，并跑 `RidgeTests`。
enum IslandExpandedPanelPolicy {
    static let accidentalShrinkThreshold = LockedInvariants.HoverRetention.accidentalShrinkThreshold
    static let contentScrollHoldGrace = LockedInvariants.HoverRetention.contentScrollHoldGrace
    static let fileDragApproachHorizontalOutset = LockedInvariants.HoverRetention.fileDragApproachHorizontalOutset
    static let fileDragApproachMinHeightInNotches = LockedInvariants.HoverRetention.fileDragApproachMinHeightInNotches
    static let postFileDragHoverSuppress = LockedInvariants.HoverRetention.postFileDragHoverSuppress
    static let postDownloadOpenHoverSuppress = LockedInvariants.Download.postOpenHoverSuppress
    static let collapsedInteractivePadX = LockedInvariants.HoverRetention.collapsedInteractivePadX
    static let collapsedInteractivePadY = LockedInvariants.HoverRetention.collapsedInteractivePadY
    static let retentionPanelPad = LockedInvariants.HoverRetention.retentionPanelPad
    static let retentionPanelBottomExtra = LockedInvariants.HoverRetention.retentionPanelBottomExtra

    static func shouldApplyMeasuredSize(
        current: CGSize,
        measured: CGSize,
        isExpanded: Bool,
        allowShrink: Bool,
        shrinkThreshold: CGFloat = accidentalShrinkThreshold
    ) -> Bool {
        LockedInvariants.HoverRetention.shouldApplyMeasuredSize(
            current: current,
            measured: measured,
            isExpanded: isExpanded,
            allowShrink: allowShrink,
            shrinkThreshold: shrinkThreshold
        )
    }

    static func isWingToShortTipResize(
        current: CGSize,
        measured: CGSize,
        shrinkH: CGFloat,
        shrinkThreshold: CGFloat = accidentalShrinkThreshold
    ) -> Bool {
        LockedInvariants.HoverRetention.isWingToShortTipResize(
            current: current,
            measured: measured,
            shrinkH: shrinkH,
            shrinkThreshold: shrinkThreshold
        )
    }

    static func retentionFrame(
        notchFrame: CGRect,
        panelFrame: CGRect,
        expanded: Bool,
        notchPad: CGFloat = LockedInvariants.HoverRetention.hoverExpandNotchPad,
        panelPad: CGFloat = LockedInvariants.HoverRetention.retentionPanelPad,
        panelBottomExtra: CGFloat = LockedInvariants.HoverRetention.retentionPanelBottomExtra
    ) -> CGRect {
        LockedInvariants.HoverRetention.retentionFrame(
            notchFrame: notchFrame,
            panelFrame: panelFrame,
            expanded: expanded,
            notchPad: notchPad,
            panelPad: panelPad,
            panelBottomExtra: panelBottomExtra
        )
    }

    static func hoverExpandFrame(
        notchFrame: CGRect,
        notchPad: CGFloat = LockedInvariants.HoverRetention.hoverExpandNotchPad
    ) -> CGRect {
        LockedInvariants.HoverRetention.hoverExpandFrame(notchFrame: notchFrame, notchPad: notchPad)
    }

    static func isFileDragApproachEnabled(shelfEnabled: Bool, isFileDrag: Bool) -> Bool {
        LockedInvariants.HoverRetention.isFileDragApproachEnabled(
            shelfEnabled: shelfEnabled,
            isFileDrag: isFileDrag
        )
    }

    static func isMagneticStagingEnabled(
        shelfEnabled: Bool,
        magneticEnabled: Bool,
        isFileDrag: Bool
    ) -> Bool {
        LockedInvariants.HoverRetention.isMagneticStagingEnabled(
            shelfEnabled: shelfEnabled,
            magneticEnabled: magneticEnabled,
            isFileDrag: isFileDrag
        )
    }

    static func fileDragApproachFrame(
        notchFrame: CGRect,
        horizontalOutset: CGFloat = fileDragApproachHorizontalOutset,
        minHeightInNotches: CGFloat = fileDragApproachMinHeightInNotches
    ) -> CGRect {
        LockedInvariants.HoverRetention.fileDragApproachFrame(
            notchFrame: notchFrame,
            horizontalOutset: horizontalOutset,
            minHeightInNotches: minHeightInNotches
        )
    }

    static func fileDragApproachBottomOutset(notchHeight: CGFloat) -> CGFloat {
        let h = max(notchHeight, 1)
        return max(0, h * fileDragApproachMinHeightInNotches - h)
    }

    static func shouldBlockFocusCompletedSticky(downloadCompactActive: Bool) -> Bool {
        downloadCompactActive
    }

    static func shouldExpandCollapsedForPointer(
        mouse: CGPoint,
        notchFrame: CGRect,
        isFileDrag: Bool,
        fileDragApproachContainsMouse: Bool,
        hoverExpandSuppressed: Bool = false
    ) -> Bool {
        LockedInvariants.HoverRetention.shouldExpandCollapsedForPointer(
            mouse: mouse,
            notchFrame: notchFrame,
            isFileDrag: isFileDrag,
            fileDragApproachContainsMouse: fileDragApproachContainsMouse,
            hoverExpandSuppressed: hoverExpandSuppressed
        )
    }

    static func collapsedInteractiveFrame(
        panelFrame: CGRect,
        notchFrame: CGRect
    ) -> CGRect {
        LockedInvariants.HoverRetention.collapsedInteractiveFrame(
            panelFrame: panelFrame,
            notchFrame: notchFrame
        )
    }

    static func shouldExpandCollapsedForMediaCompact(
        notchHover: Bool,
        pointerOverCompactPanel: Bool,
        mediaCompactVisible: Bool,
        hoverExpandSuppressed: Bool,
        pointerOverFocusTrailingWing: Bool = false
    ) -> Bool {
        // 右翼禁开媒体：`LockedInvariants.Media.shouldOpenMediaOnTrailingFocusWing` == false
        if pointerOverFocusTrailingWing,
           !LockedInvariants.Media.shouldOpenMediaOnTrailingFocusWing()
        {
            return false
        }
        return LockedInvariants.HoverRetention.shouldExpandCollapsedForMediaCompact(
            notchHover: notchHover,
            pointerOverCompactPanel: pointerOverCompactPanel,
            mediaCompactVisible: mediaCompactVisible,
            hoverExpandSuppressed: hoverExpandSuppressed,
            pointerOverFocusTrailingWing: pointerOverFocusTrailingWing
        )
    }

    /// 半岛双翼里专注所在侧（左计时·右音乐时为 leading；左下载·右计时为 trailing）。
    static func focusWingSide(from layout: IslandNoticeLayout) -> IslandFlushWingStyle.Side? {
        guard case .dual(let left, let right) = layout else { return nil }
        if case .focus = left { return .leading }
        if case .focus = right { return .trailing }
        return nil
    }

    /// 收起双翼且专注在其中一侧（无 tip）；用于 morph 钉住与禁开媒体。
    static func isFocusTrailingDualStandby(
        mediaVisible: Bool,
        downloadActive: Bool,
        focusStandby: Bool,
        hasNoticePayload: Bool
    ) -> Bool {
        guard focusStandby, !hasNoticePayload else { return false }
        // 音乐+计时 / 下载+计时：专注都在双翼里。音乐+下载时右翼是下载，计时等右翼。
        if mediaVisible {
            return !downloadActive
        }
        return downloadActive
    }

    static func isPointerOverFocusTrailingWing(
        mouse: CGPoint,
        notchFrame: CGRect,
        panelFrame: CGRect,
        focusTrailingDualVisible: Bool,
        focusWingSide: IslandFlushWingStyle.Side? = .trailing
    ) -> Bool {
        guard focusTrailingDualVisible, let side = focusWingSide else { return false }
        let hit = collapsedInteractiveFrame(panelFrame: panelFrame, notchFrame: notchFrame)
        guard hit.contains(mouse) else { return false }
        switch side {
        case .trailing:
            let trailingStart = notchFrame.maxX - IslandChrome.dualFlushNotchUnderlap
            return mouse.x >= trailingStart
        case .leading:
            let leadingEnd = notchFrame.minX + IslandChrome.dualFlushNotchUnderlap
            return mouse.x <= leadingEnd
        }
    }

    /// 音乐+计时半岛：右翼现为音乐（计时居左）；命中右翼用于开媒体，非专注 morph。
    static func isPointerOverMediaFocusTrailingWing(
        mouse: CGPoint,
        notchFrame: CGRect,
        mediaFocusDualVisible: Bool
    ) -> Bool {
        guard mediaFocusDualVisible else { return false }
        return mouse.x > notchFrame.maxX
    }

    static func shouldForceCollapseAfterShelfFileDragMouseUp(
        hadShelfFileDragExpand: Bool,
        dropCompletedRecently: Bool,
        isExpanded: Bool,
        pointerInExpandedRetention: Bool
    ) -> Bool {
        LockedInvariants.HoverRetention.shouldForceCollapseAfterShelfFileDragMouseUp(
            hadShelfFileDragExpand: hadShelfFileDragExpand,
            dropCompletedRecently: dropCompletedRecently,
            isExpanded: isExpanded,
            pointerInExpandedRetention: pointerInExpandedRetention
        )
    }

    static func isCollapsedSizedWhileExpanded(
        panel: CGSize,
        notch: CGSize,
        isExpanded: Bool,
        slop: CGFloat = 8
    ) -> Bool {
        LockedInvariants.HoverRetention.isCollapsedSizedWhileExpanded(
            panel: panel,
            notch: notch,
            isExpanded: isExpanded,
            slop: slop
        )
    }

    static func expandedRetentionFloor(notch: CGSize) -> CGSize {
        LockedInvariants.HoverRetention.expandedRetentionFloor(notch: notch)
    }

    /// 展开态高度判据（PRODUCT §2.1）：收缩态高度 = 刘海高，展开态高度远大于刘海高。
    /// 面板仍贴着刘海高（翼 tip / 圆岛 / 贴刘海待命）时不算展开态，岛底走实心黑。
    static func isExpandedSizedPanelHeight(
        panelHeight: CGFloat,
        notchHeight: CGFloat,
        slop: CGFloat = 8
    ) -> Bool {
        panelHeight > max(notchHeight, 1) + slop
    }

    static func resolvedRetentionPanelSize(
        panel: CGSize,
        stable: CGSize,
        notch: CGSize,
        isExpanded: Bool
    ) -> CGSize {
        LockedInvariants.HoverRetention.resolvedRetentionPanelSize(
            panel: panel,
            stable: stable,
            notch: notch,
            isExpanded: isExpanded
        )
    }

    static func retentionContainsMidLowerPoint(
        notchFrame: CGRect,
        panelFrame: CGRect,
        expanded: Bool
    ) -> Bool {
        LockedInvariants.HoverRetention.retentionContainsMidLowerPoint(
            notchFrame: notchFrame,
            panelFrame: panelFrame,
            expanded: expanded
        )
    }

    static func isTransientShortPanel(
        _ panel: CGSize,
        notch: CGSize,
        maxHeightAboveNotch: CGFloat = 48,
        maxWidthAboveNotch: CGFloat = 140
    ) -> Bool {
        LockedInvariants.HoverRetention.isTransientShortPanel(
            panel,
            notch: notch,
            maxHeightAboveNotch: maxHeightAboveNotch,
            maxWidthAboveNotch: maxWidthAboveNotch
        )
    }

    static func shouldPreferStableRetention(
        panel: CGSize,
        stable: CGSize,
        notch: CGSize,
        isExpanded: Bool,
        heightSlop: CGFloat = 40,
        widthSlop: CGFloat = 80
    ) -> Bool {
        LockedInvariants.HoverRetention.shouldPreferStableRetention(
            panel: panel,
            stable: stable,
            notch: notch,
            isExpanded: isExpanded,
            heightSlop: heightSlop,
            widthSlop: widthSlop
        )
    }

    static func shouldHoldExpandForRecentScroll(
        lastScrollAt: Date?,
        now: Date = Date(),
        grace: TimeInterval = contentScrollHoldGrace
    ) -> Bool {
        LockedInvariants.HoverRetention.shouldHoldExpandForRecentScroll(
            lastScrollAt: lastScrollAt,
            now: now,
            grace: grace
        )
    }

    static func wingTipInteractivePanelSize(
        current: CGSize,
        notchWidth: CGFloat,
        notchHeight: CGFloat,
        usesNotchWingChrome: Bool,
        wingWidth: CGFloat = IslandChrome.preparedWingWidth,
        focusCompletedFlush: Bool = false,
        isCapsulePresentation: Bool = false
    ) -> CGSize {
        guard usesNotchWingChrome else { return current }
        let prepared: CGSize = {
            if focusCompletedFlush {
                let centerBump = isCapsulePresentation ? 0 : FocusTimerContentSize.completedCenterExtra
                return IslandChrome.preparedFocusCompletedPanelSize(
                    notchWidth: notchWidth + centerBump,
                    notchHeight: notchHeight,
                    isCapsulePresentation: isCapsulePresentation
                )
            }
            return IslandChrome.preparedWingTipPanelSize(
                notchWidth: notchWidth,
                notchHeight: notchHeight,
                wingWidth: wingWidth,
                isCapsulePresentation: isCapsulePresentation
            )
        }()
        return CGSize(
            width: max(current.width, prepared.width),
            height: max(current.height, prepared.height)
        )
    }

    static func shouldForceStickyNoticeExpand(
        isExpanded: Bool,
        keepsExpandedWithoutHover: Bool,
        settingsSessionBlocksIslandTips: Bool,
        pointerOverSettings: Bool,
        expandsDuringSettingsSession: Bool = false
    ) -> Bool {
        LockedInvariants.Notice.shouldForceStickyNoticeExpand(
            isExpanded: isExpanded,
            keepsExpandedWithoutHover: keepsExpandedWithoutHover,
            settingsSessionBlocksIslandTips: settingsSessionBlocksIslandTips,
            pointerOverSettings: pointerOverSettings,
            expandsDuringSettingsSession: expandsDuringSettingsSession
        )
    }

    static func settingsBlocksProgrammaticNoticeExpand(
        sessionActive: Bool,
        livePreview: Bool,
        designSticky: Bool
    ) -> Bool {
        LockedInvariants.Notice.settingsBlocksProgrammaticNoticeExpand(
            sessionActive: sessionActive,
            livePreview: livePreview,
            designSticky: designSticky
        )
    }

    /// 设置窗与展开岛常在屏幕上方重叠：命中设置窗默认要把点击让给它（否则关闭钮/输入被岛吞）。
    /// 但指针已在**已展开面板内**时岛画在设置窗之上，必须让岛收点击，
    /// 否则媒体展开态的播放 / 切歌 / 队列 / 路由钮全部点不到。
    static func shouldPassThroughToSettings(
        pointerOverSettings: Bool,
        pointerOnExpandedPanel: Bool
    ) -> Bool {
        pointerOverSettings && !pointerOnExpandedPanel
    }
}
