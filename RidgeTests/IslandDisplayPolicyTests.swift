import XCTest
@testable import Ridge

final class IslandDisplayPolicyTests: XCTestCase {
    func test_sanitizedSelection_dedupesAndDropsDisconnected() {
        let connected: [CGDirectDisplayID] = [1, 2, 3]
        XCTAssertEqual(
            IslandDisplayPolicy.sanitizedSelection([2, 2, 9, 1], connected: connected),
            [2, 1]
        )
        XCTAssertEqual(
            IslandDisplayPolicy.sanitizedSelection([], connected: connected),
            []
        )
        XCTAssertEqual(
            IslandDisplayPolicy.sanitizedSelection([9, 8], connected: connected),
            []
        )
    }

    func test_onlineDisplayIDs_atLeastNSScreenCount() {
        let online = IslandDisplayPolicy.onlineDisplayIDs()
        XCTAssertFalse(online.isEmpty)
        XCTAssertGreaterThanOrEqual(online.count, NSScreen.screens.count)
    }

    func test_defaultSelectedDisplayIDs_isAllOnline() {
        XCTAssertEqual(
            IslandDisplayPolicy.defaultSelectedDisplayIDs(),
            IslandDisplayPolicy.onlineDisplayIDs()
        )
    }

    func test_connectedScreens_listsOnlinePhysicalDisplays() {
        let infos = IslandDisplayPolicy.connectedScreens()
        let online = Set(IslandDisplayPolicy.onlineDisplayIDs())
        XCTAssertEqual(infos.count, online.count)
        for info in infos {
            XCTAssertTrue(online.contains(info.displayID))
            XCTAssertFalse(info.name.isEmpty)
        }
    }

    func test_resolveTargets_emptySelectionMeansNoIsland() {
        let targets = IslandDisplayPolicy.resolveTargets(selectedIDs: [])
        XCTAssertTrue(targets.isEmpty)
    }

    /// 勾选契约：开/关是瞬时集合变更；取消最后一块无效（设置页须同步挂窗，见 applySelectedDisplays）。
    func test_displaySelection_toggleKeepsAtLeastOne() {
        let connected: [CGDirectDisplayID] = [1, 2, 3]
        XCTAssertEqual(
            IslandDisplayPolicy.selectionAfterToggle(
                displayID: 2,
                current: [1, 2],
                connected: connected
            ),
            [1]
        )
        XCTAssertEqual(
            IslandDisplayPolicy.selectionAfterToggle(
                displayID: 1,
                current: [1],
                connected: connected
            ),
            [1]
        )
        XCTAssertEqual(
            IslandDisplayPolicy.selectionAfterToggle(
                displayID: 3,
                current: [1],
                connected: connected
            ),
            [1, 3]
        )
    }

    /// 连点开关最终集合正确；中间态不得「至少一块」被误清。
    func test_multiDisplay_rapidToggleSequenceEndsCorrect() {
        let connected: [CGDirectDisplayID] = [1, 3]
        var current: [CGDirectDisplayID] = [1, 3]
        current = IslandDisplayPolicy.selectionAfterToggle(
            displayID: 3, current: current, connected: connected
        )
        XCTAssertEqual(current, [1])
        current = IslandDisplayPolicy.selectionAfterToggle(
            displayID: 3, current: current, connected: connected
        )
        XCTAssertEqual(current, [1, 3])
        current = IslandDisplayPolicy.selectionAfterToggle(
            displayID: 1, current: current, connected: connected
        )
        XCTAssertEqual(current, [3])
        current = IslandDisplayPolicy.selectionAfterToggle(
            displayID: 1, current: current, connected: connected
        )
        XCTAssertEqual(current, [3, 1])
        // 取消最后一块无效。
        current = IslandDisplayPolicy.selectionAfterToggle(
            displayID: 3, current: [3], connected: connected
        )
        XCTAssertEqual(current, [3])
    }

    /// 勾选必须同步挂窗，禁止再靠 Combine `$selectedDisplayIDs` 排队。
    func test_multiDisplay_displaySelectionAppliesSynchronously() {
        XCTAssertTrue(IslandDisplayPolicy.displaySelectionAppliesSynchronously)
    }

    /// displaySelection 路径禁止 reconcile，避免回写连环建拆。
    func test_multiDisplay_displaySelectionSkipsReconcile() {
        XCTAssertFalse(
            IslandDisplayPolicy.shouldReconcileSelectedDisplays(onRelayoutReason: "displaySelection")
        )
        XCTAssertTrue(
            IslandDisplayPolicy.shouldReconcileSelectedDisplays(onRelayoutReason: "start")
        )
        XCTAssertTrue(
            IslandDisplayPolicy.shouldReconcileSelectedDisplays(onRelayoutReason: "screenParams")
        )
    }

    /// 勾选且几何未变：跳过 refreshRoot；屏参变更仍刷新。
    func test_multiDisplay_skipRefreshRootWhenSelectionOnly() {
        XCTAssertFalse(
            IslandDisplayPolicy.shouldRefreshExistingOverlayRoot(
                reason: "displaySelection",
                geometryChanged: false
            )
        )
        XCTAssertTrue(
            IslandDisplayPolicy.shouldRefreshExistingOverlayRoot(
                reason: "displaySelection",
                geometryChanged: true
            )
        )
        XCTAssertTrue(
            IslandDisplayPolicy.shouldRefreshExistingOverlayRoot(
                reason: "screenParams",
                geometryChanged: false
            )
        )
    }

    /// 顺序不同视为同一勾选；reconcile 不得因此写回。
    func test_multiDisplay_selectionSetsEqualIgnoresOrder() {
        XCTAssertTrue(
            IslandDisplayPolicy.selectionSetsEqual([1, 3], [3, 1])
        )
        XCTAssertFalse(
            IslandDisplayPolicy.selectionSetsEqual([1], [1, 3])
        )
        XCTAssertEqual(
            IslandDisplayPolicy.reconcileSelection(current: [3, 1], online: [1, 3]),
            .unchanged
        )
    }

    /// 拔插：丢掉断开；全空回退全选。
    func test_multiDisplay_reconcileDropsDisconnectedAndFallbackAll() {
        XCTAssertEqual(
            IslandDisplayPolicy.reconcileSelection(current: [1, 9], online: [1, 3]),
            .replace([1])
        )
        XCTAssertEqual(
            IslandDisplayPolicy.reconcileSelection(current: [9, 8], online: [1, 3]),
            .fallbackAllOnline([1, 3])
        )
        XCTAssertEqual(
            IslandDisplayPolicy.reconcileSelection(current: [1, 3], online: [1, 3]),
            .unchanged
        )
    }

    /// tip 共享时新屏继承展开；无 tip / 兄弟未展则不继承。
    func test_multiDisplay_inheritExpandedOnlyForSharedNotice() {
        XCTAssertTrue(
            IslandDisplayPolicy.shouldInheritExpandedOnNewOverlay(
                hasNotice: true,
                anySiblingExpanded: true
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldInheritExpandedOnNewOverlay(
                hasNotice: true,
                anySiblingExpanded: false
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldInheritExpandedOnNewOverlay(
                hasNotice: false,
                anySiblingExpanded: true
            )
        )
    }

    /// 多屏：默认任何展开按屏独立；仅 tip（islandNotice / noticeSticky）共享。
    func test_multiDisplay_perDisplayExpandReasons() {
        // 按屏：悬停 / 媒体 / liveOpen（曾误共享导致外接跟着展）/ 货架 / 设置 / 终局。
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("hover"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("compactHover"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("compactTap"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("mediaAlreadyOpen:compactHover"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("liveOpen:builtin.media"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("shelfDrop"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("settingsPreview"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("focusCompletedSticky"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("focusTimerComplete"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("widgetEnable"))
        XCTAssertTrue(IslandDisplayPolicy.isPerDisplayExpandReason("expandAlready:liveOpen:builtin.media"))

        // 共享：仅 tip。
        XCTAssertTrue(IslandDisplayPolicy.isSharedAcrossDisplaysExpandReason("islandNotice"))
        XCTAssertTrue(IslandDisplayPolicy.isSharedAcrossDisplaysExpandReason("islandNoticeReplace"))
        XCTAssertTrue(IslandDisplayPolicy.isSharedAcrossDisplaysExpandReason("noticeSticky:meeting"))
        XCTAssertFalse(IslandDisplayPolicy.isPerDisplayExpandReason("islandNotice"))
        XCTAssertFalse(IslandDisplayPolicy.isPerDisplayExpandReason("noticeSticky:meeting"))
        XCTAssertFalse(IslandDisplayPolicy.isSharedAcrossDisplaysExpandReason("liveOpen:builtin.media"))
        XCTAssertFalse(IslandDisplayPolicy.isSharedAcrossDisplaysExpandReason("hover"))
    }

    /// 新建浮层：空闲才初始藏黑条（胶囊与有刘海屏一律）；tip / 待命时禁止 alpha=0 起步。
    func test_multiDisplay_capsuleInitialHideRespectsResidentContent() {
        XCTAssertTrue(
            IslandDisplayPolicy.shouldInitiallyHideCapsuleIdle(
                isCapsule: true,
                hasNotice: false,
                hasCompactResident: false
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldInitiallyHideCapsuleIdle(
                isCapsule: true,
                hasNotice: true,
                hasCompactResident: false
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldInitiallyHideCapsuleIdle(
                isCapsule: true,
                hasNotice: false,
                hasCompactResident: true
            )
        )
        XCTAssertTrue(
            IslandDisplayPolicy.shouldInitiallyHideCapsuleIdle(
                isCapsule: false,
                hasNotice: false,
                hasCompactResident: false
            )
        )
    }

    /// 它屏展开时，本屏待命不得改写共享 panelSize（否则媒体展开被压回刘海）。
    func test_multiDisplay_collapsedScreenMustNotOverwriteSharedPanelSize() {
        XCTAssertTrue(
            IslandDisplayPolicy.shouldWriteCompactSizeToSharedViewModel(
                overlayIsExpanded: false,
                anySharedExpanded: false
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldWriteCompactSizeToSharedViewModel(
                overlayIsExpanded: false,
                anySharedExpanded: true
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldWriteCompactSizeToSharedViewModel(
                overlayIsExpanded: true,
                anySharedExpanded: true
            )
        )
    }

    /// 外接在内置上方：指针切到它屏后，离开的展开屏应收起。
    func test_multiDisplay_collapseExpandedOverlayMissingPointer() {
        XCTAssertTrue(
            IslandDisplayPolicy.shouldCollapseExpandedOverlayMissingPointer(
                isExpanded: true,
                pointerInRetention: false,
                keepsExpandedWithoutHover: false
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldCollapseExpandedOverlayMissingPointer(
                isExpanded: true,
                pointerInRetention: true,
                keepsExpandedWithoutHover: false
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldCollapseExpandedOverlayMissingPointer(
                isExpanded: false,
                pointerInRetention: false,
                keepsExpandedWithoutHover: false
            )
        )
        XCTAssertFalse(
            IslandDisplayPolicy.shouldCollapseExpandedOverlayMissingPointer(
                isExpanded: true,
                pointerInRetention: false,
                keepsExpandedWithoutHover: true
            )
        )
    }

    func test_resolveTargets_multiSelectDedupesMirroredLogicalScreens() {
        let infos = IslandDisplayPolicy.connectedScreens()
        guard !infos.isEmpty else {
            XCTAssertTrue(true)
            return
        }
        let ids = infos.map(\.displayID)
        let targets = IslandDisplayPolicy.resolveTargets(selectedIDs: ids)
        XCTAssertFalse(targets.isEmpty)
        XCTAssertLessThanOrEqual(targets.count, infos.count)
        XCTAssertEqual(Set(targets.map { $0.1.screenID }).count, targets.count)
        // 无刘海目标必须是胶囊几何。
        for (_, geometry) in targets {
            if geometry.hasNotch {
                XCTAssertFalse(geometry.isCapsulePresentation)
            } else {
                XCTAssertTrue(geometry.isCapsulePresentation)
            }
        }
    }

    func test_hasHardwareNotchAPI_matchesResolver() {
        for screen in NSScreen.screens {
            let viaAPI = NotchGeometryResolver.hasHardwareNotch(screen: screen)
            let viaResolve = NotchGeometryResolver.resolve(screen: screen) != nil
            XCTAssertEqual(viaAPI, viaResolve)
        }
    }
}
