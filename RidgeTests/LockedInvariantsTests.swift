import XCTest
@testable import Ridge

/// 钉死 `LockedInvariants`：未授权改锁定文件时，数值漂移会红。
final class LockedInvariantsTests: XCTestCase {
    func test_lockedInvariants_lockIDStable() {
        XCTAssertEqual(LockedInvariants.lockID, "ridge.locked-invariants.v11")
    }

    /// 展开/收起切换动画：用户强制锁定；IslandMotion 必须转发，禁旁路抄数值。
    func test_lockedInvariants_shellMotionLockedTokens() {
        let m = LockedInvariants.ShellMotion.self
        XCTAssertTrue(m.expandAnimationEnabled)
        XCTAssertEqual(m.expandDurationAt1x, 0.45, accuracy: 0.001)
        XCTAssertEqual(m.collapseDurationAt1x, 0.30, accuracy: 0.001)
        XCTAssertEqual(m.expandSpringMass, 1.0, accuracy: 0.001)
        XCTAssertEqual(m.expandSpringStiffness, 100.0, accuracy: 0.001)
        XCTAssertEqual(m.expandSpringDamping, 11.0, accuracy: 0.001)
        XCTAssertEqual(m.expandHeightCurveX1, 0.40, accuracy: 0.001)
        XCTAssertEqual(m.expandHeightCurveY1, 0.0, accuracy: 0.001)
        XCTAssertEqual(m.expandHeightCurveX2, 0.20, accuracy: 0.001)
        XCTAssertEqual(m.expandHeightCurveY2, 1.0, accuracy: 0.001)
        XCTAssertEqual(m.morphDamping, 1.0, accuracy: 0.001)
        XCTAssertEqual(m.contentRevealScale, 1.0, accuracy: 0.001)
        XCTAssertEqual(m.capsuleCollapsedScale, 1.0, accuracy: 0.001)
        XCTAssertEqual(m.notchCollapsedScale, 1.0, accuracy: 0.001)
        XCTAssertTrue(m.heightAxisClampsToEndpoints)
        XCTAssertTrue(m.onlyWidthAxisMayOvershoot)

        XCTAssertEqual(IslandMotion.expandSpringStiffness, m.expandSpringStiffness, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandSpringDamping, m.expandSpringDamping, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandHeightCurveX1, m.expandHeightCurveX1, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.contentRevealScale, m.contentRevealScale, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.morphDamping, m.morphDamping, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.capsuleCollapsedScale, m.capsuleCollapsedScale, accuracy: 0.001)
    }

    func test_lockedInvariants_hoverRetentionFloorAndPads() {
        let notch = CGSize(width: 179, height: 32)
        let floor = LockedInvariants.HoverRetention.expandedRetentionFloor(notch: notch)
        XCTAssertEqual(floor.width, 320, accuracy: 0.5)
        XCTAssertEqual(floor.height, 160, accuracy: 0.5)
        XCTAssertEqual(LockedInvariants.HoverRetention.accidentalShrinkThreshold, 28, accuracy: 0.01)
        XCTAssertEqual(LockedInvariants.HoverRetention.contentScrollHoldGrace, 0.55, accuracy: 0.001)
        XCTAssertEqual(LockedInvariants.HoverRetention.collapsedInteractivePadX, 32, accuracy: 0.01)
        // 展开保展开贴可见轮廓；防抖只靠离开后的时间延迟。
        XCTAssertEqual(LockedInvariants.HoverRetention.retentionPanelPad, 0, accuracy: 0.01)
        XCTAssertEqual(LockedInvariants.HoverRetention.retentionPanelBottomExtra, 0, accuracy: 0.01)
    }

    func test_lockedInvariants_shortWidePickingAlwaysFloors() {
        let notch = CGSize(width: 179, height: 32)
        let picking = CGSize(width: 447, height: 73)
        let resolved = LockedInvariants.HoverRetention.resolvedRetentionPanelSize(
            panel: picking,
            stable: .zero,
            notch: notch,
            isExpanded: true
        )
        let floor = LockedInvariants.HoverRetention.expandedRetentionFloor(notch: notch)
        XCTAssertGreaterThanOrEqual(resolved.height, floor.height - 0.5)
        XCTAssertGreaterThanOrEqual(resolved.width, picking.width - 0.5)
    }

    func test_lockedInvariants_policyForwardsHoverRetention() {
        let notch = CGSize(width: 179, height: 32)
        let panel = CGSize(width: 447, height: 73)
        let a = LockedInvariants.HoverRetention.resolvedRetentionPanelSize(
            panel: panel,
            stable: .zero,
            notch: notch,
            isExpanded: true
        )
        let b = IslandExpandedPanelPolicy.resolvedRetentionPanelSize(
            panel: panel,
            stable: .zero,
            notch: notch,
            isExpanded: true
        )
        XCTAssertEqual(a.width, b.width, accuracy: 0.01)
        XCTAssertEqual(a.height, b.height, accuracy: 0.01)
        XCTAssertEqual(
            IslandExpandedPanelPolicy.accidentalShrinkThreshold,
            LockedInvariants.HoverRetention.accidentalShrinkThreshold,
            accuracy: 0.01
        )
    }

    func test_lockedInvariants_noticeChannelAndTiming() {
        XCTAssertEqual(LockedInvariants.Notice.widgetID, "system.islandNotice")
        XCTAssertEqual(LockedInvariants.Notice.emptyWidgetID, "system.empty")
        XCTAssertEqual(SystemWidgetID.islandNotice, LockedInvariants.Notice.widgetID)
        XCTAssertEqual(SystemWidgetID.empty, LockedInvariants.Notice.emptyWidgetID)
        // 锁定基线 3s 仅作历史记录；实际停留时长由设置页「灵动岛提示时间」决定（默认 2s）。
        XCTAssertEqual(LockedInvariants.Notice.standardDisplayNanoseconds, 3_000_000_000)
        XCTAssertEqual(
            IslandNoticeAutoDismissPolicy.standardNanoseconds,
            UInt64(IslandTipDuration.defaultSeconds) * 1_000_000_000
        )
        XCTAssertEqual(
            LockedInvariants.PriorityGrade.gradeDChannelID,
            LockedInvariants.Notice.widgetID
        )
    }

    func test_lockedInvariants_settingsBlocksOnlyDesignSticky() {
        XCTAssertTrue(
            LockedInvariants.Notice.settingsBlocksProgrammaticNoticeExpand(
                sessionActive: true,
                livePreview: false,
                designSticky: true
            )
        )
        XCTAssertFalse(
            LockedInvariants.Notice.settingsBlocksProgrammaticNoticeExpand(
                sessionActive: true,
                livePreview: false,
                designSticky: false
            )
        )
        XCTAssertEqual(
            IslandExpandedPanelPolicy.settingsBlocksProgrammaticNoticeExpand(
                sessionActive: true,
                livePreview: false,
                designSticky: true
            ),
            LockedInvariants.Notice.settingsBlocksProgrammaticNoticeExpand(
                sessionActive: true,
                livePreview: false,
                designSticky: true
            )
        )
    }

    func test_lockedInvariants_focusNeverStealsByDefault() {
        XCTAssertFalse(LockedInvariants.Focus.shouldActivateAppOnExpand)
        XCTAssertFalse(LockedInvariants.Focus.shouldActivateAppWhenDisablingClickThrough)
        XCTAssertFalse(LockedInvariants.Focus.shouldActivateAppOnPlainIslandMouseDown)
        XCTAssertTrue(LockedInvariants.Focus.shouldMakeKeyOnPlainIslandMouseDown)
        XCTAssertTrue(LockedInvariants.Focus.shouldResignKeyWhenEnablingClickThrough)
        XCTAssertEqual(
            IslandFocusPolicy.shouldActivateAppOnExpand,
            LockedInvariants.Focus.shouldActivateAppOnExpand
        )
    }

    func test_lockedInvariants_chromeTokensMatchIslandChrome() {
        XCTAssertEqual(IslandChrome.contentHorizontal, LockedInvariants.Chrome.contentHorizontal, accuracy: 0.01)
        XCTAssertEqual(IslandChrome.preparedWingWidth, LockedInvariants.Chrome.preparedWingWidth, accuracy: 0.01)
        XCTAssertEqual(
            IslandChrome.preparedPeripheralWingWidth,
            LockedInvariants.Chrome.preparedPeripheralWingWidth,
            accuracy: 0.01
        )
        XCTAssertEqual(
            IslandChrome.notchRightOrbDiameter,
            LockedInvariants.Chrome.notchRightOrbDiameter,
            accuracy: 0.01
        )
        XCTAssertEqual(
            IslandChrome.notchRightOrbAutoDismissNanoseconds,
            LockedInvariants.Chrome.notchRightOrbAutoDismissNanoseconds
        )
        XCTAssertEqual(IslandChrome.dualFlushLeftWingWidth, LockedInvariants.Chrome.dualFlushLeftWingWidth, accuracy: 0.01)
        XCTAssertEqual(IslandChrome.dualFlushNotchUnderlap, LockedInvariants.Chrome.dualFlushNotchUnderlap, accuracy: 0.01)
        let dual = IslandChrome.insets(for: .dualFlush, notchHeight: 32)
        XCTAssertEqual(dual.top, LockedInvariants.Chrome.dualFlushInsetTop, accuracy: 0.01)
        XCTAssertEqual(dual.bottom, LockedInvariants.Chrome.dualFlushInsetBottom, accuracy: 0.01)
        XCTAssertEqual(dual.horizontal, LockedInvariants.Chrome.dualFlushInsetHorizontal, accuracy: 0.01)
    }

    func test_lockedInvariants_copiedNoticeContracts() {
        XCTAssertTrue(LockedInvariants.CopiedNotice.isCopiedTipID("copy.text.uuid"))
        XCTAssertFalse(LockedInvariants.CopiedNotice.isCopiedTipID("ram-1"))
        XCTAssertEqual(LockedInvariants.CopiedNotice.dedupInterval, 2.0, accuracy: 0.01)
        XCTAssertTrue(LockedInvariants.CopiedNotice.mustDeliverDespiteDesignSticky)
        XCTAssertFalse(LockedInvariants.CopiedNotice.holdsWhileHovering)
        XCTAssertTrue(LockedInvariants.CopiedNotice.dualFlushForbidsGeometryReader)
        XCTAssertEqual(LockedInvariants.CopiedNotice.widgetID, "builtin.copiedNotice")
    }

    func test_lockedInvariants_mediaBlocksExpandDuringFocusPicking() {
        XCTAssertTrue(
            LockedInvariants.Media.shouldBlockMediaExpand(
                focusIsPicking: true,
                activePageIsFocusTimer: true
            )
        )
        XCTAssertFalse(
            LockedInvariants.Media.shouldBlockMediaExpand(
                focusIsPicking: false,
                activePageIsFocusTimer: true
            )
        )
        XCTAssertFalse(LockedInvariants.Media.shouldOpenMediaOnTrailingFocusWing())
        XCTAssertFalse(LockedInvariants.Media.expandedPanelIsResident)
        XCTAssertTrue(
            MediaFocusPickingGate.shouldBlockMediaExpand(
                focusPhase: .picking,
                activePageID: LockedInvariants.Media.focusTimerWidgetID
            )
        )
    }

    func test_lockedInvariants_focusTimerCompletedKeepAndMeetingJoin() {
        XCTAssertTrue(LockedInvariants.FocusTimer.keepsExpandedWithoutHover(phaseIsCompleted: true))
        XCTAssertFalse(LockedInvariants.FocusTimer.keepsExpandedWithoutHover(phaseIsCompleted: false))
        XCTAssertTrue(LockedInvariants.FocusTimer.completedPanelHeightEqualsNotch)
        XCTAssertTrue(LockedInvariants.FocusTimer.countUpButtonEntireCapsuleIsHitTarget)

        XCTAssertTrue(
            LockedInvariants.Meeting.shouldRejectRepublish(
                meetingID: "m1",
                dismissedAfterJoinID: "m1"
            )
        )
        XCTAssertFalse(
            LockedInvariants.Meeting.shouldRejectRepublish(
                meetingID: "m1",
                dismissedAfterJoinID: "m2"
            )
        )
        XCTAssertTrue(
            LockedInvariants.Meeting.isLikelyCalendarEventPage(
                host: "calendar.google.com",
                path: "/event",
                absolute: "https://calendar.google.com/event"
            )
        )
        XCTAssertFalse(
            LockedInvariants.Meeting.isLikelyCalendarEventPage(
                host: "zoom.us",
                path: "/j/123",
                absolute: "https://zoom.us/j/123"
            )
        )
        XCTAssertTrue(
            MeetingLinkDetector.isLikelyCalendarEventPage(
                URL(string: "https://outlook.office.com/calendar/item/1")!
            )
        )
    }

    func test_lockedInvariants_layoutMatrixMatchesSlotPolicy() {
        var slots = IslandNoticeSlots()
        slots.mediaResident = true
        slots.focusResident = true
        let a = LockedInvariants.LayoutMatrix.resolvedLayout(slots)
        let b = IslandNoticeSlotPolicy.resolvedLayout(slots)
        XCTAssertEqual(a, b)
        if case .dual(let left, let right) = a {
            XCTAssertEqual(left, .focus)
            XCTAssertEqual(right, .media)
        } else {
            XCTFail("期望左计时右音乐")
        }

        slots = IslandNoticeSlots()
        slots.downloadResident = true
        slots.focusResident = true
        let down = LockedInvariants.LayoutMatrix.resolvedLayout(slots)
        XCTAssertEqual(down, IslandNoticeSlotPolicy.resolvedLayout(slots))
        if case .dual(let left, let right) = down {
            XCTAssertEqual(left, .download)
            XCTAssertEqual(right, .focus)
        } else {
            XCTFail("期望左下载右计时")
        }
    }

    @MainActor
    func test_lockedInvariants_previewContracts() {
        XCTAssertTrue(LockedInvariants.Preview.tipPreviewHugsContent)
        XCTAssertTrue(LockedInvariants.Preview.forbidDisabledModifier)
        XCTAssertTrue(LockedInvariants.Preview.tipOutlineIsPanel)
        XCTAssertEqual(SettingsIslandPreviewWidth.library, LockedInvariants.Preview.libraryWidth, accuracy: 0.01)
        XCTAssertEqual(SettingsIslandPreviewWidth.tipBarHeight, LockedInvariants.Preview.tipBarHeight, accuracy: 0.01)
        let hugs = WidgetSamplePreview.tipPreviewHugsContent
        XCTAssertEqual(hugs, LockedInvariants.Preview.tipPreviewHugsContent)
        XCTAssertTrue(LockedInvariants.Preview.outlineIsCircle(widgetID: LockedInvariants.CopiedNotice.widgetID))
        XCTAssertFalse(LockedInvariants.Preview.outlineIsCircle(widgetID: "builtin.meeting"))
        XCTAssertEqual(
            IslandExpandedPanelPolicy.postDownloadOpenHoverSuppress,
            LockedInvariants.Download.postOpenHoverSuppress,
            accuracy: 0.01
        )
    }

    // MARK: - Capsule / MultiDisplay（授权扩分区；Policy 必须只转发）

    func test_lockedInvariants_capsuleIdleContracts() {
        XCTAssertEqual(LockedInvariants.Capsule.topGap, 4, accuracy: 0.01)
        // 中缝按用户要求扩大二倍（2 → 4）。
        XCTAssertEqual(LockedInvariants.Capsule.dualWingCenterGap, 4, accuracy: 0.01)
        XCTAssertEqual(LockedInvariants.Capsule.syntheticNotchWidth, 200, accuracy: 0.01)
        XCTAssertEqual(LockedInvariants.Capsule.syntheticNotchHeight, 36, accuracy: 0.01)
        XCTAssertEqual(
            LockedInvariants.Capsule.dualFlushCenterWidth(
                isCapsulePresentation: true,
                hardwareOrSyntheticNotchWidth: 200,
                rightIsOrb: false
            ),
            4,
            accuracy: 0.01
        )
        // 外接 + 右圆岛：禁止再走假刘海 200。
        XCTAssertEqual(
            LockedInvariants.Capsule.dualFlushCenterWidth(
                isCapsulePresentation: true,
                hardwareOrSyntheticNotchWidth: 200,
                rightIsOrb: true
            ),
            4,
            accuracy: 0.01
        )
        XCTAssertEqual(
            LockedInvariants.Capsule.dualFlushCenterWidth(
                isCapsulePresentation: false,
                hardwareOrSyntheticNotchWidth: 179,
                rightIsOrb: false
            ),
            179,
            accuracy: 0.01
        )
        XCTAssertEqual(
            LockedInvariants.Capsule.dualFlushCenterWidth(
                isCapsulePresentation: false,
                hardwareOrSyntheticNotchWidth: 179,
                rightIsOrb: true
            ),
            179,
            accuracy: 0.01
        )
        XCTAssertEqual(LockedInvariants.Chrome.dualFlushNotchUnderlap, 16, accuracy: 0.01)
        XCTAssertTrue(LockedInvariants.Capsule.isActive(hasHardwareNotch: false))
        XCTAssertFalse(LockedInvariants.Capsule.isActive(hasHardwareNotch: true))
        XCTAssertTrue(
            LockedInvariants.Capsule.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: false
            )
        )
        XCTAssertFalse(
            LockedInvariants.Capsule.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: true,
                hasNotice: false,
                hasCompactResident: false
            )
        )
        XCTAssertFalse(
            LockedInvariants.Capsule.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: true
            )
        )
        // 有刘海屏空闲同样藏空黑岛（禁止叠假刘海）。
        XCTAssertTrue(
            LockedInvariants.Capsule.shouldHideIdleVisual(
                isCapsule: false,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: false
            )
        )
        XCTAssertTrue(
            LockedInvariants.MultiDisplay.shouldInitiallyHideCapsuleIdle(
                isCapsule: false,
                hasNotice: false,
                hasCompactResident: false
            )
        )
        XCTAssertTrue(
            LockedInvariants.Capsule.effectiveExpandedForIdleHide(
                isExpanded: true,
                hasNotice: false,
                hasCompactResident: false,
                pointerOverIsland: false,
                settingsLivePreview: false
            )
        )
        // 转发一致。
        XCTAssertEqual(
            IslandCapsulePresentation.topGap,
            LockedInvariants.Capsule.topGap,
            accuracy: 0.01
        )
        XCTAssertEqual(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: false
            ),
            LockedInvariants.Capsule.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: false
            )
        )
    }

    func test_lockedInvariants_multiDisplayContracts() {
        XCTAssertTrue(LockedInvariants.MultiDisplay.displaySelectionAppliesSynchronously)
        XCTAssertEqual(LockedInvariants.MultiDisplay.minimumSelectedDisplayCount, 1)

        XCTAssertTrue(
            LockedInvariants.MultiDisplay.isSharedAcrossDisplaysExpandReason("islandNotice")
        )
        XCTAssertTrue(
            LockedInvariants.MultiDisplay.isSharedAcrossDisplaysExpandReason("noticeSticky:meeting")
        )
        XCTAssertFalse(
            LockedInvariants.MultiDisplay.isSharedAcrossDisplaysExpandReason("liveOpen:builtin.media")
        )
        XCTAssertTrue(
            LockedInvariants.MultiDisplay.isPerDisplayExpandReason("hover")
        )
        XCTAssertFalse(
            LockedInvariants.MultiDisplay.isPerDisplayExpandReason("islandNotice")
        )

        XCTAssertTrue(
            LockedInvariants.MultiDisplay.shouldCollapseExpandedOverlayMissingPointer(
                isExpanded: true,
                pointerInRetention: false,
                keepsExpandedWithoutHover: false
            )
        )
        XCTAssertFalse(
            LockedInvariants.MultiDisplay.shouldWriteCompactSizeToSharedViewModel(
                overlayIsExpanded: false,
                anySharedExpanded: true
            )
        )
        XCTAssertFalse(
            LockedInvariants.MultiDisplay.shouldInitiallyHideCapsuleIdle(
                isCapsule: true,
                hasNotice: false,
                hasCompactResident: true
            )
        )
        XCTAssertFalse(
            LockedInvariants.MultiDisplay.shouldReconcileSelectedDisplays(
                onRelayoutReason: "displaySelection"
            )
        )
        XCTAssertTrue(
            LockedInvariants.MultiDisplay.shouldReconcileSelectedDisplays(
                onRelayoutReason: "screenParams"
            )
        )
        XCTAssertFalse(
            LockedInvariants.MultiDisplay.shouldRefreshExistingOverlayRoot(
                reason: "displaySelection",
                geometryChanged: false
            )
        )
        XCTAssertTrue(
            LockedInvariants.MultiDisplay.selectionSetsEqual([1, 3], [3, 1])
        )
        XCTAssertTrue(
            LockedInvariants.MultiDisplay.shouldInheritExpandedOnNewOverlay(
                hasNotice: true,
                anySiblingExpanded: true
            )
        )
        XCTAssertEqual(
            LockedInvariants.MultiDisplay.selectionAfterToggle(
                displayID: 1,
                current: [1],
                connected: [1, 3]
            ),
            [1]
        )
        XCTAssertEqual(
            LockedInvariants.MultiDisplay.reconcileSelection(current: [3, 1], online: [1, 3]),
            .unchanged
        )
        XCTAssertEqual(
            LockedInvariants.MultiDisplay.reconcileSelection(current: [9], online: [1, 3]),
            .fallbackAllOnline([1, 3])
        )
    }

    func test_lockedInvariants_policyForwardsMultiDisplay() {
        XCTAssertEqual(
            IslandDisplayPolicy.displaySelectionAppliesSynchronously,
            LockedInvariants.MultiDisplay.displaySelectionAppliesSynchronously
        )
        XCTAssertEqual(
            IslandDisplayPolicy.isSharedAcrossDisplaysExpandReason("islandNotice"),
            LockedInvariants.MultiDisplay.isSharedAcrossDisplaysExpandReason("islandNotice")
        )
        XCTAssertEqual(
            IslandDisplayPolicy.isPerDisplayExpandReason("liveOpen:builtin.media"),
            LockedInvariants.MultiDisplay.isPerDisplayExpandReason("liveOpen:builtin.media")
        )
        XCTAssertEqual(
            IslandDisplayPolicy.shouldReconcileSelectedDisplays(onRelayoutReason: "displaySelection"),
            LockedInvariants.MultiDisplay.shouldReconcileSelectedDisplays(
                onRelayoutReason: "displaySelection"
            )
        )
        XCTAssertEqual(
            IslandDisplayPolicy.shouldWriteCompactSizeToSharedViewModel(
                overlayIsExpanded: false,
                anySharedExpanded: true
            ),
            LockedInvariants.MultiDisplay.shouldWriteCompactSizeToSharedViewModel(
                overlayIsExpanded: false,
                anySharedExpanded: true
            )
        )
        XCTAssertEqual(
            IslandDisplayPolicy.selectionAfterToggle(
                displayID: 3,
                current: [1, 3],
                connected: [1, 3]
            ),
            LockedInvariants.MultiDisplay.selectionAfterToggle(
                displayID: 3,
                current: [1, 3],
                connected: [1, 3]
            )
        )
        XCTAssertEqual(
            IslandDisplayPolicy.reconcileSelection(current: [1, 9], online: [1, 3]),
            LockedInvariants.MultiDisplay.reconcileSelection(current: [1, 9], online: [1, 3])
        )
        XCTAssertEqual(
            IslandCapsulePresentation.isActive(hasHardwareNotch: false),
            LockedInvariants.Capsule.isActive(hasHardwareNotch: false)
        )
    }
}
