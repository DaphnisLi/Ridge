import SwiftUI
import XCTest
@testable import Ridge

/// 对齐 `docs/REGRESSION_CATALOG.md` 中 `recurring: true` 项的自动化锚点。
/// 用例名含 catalog `id`，改 Island / 控制台 / 预览后必须先跑本 target。
final class RegressionCatalogTests: XCTestCase {

    // MARK: - island-hover-retention

    func test_islandHoverRetention_lowerHalfOfLargePanelStaysInRetention() {
        let notch = CGRect(x: 400, y: 900, width: 180, height: 32)
        let panel = CGRect(x: 200, y: 700, width: 660, height: 300)
        XCTAssertTrue(
            IslandExpandedPanelPolicy.retentionContainsMidLowerPoint(
                notchFrame: notch,
                panelFrame: panel,
                expanded: true
            ),
            "大岛下半截必须仍在保展开区"
        )
        let frame = IslandExpandedPanelPolicy.retentionFrame(
            notchFrame: notch,
            panelFrame: panel,
            expanded: true
        )
        let midLower = CGPoint(x: panel.midX, y: panel.minY + 40)
        XCTAssertTrue(frame.contains(midLower), "大岛下半截必须仍在保展开区")
    }

    /// Preference 未到 / 误报刘海尺寸时：保展开须抬到下限，中下点仍命中（「移动一半就收」）。
    func test_islandHoverRetention_expandedFloorKeepsMidLowerWhenPanelStillNotchSized() {
        let notchSize = CGSize(width: 179, height: 32)
        let notchFrame = CGRect(x: 400, y: 968, width: notchSize.width, height: notchSize.height)
        let compactPanel = CGSize(width: notchSize.width, height: notchSize.height)

        XCTAssertTrue(
            IslandExpandedPanelPolicy.isCollapsedSizedWhileExpanded(
                panel: compactPanel,
                notch: notchSize,
                isExpanded: true
            )
        )

        let resolved = IslandExpandedPanelPolicy.resolvedRetentionPanelSize(
            panel: compactPanel,
            stable: .zero,
            notch: notchSize,
            isExpanded: true
        )
        let floor = IslandExpandedPanelPolicy.expandedRetentionFloor(notch: notchSize)
        XCTAssertGreaterThanOrEqual(resolved.height, floor.height)
        XCTAssertGreaterThanOrEqual(resolved.width, floor.width)
        XCTAssertGreaterThan(
            resolved.height,
            notchSize.height + 80,
            "展开保展开高须明显高于刘海，否则下移一半必出热区"
        )

        // 贴顶大面板框（与 NotchGeometry.centeredTopFrame 同构）。
        let screenMaxY: CGFloat = 1000
        let panelFrame = CGRect(
            x: notchFrame.midX - resolved.width / 2,
            y: screenMaxY - resolved.height,
            width: resolved.width,
            height: resolved.height
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.retentionContainsMidLowerPoint(
                notchFrame: notchFrame,
                panelFrame: panelFrame,
                expanded: true
            ),
            "抬高后的保展开框中下点必须命中"
        )
    }

    /// 选时宽矮 + lastStable=0：保展开高必须抬到 floor（日志 panelH=73 立刻「离开保展开区」）。
    func test_islandHoverRetention_shortWidePickingFloorsWhenStableZero() {
        let notchSize = CGSize(width: 179, height: 32)
        let notchFrame = CGRect(x: 400, y: 968, width: notchSize.width, height: notchSize.height)
        let picking = CGSize(width: 447, height: 73)

        XCTAssertTrue(
            IslandExpandedPanelPolicy.isTransientShortPanel(picking, notch: notchSize),
            "选时高度落在短条阈值内，不得写入 lastStable"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.isCollapsedSizedWhileExpanded(
                panel: picking,
                notch: notchSize,
                isExpanded: true
            ),
            "宽选时不是「双轴接近刘海」；旧逻辑因此跳过 floor"
        )

        let resolved = IslandExpandedPanelPolicy.resolvedRetentionPanelSize(
            panel: picking,
            stable: .zero,
            notch: notchSize,
            isExpanded: true
        )
        let floor = IslandExpandedPanelPolicy.expandedRetentionFloor(notch: notchSize)
        XCTAssertGreaterThanOrEqual(resolved.width, picking.width - 0.5)
        XCTAssertGreaterThanOrEqual(
            resolved.height,
            floor.height - 0.5,
            "stable=0 时选时保展开高必须 ≥ floor，否则下移一半必收"
        )

        let screenMaxY: CGFloat = 1000
        let retentionPanel = CGRect(
            x: notchFrame.midX - resolved.width / 2,
            y: screenMaxY - resolved.height,
            width: resolved.width,
            height: resolved.height
        )
        let visiblePicking = CGRect(
            x: notchFrame.midX - picking.width / 2,
            y: screenMaxY - picking.height,
            width: picking.width,
            height: picking.height
        )
        let midLowerVisible = CGPoint(
            x: visiblePicking.midX,
            y: visiblePicking.minY + visiblePicking.height * 0.25
        )
        let frame = IslandExpandedPanelPolicy.retentionFrame(
            notchFrame: notchFrame,
            panelFrame: retentionPanel,
            expanded: true
        )
        XCTAssertTrue(frame.contains(midLowerVisible), "选时可见区中下点须在抬高后的保展开内")
    }

    /// 已有稳定大面板后 Preference 误报矮框：保展开仍用大面板，中下点命中。
    func test_islandHoverRetention_stablePanelWinsOverShortPreferenceReport() {
        let notchSize = CGSize(width: 179, height: 32)
        let notchFrame = CGRect(x: 400, y: 968, width: notchSize.width, height: notchSize.height)
        let stable = CGSize(width: 660, height: 300)
        let poisoned = CGSize(width: 458, height: 80)

        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldPreferStableRetention(
                panel: poisoned,
                stable: stable,
                notch: notchSize,
                isExpanded: true
            )
        )
        let resolved = IslandExpandedPanelPolicy.resolvedRetentionPanelSize(
            panel: poisoned,
            stable: stable,
            notch: notchSize,
            isExpanded: true
        )
        XCTAssertEqual(resolved.width, stable.width, accuracy: 0.5)
        XCTAssertEqual(resolved.height, stable.height, accuracy: 0.5)

        let screenMaxY: CGFloat = 1000
        let panelFrame = CGRect(
            x: notchFrame.midX - resolved.width / 2,
            y: screenMaxY - resolved.height,
            width: resolved.width,
            height: resolved.height
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.retentionContainsMidLowerPoint(
                notchFrame: notchFrame,
                panelFrame: panelFrame,
                expanded: true
            )
        )
    }

    /// ViewModel 状态机：展开后 Preference 仍报刘海 → retentionPanelSize 不得停在刘海高。
    @MainActor
    func test_islandHoverRetention_viewModelRetentionFloorsWhilePreferencePending() {
        let vm = IslandViewModel()
        vm.notchWidth = 179
        vm.notchHeight = 32
        vm.maxExpandedWidth = 2000
        vm.panelSize = CGSize(width: 179, height: 32)

        vm.expand()
        XCTAssertTrue(vm.isExpanded)

        // 模拟 Preference 尚未抬高：仍接近刘海。
        let retention = vm.retentionPanelSize(notchWidth: 179, notchHeight: 32)
        XCTAssertGreaterThan(
            retention.height,
            32 + 80,
            "展开后 Preference 未到时保展开高不得停在刘海"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.isCollapsedSizedWhileExpanded(
                panel: retention,
                notch: CGSize(width: 179, height: 32),
                isExpanded: true
            ),
            "retention 尺寸不得再被判定为展开态异常矮框"
        )
    }

    /// ViewModel：写入大面板后再误报矮框，retention 仍用稳定大尺寸。
    @MainActor
    func test_islandHoverRetention_viewModelKeepsStableAfterPoisonedShrink() {
        let vm = IslandViewModel()
        vm.notchWidth = 179
        vm.notchHeight = 32
        vm.maxExpandedWidth = 2000
        vm.expand()
        vm.applyMeasuredPanelSize(CGSize(width: 660, height: 300))
        XCTAssertEqual(vm.panelSize.height, 300, accuracy: 0.5)

        // 关闭缩小窗口后 Preference 误报矮框须被拒绝或 retention 仍用稳定值。
        vm.allowPanelShrink(for: -1, reason: "testCloseShrinkWindow")
        vm.applyMeasuredPanelSize(CGSize(width: 179, height: 32))
        // 误缩应被拒绝，panel 仍 300；即便写入成功 retention 也须稳定。
        let retention = vm.retentionPanelSize(notchWidth: 179, notchHeight: 32)
        XCTAssertGreaterThanOrEqual(retention.height, 200)
        XCTAssertGreaterThanOrEqual(vm.panelSize.height, 200)
    }

    /// 收起态普通移入：仅刘海可悬停展开；播放/番茄翼与控制台下方大区不算。
    func test_islandHoverExpand_collapsedOnlyNotchCountsWithoutFileDrag() {
        let notch = CGRect(x: 411, y: 968, width: 180, height: 32)
        let compact = CGRect(x: 311, y: 968, width: 380, height: 32)
        let frame = IslandExpandedPanelPolicy.retentionFrame(
            notchFrame: notch,
            panelFrame: compact,
            expanded: false
        )
        let leftWing = CGPoint(x: compact.minX + 12, y: compact.midY)
        let belowNotch = CGPoint(x: notch.midX, y: notch.minY - 40)
        let inNotch = CGPoint(x: notch.midX, y: notch.midY)

        XCTAssertFalse(frame.contains(leftWing), "非拖文件时翼外不得悬停展开")
        XCTAssertFalse(frame.contains(belowNotch), "非拖文件时刘海下方大区不得识别")
        XCTAssertTrue(frame.contains(inNotch), "移入刘海须识别")

        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForPointer(
                mouse: belowNotch,
                notchFrame: notch,
                isFileDrag: false,
                fileDragApproachContainsMouse: true
            ),
            "即使落在接近区，非拖文件也不得展开"
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForPointer(
                mouse: inNotch,
                notchFrame: notch,
                isFileDrag: false,
                fileDragApproachContainsMouse: false
            )
        )
    }

    /// 拖文件：宽≈刘海、高≥3 倍刘海；不得用整块控制台；普通移入仍只用刘海。
    func test_islandHoverExpand_fileDragApproachZoneOnlyWhenDraggingFiles() {
        let notch = CGRect(x: 411, y: 968, width: 180, height: 32)
        let approach = IslandExpandedPanelPolicy.fileDragApproachFrame(notchFrame: notch)
        let bottomExtra = IslandExpandedPanelPolicy.fileDragApproachBottomOutset(
            notchHeight: notch.height
        )
        let midApproach = CGPoint(x: notch.midX, y: notch.minY - bottomExtra / 2)
        let nearBottomOfApproach = CGPoint(x: notch.midX, y: approach.minY + 4)
        let farBelow = CGPoint(x: notch.midX, y: approach.minY - 40)
        let farSide = CGPoint(x: notch.minX - 40, y: notch.midY)

        XCTAssertEqual(approach.width, notch.width, accuracy: 0.5, "拖文件接近区宽度须跟刘海")
        XCTAssertEqual(
            approach.height,
            notch.height * IslandExpandedPanelPolicy.fileDragApproachMinHeightInNotches,
            accuracy: 0.5,
            "拖文件接近区高度须至少 3 个刘海高"
        )
        XCTAssertGreaterThanOrEqual(
            IslandExpandedPanelPolicy.fileDragApproachMinHeightInNotches,
            3,
            "高度倍数不得再压回低于 3"
        )
        XCTAssertTrue(approach.contains(midApproach), "拖文件须能从刘海下方吸住")
        XCTAssertTrue(approach.contains(nearBottomOfApproach), "接近区底部内侧须可命中")
        XCTAssertFalse(approach.contains(farBelow), "接近区不得再向下无限延伸")
        XCTAssertFalse(approach.contains(farSide), "接近区左右不得宽于刘海")
        XCTAssertFalse(
            IslandExpandedPanelPolicy.hoverExpandFrame(notchFrame: notch).contains(midApproach),
            "普通刘海热区不含下方外扩带"
        )

        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForPointer(
                mouse: midApproach,
                notchFrame: notch,
                isFileDrag: true,
                fileDragApproachContainsMouse: approach.contains(midApproach)
            ),
            "拖文件时接近区可展开"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForPointer(
                mouse: midApproach,
                notchFrame: notch,
                isFileDrag: false,
                fileDragApproachContainsMouse: approach.contains(midApproach)
            ),
            "非拖文件时接近区不可展开"
        )
    }

    /// 展开大岛保展开不得被拖文件接近区（仅 3×刘海高）截短——下半截必须仍命中。
    func test_islandHoverRetention_expandedStayOpenNotClippedByFileDragApproach() {
        let notch = CGRect(x: 411, y: 968, width: 180, height: 32)
        let screenMaxY: CGFloat = 1000
        let panel = CGRect(x: 170, y: screenMaxY - 300, width: 660, height: 300)
        let approach = IslandExpandedPanelPolicy.fileDragApproachFrame(notchFrame: notch)
        let midLower = CGPoint(x: panel.midX, y: panel.minY + panel.height * 0.25)

        XCTAssertFalse(
            approach.contains(midLower),
            "大岛下半截本就在拖文件接近区外——接近区不可代替展开保展开"
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.retentionContainsMidLowerPoint(
                notchFrame: notch,
                panelFrame: panel,
                expanded: true
            ),
            "展开态大岛下半截必须仍在保展开区"
        )
        let expandedFrame = IslandExpandedPanelPolicy.retentionFrame(
            notchFrame: notch,
            panelFrame: panel,
            expanded: true
        )
        XCTAssertTrue(expandedFrame.contains(midLower))
        // 收起态不得用大面板（普通移入只认刘海）。
        let collapsedFrame = IslandExpandedPanelPolicy.retentionFrame(
            notchFrame: notch,
            panelFrame: panel,
            expanded: false
        )
        XCTAssertFalse(
            collapsedFrame.contains(midLower),
            "收起态不得把大岛框当成悬停展开区"
        )
    }

    /// 未入舱松手：仅离开大岛才强收；仍在大岛下半截松手不得收；冷却内普通悬停不得再开。
    func test_shelfFileDragCancel_forceCollapseAndSuppressHoverReopen() {
        let notch = CGRect(x: 411, y: 968, width: 180, height: 32)
        let inNotch = CGPoint(x: notch.midX, y: notch.midY)
        let approach = IslandExpandedPanelPolicy.fileDragApproachFrame(notchFrame: notch)
        let inApproach = CGPoint(
            x: notch.midX,
            y: notch.minY - IslandExpandedPanelPolicy.fileDragApproachBottomOutset(
                notchHeight: notch.height
            ) / 2
        )

        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldForceCollapseAfterShelfFileDragMouseUp(
                hadShelfFileDragExpand: true,
                dropCompletedRecently: false,
                isExpanded: true,
                pointerInExpandedRetention: false
            ),
            "已离开展开大岛 → 强收"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldForceCollapseAfterShelfFileDragMouseUp(
                hadShelfFileDragExpand: true,
                dropCompletedRecently: false,
                isExpanded: true,
                pointerInExpandedRetention: true
            ),
            "仍在大岛保展开区内松手不得强收（防移到一半就收）"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldForceCollapseAfterShelfFileDragMouseUp(
                hadShelfFileDragExpand: true,
                dropCompletedRecently: true,
                isExpanded: true,
                pointerInExpandedRetention: false
            ),
            "刚成功入舱不得当取消强收"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldForceCollapseAfterShelfFileDragMouseUp(
                hadShelfFileDragExpand: false,
                dropCompletedRecently: false,
                isExpanded: true,
                pointerInExpandedRetention: false
            ),
            "非货架拖文件展开不得误强收"
        )

        // 冷却内：刘海内普通移入也不得展开（回头再开）。
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForPointer(
                mouse: inNotch,
                notchFrame: notch,
                isFileDrag: false,
                fileDragApproachContainsMouse: false,
                hoverExpandSuppressed: true
            ),
            "松手冷却内禁止普通悬停展开"
        )
        // 冷却不影响下一次真正拖文件。
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForPointer(
                mouse: inApproach,
                notchFrame: notch,
                isFileDrag: true,
                fileDragApproachContainsMouse: approach.contains(inApproach),
                hoverExpandSuppressed: true
            ),
            "冷却中仍允许拖文件接近区展开"
        )
        // 冷却结束后刘海移入恢复。
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForPointer(
                mouse: inNotch,
                notchFrame: notch,
                isFileDrag: false,
                fileDragApproachContainsMouse: false,
                hoverExpandSuppressed: false
            )
        )
        XCTAssertGreaterThan(IslandExpandedPanelPolicy.postFileDragHoverSuppress, 0.3)
    }

    @MainActor
    func test_shelfFileDragCancel_sessionSuppressBlocksStagingReactivate() {
        let session = ShelfDropSession.shared
        session.resetForTests()
        defer { session.resetForTests() }

        session.setActive(true, reason: "testApproach")
        XCTAssertTrue(session.isActive)
        // 未入舱取消：不开 markCompleted。
        session.endAfterDrop(reason: "fileDragCanceled", markCompleted: false)
        XCTAssertFalse(session.isActive)
        XCTAssertFalse(session.dropCompletedRecently())
        session.setActive(true, reason: "approach")
        XCTAssertFalse(session.isActive, "取消后冷却内不得再进双舱")
    }

    func test_islandHoverRetention_rejectsAccidentalShrinkToNotch() {
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldApplyMeasuredSize(
                current: CGSize(width: 660, height: 300),
                measured: CGSize(width: 180, height: 32),
                isExpanded: true,
                allowShrink: false
            )
        )
    }

    /// 待命 / tip 展开态判据须贴着可见壳：保展开稳定面板会把 32pt 高的 tip 热区往下虚出 100pt+，
    /// 指针在岛下方也会被判成「落在岛上」而凭空出按钮。
    func test_islandHoverRetention_visibleShellHoverFrameStaysTight() {
        let geometry = NotchGeometry(
            screenID: 1,
            screenFrame: CGRect(x: 0, y: 0, width: 1470, height: 956),
            notchFrame: CGRect(x: 645.5, y: 924, width: 179, height: 32),
            hasNotch: true,
            topGap: 0
        )
        let shell = CGSize(width: 327, height: 32)
        let frame = IslandExpandedPanelPolicy.visibleShellHoverFrame(
            shellSize: shell,
            horizontalOffset: 0,
            geometry: geometry
        )
        // 壳内算落在岛上；岛下方 60pt 不算（保展开稳定面板 320×160 在此会判 true）。
        XCTAssertTrue(frame.contains(CGPoint(x: 735, y: 940)))
        XCTAssertFalse(frame.contains(CGPoint(x: 735, y: 880)))
        // 上下左右各只外扩 2pt 边缘抖动，不得吃掉保展开区的大外扩。
        XCTAssertEqual(frame.height, shell.height + 4, accuracy: 0.01)
        XCTAssertEqual(frame.width, shell.width + 4, accuracy: 0.01)
        XCTAssertTrue(frame.contains(CGPoint(x: frame.maxX - 3, y: 940)))
        XCTAssertFalse(frame.contains(CGPoint(x: frame.maxX + 3, y: 940)))
        // 水平偏移与可点区同源：壳整体右移后判据跟着走。
        let shifted = IslandExpandedPanelPolicy.visibleShellHoverFrame(
            shellSize: shell,
            horizontalOffset: 36,
            geometry: geometry
        )
        XCTAssertEqual(shifted.minX, frame.minX + 36, accuracy: 0.01)
    }

    /// 根视图原地重投后旧根仍会上报它自己那份过期 bodySize：壳目标被写回旧值 →
    /// 展开态判据读到旧壳宽，指针落在新露出的按钮上被判成离岛、按钮被收走。
    @MainActor
    func test_islandRootRehost_staleGenerationShellReportIsDropped() {
        let session = IslandOverlaySession(displayID: 1)
        let generation = session.shellGeneration
        session.noteShellState(
            target: CGSize(width: 327, height: 32),
            current: CGSize(width: 327, height: 32),
            vmSeen: CGSize(width: 327, height: 32),
            animating: false,
            generation: generation
        )
        XCTAssertEqual(session.reportedShellTarget.width, 327)
        session.noteShellState(
            target: CGSize(width: 172, height: 32),
            current: CGSize(width: 172, height: 32),
            vmSeen: CGSize(width: 172, height: 32),
            animating: false,
            generation: generation - 1
        )
        XCTAssertEqual(session.reportedShellTarget.width, 327, "旧根视图的过期上报必须丢弃")
    }

    func test_islandHoverRetention_shortTipDoesNotPoisonStablePreference() {
        let notch = CGSize(width: 179, height: 32)
        let tip = CGSize(width: 275, height: 68)
        let stable = CGSize(width: 660, height: 300)
        XCTAssertTrue(IslandExpandedPanelPolicy.isTransientShortPanel(tip, notch: notch))
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldPreferStableRetention(
                panel: tip,
                stable: stable,
                notch: notch,
                isExpanded: true
            )
        )
    }

    // MARK: - shelf-copied-notice-miss

    /// 关货架、开 tip 仍须监听剪贴板；否则独立 tip 形同虚设（shelf-copied-notice-miss）。
    func test_shelfCopiedNoticeMiss_monitorPasteboardWhenTipOnEvenIfShelfOff() {
        XCTAssertTrue(
            ClipboardCopiedNoticeGate.shouldMonitorPasteboard(shelfEnabled: false, tipEnabled: true),
            "已复制 tip 开启时，关货架也必须轮询剪贴板"
        )
        XCTAssertTrue(
            ClipboardCopiedNoticeGate.shouldMonitorPasteboard(shelfEnabled: true, tipEnabled: false),
            "货架开启时应监听（历史进货架）"
        )
        XCTAssertFalse(
            ClipboardCopiedNoticeGate.shouldMonitorPasteboard(shelfEnabled: false, tipEnabled: false),
            "货架与 tip 都关才停监听"
        )
        XCTAssertEqual(ClipboardCopiedNoticeGate.widgetID, "builtin.copiedNotice")
    }

    @MainActor
    func test_shelfCopiedNoticeMiss_gateDefaultsToWidgetLibrarySwitch() {
        // 闸门必须读 tip 库开关，禁止再绑死已删除的货架嵌套开关。
        XCTAssertEqual(
            ShelfSettings.shared.showCopiedNotice,
            ClipboardCopiedNoticeGate.isTipEnabled
        )
    }

    /// 展开动画默认须为「标准」档，与分段控件一致。
    func test_islandAnimationSpeed_defaultsToStandardPreset() {
        XCTAssertEqual(
            IslandSettings.Defaults.animationSpeed,
            IslandAnimationSpeedPreset.standard.rawValue,
            accuracy: 0.001
        )
        XCTAssertEqual(IslandAnimationSpeedPreset.standard.rawValue, 1.5, accuracy: 0.001)
        XCTAssertEqual(IslandAnimationSpeedPreset.smooth.rawValue, 0.8, accuracy: 0.001)
        XCTAssertEqual(IslandAnimationSpeedPreset.snap.rawValue, 2.0, accuracy: 0.001)
    }

    /// 磁吸拖放默认开；关闭后恢复默认须回到开（双舱 / 接近区仅开时启用）。
    /// 磁吸开关不改变拖文件接近区；只改变是否进双舱。
    func test_shelfMagneticDrop_approachZoneIndependentOfToggle() {
        let notch = CGRect(x: 411, y: 968, width: 180, height: 32)
        let approach = IslandExpandedPanelPolicy.fileDragApproachFrame(notchFrame: notch)
        XCTAssertEqual(approach.width, notch.width, accuracy: 0.5)
        XCTAssertEqual(
            approach.height,
            notch.height * IslandExpandedPanelPolicy.fileDragApproachMinHeightInNotches,
            accuracy: 0.5
        )

        XCTAssertTrue(
            IslandExpandedPanelPolicy.isFileDragApproachEnabled(shelfEnabled: true, isFileDrag: true)
        )
        // 磁吸关：接近区仍启用。
        XCTAssertTrue(
            IslandExpandedPanelPolicy.isFileDragApproachEnabled(shelfEnabled: true, isFileDrag: true),
            "磁吸关也须保留拖文件接近区"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.isMagneticStagingEnabled(
                shelfEnabled: true,
                magneticEnabled: false,
                isFileDrag: true
            ),
            "磁吸关不得进双舱"
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.isMagneticStagingEnabled(
                shelfEnabled: true,
                magneticEnabled: true,
                isFileDrag: true
            )
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.isFileDragApproachEnabled(shelfEnabled: true, isFileDrag: false)
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.isFileDragApproachEnabled(shelfEnabled: false, isFileDrag: true)
        )
    }

    @MainActor
    func test_shelfMagneticDropCapture_defaultsOnAndRestore() {
        XCTAssertTrue(
            ShelfSettings.magneticDropCaptureDefaultEnabled,
            "磁吸拖放产品默认必须为开"
        )
        let settings = ShelfSettings.shared
        let previous = settings.magneticDropCaptureEnabled
        defer {
            settings.magneticDropCaptureEnabled = previous
            ShelfDropSession.shared.resetForTests()
        }

        settings.magneticDropCaptureEnabled = false
        XCTAssertFalse(settings.magneticDropCaptureEnabled)
        XCTAssertFalse(ShelfDropSession.shared.isActive)

        settings.restoreMagneticDropDefaults()
        XCTAssertTrue(settings.magneticDropCaptureEnabled)
        XCTAssertEqual(
            settings.magneticDropCaptureEnabled,
            ShelfSettings.magneticDropCaptureDefaultEnabled
        )
    }

    /// 投放完成后 isTargeted 滞后不得再点亮双舱（「用完又冒一次」）。
    @MainActor
    func test_shelfMagneticStagingDouble_postDropSuppressBlocksReactivate() {
        let session = ShelfDropSession.shared
        session.resetForTests()
        defer { session.resetForTests() }

        session.setActive(true, reason: "testApproach")
        XCTAssertTrue(session.isActive)

        session.endAfterDrop(reason: "dropComplete")
        XCTAssertFalse(session.isActive)
        XCTAssertTrue(session.isReactivateSuppressed)
        XCTAssertGreaterThan(ShelfDropSession.postDropSuppress, 0.3)

        // 模拟松手后 SwiftUI isTargeted / 轮询再次请求进入。
        session.setActive(true, reason: "dropTargeted")
        XCTAssertFalse(session.isActive, "冷却期内不得再次进入双舱")
        session.setActive(true, reason: "approach")
        XCTAssertFalse(session.isActive)
    }

    /// 取色 / 框选翼引导 →「已复制」圆岛：缩宽必须可应用，否则卡在翼尺寸看不见提示。
    func test_shelfCopiedNoticeMiss_wingGuideToCopiedAllowsWidthShrink() {
        let notchW: CGFloat = 160
        let notchH: CGFloat = 32
        let wing = IslandChrome.preparedWingTipPanelSize(notchWidth: notchW, notchHeight: notchH)
        let orb = IslandChrome.preparedNotchRightOrbPanelSize()

        XCTAssertTrue(IslandNoticePayload.colorPickTip.usesNotchWingChrome)
        XCTAssertTrue(IslandNoticePayload.ocrSelectTip.usesNotchWingChrome)
        let copied = IslandNoticePayload.clipboardCaptureHint(
            id: "copy.color.test",
            text: "已复制",
            symbol: "eyedropper"
        )
        XCTAssertTrue(copied.usesNotchRightOrbChrome)
        XCTAssertFalse(copied.usesShortBelowNotchChrome)
        XCTAssertFalse(copied.usesNotchWingChrome)
        // Cmd+C 后指针常不在岛上：须保持展开至自动收起，否则展开中途就被 hoverEnd 收掉。
        XCTAssertTrue(copied.keepsExpandedWithoutHover)
        // 「已复制」= 入场 + 定格（约 1.4s），不悬停续命。
        XCTAssertEqual(
            copied.autoDismissNanoseconds,
            IslandChrome.notchRightOrbAutoDismissNanoseconds
        )
        XCTAssertEqual(IslandChrome.notchRightOrbEntranceNanoseconds, 900_000_000)
        XCTAssertEqual(IslandChrome.notchRightOrbLingerNanoseconds, 500_000_000)
        XCTAssertFalse(copied.holdsWhileHovering)

        XCTAssertEqual(orb.width, IslandChrome.notchRightOrbDiameter)
        XCTAssertEqual(orb.height, IslandChrome.notchRightOrbDiameter)
        XCTAssertGreaterThan(
            IslandChrome.notchRightOrbCenterOffsetX(notchWidth: notchW),
            notchW / 2,
            "圆岛中心须在刘海右缘之外"
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldApplyMeasuredSize(
                current: wing,
                measured: orb,
                isExpanded: true,
                allowShrink: false
            ),
            "翼→已复制圆岛：无 allowShrink 窗口也须放行（shelf-copied-notice-miss）"
        )
    }

    func test_shelfCopiedNoticeMiss_preparedOrbSizeAndClamp() {
        // 预备尺寸契约：present(copy) 先 force 到 Ø32，且 clamp 不得抬到刘海宽。
        let orb = IslandChrome.preparedNotchRightOrbPanelSize()
        let wing = IslandChrome.preparedWingTipPanelSize(notchWidth: 160, notchHeight: 32)
        XCTAssertTrue(IslandChrome.isNotchRightOrbPanelSize(orb))
        XCTAssertLessThan(orb.width, wing.width)
        XCTAssertEqual(IslandChrome.notchRightOrbGap, 2)
        XCTAssertEqual(IslandChrome.preparedWingWidth, 98)
        XCTAssertEqual(IslandChrome.preparedPeripheralWingWidth, 44)
        XCTAssertLessThan(
            IslandChrome.preparedPeripheralWingWidth,
            IslandChrome.preparedWingWidth,
            "外设收缩态只放小图标 + 小环，翼宽须窄于会议翼"
        )
        let meetingWing = IslandChrome.preparedWingTipPanelSize(notchWidth: 160, notchHeight: 32)
        let peripheralWing = IslandChrome.preparedWingTipPanelSize(
            notchWidth: 160,
            notchHeight: 32,
            wingWidth: IslandChrome.preparedPeripheralWingWidth
        )
        XCTAssertLessThan(peripheralWing.width, meetingWing.width)
        let clamped = IslandPanelSizing.clamp(
            orb,
            notchWidth: 160,
            notchHeight: 32,
            maxWidth: 2000
        )
        XCTAssertEqual(clamped.width, IslandChrome.notchRightOrbDiameter)
        XCTAssertEqual(clamped.height, IslandChrome.notchRightOrbDiameter)
    }

    /// 半块 flush 档位映射；满岛会议入会钮色/文案保持原契约（勿被 flush 稿改掉）。
    func test_islandFlushWing_severityColorsAndMeetingJoinLabel() {
        XCTAssertEqual(L10n.Meeting.joinEnter, "入会")
        // 会议左标三档统一 video.fill（满岛 / 半岛）；禁再切 calendar / 电波。
        XCTAssertEqual(MeetingLeadUrgency.relaxed.flushSymbolName, "calendar.badge.clock")
        XCTAssertEqual(MeetingLeadUrgency.warning.flushSymbolName, "calendar.badge.clock")
        XCTAssertEqual(MeetingLeadUrgency.critical.flushSymbolName, "calendar.badge.clock")
        XCTAssertEqual(MeetingLeadUrgency.relaxed.symbolName, "calendar.badge.clock")
        XCTAssertEqual(MeetingLeadUrgency.warning.symbolName, "calendar.badge.clock")
        XCTAssertEqual(MeetingLeadUrgency.critical.symbolName, "calendar.badge.clock")
        XCTAssertEqual(MeetingLeadUrgency.relaxed.flushSeverity, .info)
        XCTAssertEqual(MeetingLeadUrgency.warning.flushSeverity, .warning)
        XCTAssertEqual(MeetingLeadUrgency.critical.flushSeverity, .danger)
        // 半岛充裕须蓝（info），不得跟满岛绿。
        XCTAssertEqual(
            MeetingLeadUrgency.relaxed.flushAccent,
            IslandFlushWingStyle.Severity.info.accent
        )
        XCTAssertNotEqual(
            MeetingLeadUrgency.relaxed.flushAccent,
            MeetingLeadUrgency.relaxed.accent
        )
        XCTAssertEqual(AIUsageStage.abundant.flushSeverity, .info)
        XCTAssertEqual(AIUsageStage.warning.flushSeverity, .warning)
        XCTAssertEqual(AIUsageStage.critical.flushSeverity, .danger)
        // 满岛入会钮：充裕白底黑字，勿变成 flush morph 蓝底白字。
        XCTAssertEqual(MeetingLeadUrgency.relaxed.joinForeground, .black)
        XCTAssertEqual(MeetingLeadUrgency.relaxed.joinBackground, .white)
        XCTAssertEqual(IslandFlushWingStyle.width, 100)
        XCTAssertEqual(IslandFlushWingStyle.height, 34)
        XCTAssertEqual(IslandFlushWingStyle.outerBottomRadius, 14)
        XCTAssertEqual(
            MeetingLeadUrgency.resolve(secondsToStart: 6 * 60),
            .relaxed
        )
        XCTAssertEqual(
            MeetingLeadUrgency.resolve(secondsToStart: 3 * 60),
            .warning
        )
        XCTAssertEqual(
            MeetingLeadUrgency.resolve(secondsToStart: 60),
            .critical
        )
    }

    /// 「已复制」有自动收起 → 设置 sticky 时仍应程序上岛（勿在剪贴板层提前 return）。
    func test_shelfCopiedNoticeMiss_copyTipExpandsDuringSettingsSession() {
        let payload = IslandNoticePayload.clipboardCaptureHint(
            id: "copy.text.test",
            text: "已复制",
            symbol: "doc.on.doc"
        )
        XCTAssertTrue(payload.expandsDuringSettingsSession)
        XCTAssertTrue(payload.keepsExpandedWithoutHover)
        XCTAssertTrue(payload.usesNotchRightOrbChrome)
        XCTAssertNotNil(payload.autoDismissNanoseconds)
    }

    /// 会议等无自动收的 sticky：设置设计页 / 指针在设置窗禁止强制展开（防连震）。
    /// 约 3s 瞬时 tip：设置开着也要强制展开，与悬停无关。
    func test_shelfCopiedNoticeMiss_settingsBlocksStickyForceExpand() {
        // 挡 tip 须「收起会话 + 设计 sticky」；其余设置页走正式程序 expand。
        XCTAssertFalse(
            IslandExpandedPanelPolicy.settingsBlocksProgrammaticNoticeExpand(
                sessionActive: true,
                livePreview: false,
                designSticky: false
            )
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.settingsBlocksProgrammaticNoticeExpand(
                sessionActive: true,
                livePreview: false,
                designSticky: true
            )
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.settingsBlocksProgrammaticNoticeExpand(
                sessionActive: true,
                livePreview: true,
                designSticky: true
            )
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldForceStickyNoticeExpand(
                isExpanded: false,
                keepsExpandedWithoutHover: true,
                settingsSessionBlocksIslandTips: true,
                pointerOverSettings: false
            )
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldForceStickyNoticeExpand(
                isExpanded: false,
                keepsExpandedWithoutHover: true,
                settingsSessionBlocksIslandTips: false,
                pointerOverSettings: true
            )
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldForceStickyNoticeExpand(
                isExpanded: false,
                keepsExpandedWithoutHover: true,
                settingsSessionBlocksIslandTips: false,
                pointerOverSettings: false
            )
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldForceStickyNoticeExpand(
                isExpanded: true,
                keepsExpandedWithoutHover: true,
                settingsSessionBlocksIslandTips: false,
                pointerOverSettings: false
            )
        )
        // 瞬时 tip：设置会话 / 指针在设置窗也强制展开。
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldForceStickyNoticeExpand(
                isExpanded: false,
                keepsExpandedWithoutHover: true,
                settingsSessionBlocksIslandTips: true,
                pointerOverSettings: true,
                expandsDuringSettingsSession: true
            )
        )
        let ram = IslandNoticePayload.ramPressure(
            .init(
                id: "resource.ram.settings-expand",
                ramUsedBytes: 28 * 1024 * 1024 * 1024,
                ramPercent: 96,
                topAppName: "Google Chrome",
                topAppBundleID: "com.google.Chrome",
                topAppMemoryBytes: 4_200 * 1024 * 1024
            )
        )
        XCTAssertTrue(ram.expandsDuringSettingsSession)
        XCTAssertTrue(ram.keepsExpandedWithoutHover)
        XCTAssertEqual(ram.autoDismissNanoseconds, UInt64(IslandTipDuration.defaultSeconds) * 1_000_000_000)
        // Ø32 圆岛不得被当成「展开态缩回刘海」异常。
        let orb = IslandChrome.preparedNotchRightOrbPanelSize()
        XCTAssertFalse(
            IslandExpandedPanelPolicy.isCollapsedSizedWhileExpanded(
                panel: orb,
                notch: CGSize(width: 172, height: 32),
                isExpanded: true
            )
        )
    }

    /// 设置窗与展开岛重叠：只在指针不在已展开面板内时把点击让给设置窗。
    func test_islandSettingsOverlap_passThroughOnlyOutsideExpandedPanel() {
        // 指针在设置窗上、且不在岛面板内：穿透（关闭钮 / 输入框照常可点）。
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldPassThroughToSettings(
                pointerOverSettings: true,
                pointerOnExpandedPanel: false
            )
        )
        // 指针在已展开的岛面板内：岛画在设置窗之上，点击必须给岛，
        // 否则媒体展开态的播放 / 切歌 / 队列 / 路由钮全部点不动（用户回归）。
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldPassThroughToSettings(
                pointerOverSettings: true,
                pointerOnExpandedPanel: true
            ),
            "指针在展开面板内时禁止穿透，否则面板按钮点不到"
        )
        // 指针不在设置窗上：按常规热区判定，不走穿透分支。
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldPassThroughToSettings(
                pointerOverSettings: false,
                pointerOnExpandedPanel: false
            )
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldPassThroughToSettings(
                pointerOverSettings: false,
                pointerOnExpandedPanel: true
            )
        )
    }

    func test_islandHoverRetention_contentScrollHoldsExpandWithinGrace() {
        let now = Date()
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldHoldExpandForRecentScroll(
                lastScrollAt: now.addingTimeInterval(-0.2),
                now: now
            ),
            "纵滑后宽限内必须保展开（滚一半误收回归）"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldHoldExpandForRecentScroll(
                lastScrollAt: now.addingTimeInterval(-2.0),
                now: now
            )
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldHoldExpandForRecentScroll(
                lastScrollAt: nil,
                now: now
            )
        )
    }

    // MARK: - ui-style-drift（修行为时禁止顺手改视觉令牌）

    func test_mediaQueueProvider_onlyAppleMusicSupported() {
        XCTAssertTrue(MediaQueueProvider.canProvideQueue(bundleIdentifier: "com.apple.Music"))
        XCTAssertTrue(MediaQueueProvider.canProvideQueue(bundleIdentifier: "com.apple.iTunes"))
        XCTAssertFalse(MediaQueueProvider.canProvideQueue(bundleIdentifier: "com.spotify.client"))
        XCTAssertFalse(MediaQueueProvider.canProvideQueue(bundleIdentifier: "com.apple.Safari"))
        XCTAssertFalse(MediaQueueProvider.canProvideQueue(bundleIdentifier: nil))
    }

    func test_uiStyleLock_mediaExpandedPanel() {
        XCTAssertEqual(MediaExpandedMetrics.artworkSide, 52)
        XCTAssertEqual(MediaExpandedMetrics.titleFontSize, 13)
        XCTAssertEqual(MediaExpandedMetrics.artistFontSize, 11)
        XCTAssertEqual(MediaExpandedMetrics.titleArtistSpacing, 0)
        XCTAssertEqual(MediaExpandedMetrics.titleArtistBlockHeight, 30)
        XCTAssertEqual(MediaExpandedMetrics.metaSpacing, 10)
        XCTAssertEqual(MediaExpandedMetrics.notchSideGap, 8)
        XCTAssertEqual(MediaExpandedMetrics.notchTitleTopGap, 3)
        XCTAssertEqual(MediaExpandedMetrics.stackSpacing, 6)
        XCTAssertEqual(MediaExpandedMetrics.progressToTransportSpacing, 0)
        XCTAssertEqual(MediaExpandedMetrics.progressTrackHeight, 10)
        XCTAssertEqual(MediaExpandedMetrics.progressHitHeight, 14)
        XCTAssertEqual(MediaExpandedMetrics.progressTrackFillOpacity, 0.18, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.progressValueFillOpacity, 0.55, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.progressTimeSpacing, 8)
        XCTAssertEqual(MediaExpandedMetrics.transportDiameter, 64)
        XCTAssertEqual(MediaExpandedMetrics.skipDiameter, 50)
        // 路由角钮尺寸保持，勿跟运输键一起放大。
        XCTAssertEqual(MediaExpandedMetrics.cornerControlDiameter, 42)
        XCTAssertEqual(MediaExpandedMetrics.cornerControlCornerRadius, 12)
        XCTAssertEqual(MediaExpandedMetrics.transportIconPointSize, 32)
        XCTAssertEqual(MediaExpandedMetrics.transportPauseBarWidthRatio, 0.135, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPauseBarHeightRatio, 0.44, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPauseGapRatio, 0.08, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPlayWidthRatio, 0.37, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPlayHeightRatio, 0.44, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPlayOpticalOffsetRatio, 0.03, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.skipIconPointSize, 14)
        XCTAssertEqual(MediaExpandedMetrics.cornerIconPointSize, 17)
        XCTAssertEqual(MediaExpandedMetrics.secondaryControlAlpha, 1.0, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportClusterSpacing, 8)
        XCTAssertEqual(MediaExpandedMetrics.transportPressScale, 0.84, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPressAlpha, 0.72, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPressInDuration, 0.06, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPressOutDuration, 0.26, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPressOvershootScale, 1.08, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportPressOvershootDuration, 0.14, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportIconMorphDuration, 0.30, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.transportIconMorphScale, 0.86, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.sheetMaxVisibleRows, 3)
        XCTAssertEqual(MediaExpandedMetrics.sheetRowHeight, 36)
        XCTAssertEqual(MediaExpandedMetrics.sheetRowSpacing, 8)
        XCTAssertEqual(MediaExpandedMetrics.sheetRowCornerRadius, 12)
        XCTAssertEqual(MediaExpandedMetrics.sheetEmptyContentHeight, 28)
        XCTAssertEqual(MediaExpandedMetrics.sheetListBottomPadding, 2)
        // 1 台：单行高；3 台：上限；设备少时面板额外高度须小于三行上限。
        XCTAssertEqual(MediaExpandedMetrics.sheetListHeight(visibleRows: 1), 36, accuracy: 0.001)
        XCTAssertEqual(
            MediaExpandedMetrics.sheetListHeight(visibleRows: 2),
            36 + 8 + 36,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MediaExpandedMetrics.sheetListHeight(visibleRows: 3),
            36 + 8 + 36 + 8 + 36,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MediaExpandedMetrics.sheetListHeight(visibleRows: 9),
            MediaExpandedMetrics.sheetListHeight(visibleRows: 3),
            accuracy: 0.001
        )
        XCTAssertEqual(
            MediaExpandedMetrics.sheetMaxHeight,
            MediaExpandedMetrics.sheetContentHeight(visibleRows: 3),
            accuracy: 0.001
        )
        XCTAssertLessThan(
            MediaExpandedContentSize.panelSizeWithSheet(isCapsule: false, visibleRows: 1).height,
            MediaExpandedContentSize.panelSizeWithSheet(isCapsule: false, visibleRows: 3).height
        )
        XCTAssertEqual(MediaExpandedMetrics.sheetHairlineHeight, 0.5, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.sheetHairlineOpacity, 0.16, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.sheetHairlineHorizontalInset, 104, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.sheetHairlineBottomPadding, 8, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.sheetChromeOpacity, 0, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.sheetRowFillOpacity, 0.08, accuracy: 0.001)
        // 音乐展开：26+ smoked clear glass；15.2 实心黑。禁 tint 洗灰。
        XCTAssertEqual(MediaExpandedMetrics.expandedPanelGlassActive, 1, accuracy: 0.001)
        XCTAssertTrue(MediaExpandedMetrics.prefersExpandedSmokedGlassEffect)
        if #available(macOS 26.0, *) {
            XCTAssertTrue(MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect)
        } else {
            XCTAssertFalse(MediaExpandedMetrics.expandedFrostedUsesSwiftUIGlassEffect)
        }
        XCTAssertFalse(MediaExpandedMetrics.expandedFrostedGlassInteractive)
        XCTAssertEqual(MediaExpandedMetrics.expandedFrostedTintAlpha, 0, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.smokedGlassSolidHeightFraction, 1.0 / 3.0, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.smokedGlassBottomAmount, 0.80, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.smokedGlassVeilPower, 2.4, accuracy: 0.001)
        XCTAssertEqual(
            MediaExpandedMetrics.smokedGlassVeilOpacity(from: 0.80),
            pow(0.80, 2.4),
            accuracy: 0.001
        )
        // 展开底缘半透明白细线（勿加粗）。
        XCTAssertTrue(MediaExpandedMetrics.expandedBottomHairlineColorless)
        XCTAssertEqual(MediaExpandedMetrics.expandedBottomHairlineOpacity, 0, accuracy: 0.001)
        XCTAssertTrue(MediaExpandedMetrics.expandedBottomHairlineTapersOnlyOnArc)
        XCTAssertEqual(
            MediaExpandedMetrics.smokedGlassVeilOpacity(from: 1),
            1,
            accuracy: 0.001
        )
        XCTAssertEqual(MediaExpandedMetrics.expandedFrostedGradientTopAlpha, 0, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.expandedFrostedGradientBottomAlpha, 0, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedMetrics.expandedFrostedIdleVeilAlpha, 0, accuracy: 0.001)
        XCTAssertEqual(IslandTheme.notchDeviceBlack.redComponent, 0, accuracy: 0.001)
        XCTAssertEqual(IslandTheme.notchDeviceBlack.greenComponent, 0, accuracy: 0.001)
        XCTAssertEqual(IslandTheme.notchDeviceBlack.blueComponent, 0, accuracy: 0.001)
        XCTAssertEqual(MediaExpandedContentSize.contentWidth, 300)
        // 底对齐上探后：顶距 = notch − (封面−文案高) + 小缝；禁 notchHeight+6，也禁歌名贴死。
        let overhang = MediaExpandedMetrics.artworkSide - MediaExpandedMetrics.titleArtistBlockHeight
        XCTAssertEqual(
            MediaExpandedContentSize.topInset(notchHeight: 32),
            32 - overhang + MediaExpandedMetrics.notchTitleTopGap
        )
        XCTAssertEqual(
            MediaExpandedContentSize.topInset(notchHeight: 37),
            37 - overhang + MediaExpandedMetrics.notchTitleTopGap
        )
        XCTAssertGreaterThan(MediaExpandedMetrics.notchTitleTopGap, 0)
        XCTAssertLessThan(
            MediaExpandedContentSize.topInset(notchHeight: 32),
            IslandChrome.expandedTopInset(notchHeight: 32)
        )
        // 媒体专用底距小于 Locked 壳层底距；禁改 contentBottom 冒充收底。
        XCTAssertEqual(MediaExpandedContentSize.bottomInset, 2)
        XCTAssertEqual(IslandChrome.contentBottom, 7)
        XCTAssertLessThan(MediaExpandedContentSize.bottomInset, IslandChrome.contentBottom)
        // 实高公式钉死：改间距/钮径而不改此项会红；禁止再写偏高字面量冒充底距。
        // 52 + 6 + 14 + 0 + 64
        XCTAssertEqual(MediaExpandedContentSize.idealContentHeight, 136)
        XCTAssertEqual(MediaExpandedContentSize.minContentHeight, 136)
        XCTAssertEqual(MediaExpandedContentSize.capsuleMinContentHeight, 136)
        XCTAssertEqual(
            MediaExpandedContentSize.minContentHeight,
            MediaExpandedContentSize.idealContentHeight
        )
        XCTAssertEqual(LiveIslandGate.mediaID, MediaNowPlayingWidget.manifest.id)
        XCTAssertTrue(MediaExpandedContentSize.usesMediaChromeInsets(activeID: LiveIslandGate.mediaID))
        XCTAssertTrue(
            MediaExpandedContentSize.usesMediaChromeInsets(activeID: MediaNowPlayingWidget.manifest.id)
        )
        XCTAssertFalse(MediaExpandedContentSize.usesMediaChromeInsets(activeID: "builtin.meeting"))
        XCTAssertFalse(MediaExpandedContentSize.usesMediaChromeInsets(activeID: nil))
        let notchH: CGFloat = 32
        XCTAssertEqual(
            MediaExpandedContentSize.panelSizeWithSheet(isCapsule: false, notchHeight: notchH).height,
            MediaExpandedContentSize.panelSize(isCapsule: false, notchHeight: notchH).height
                + MediaExpandedContentSize.sheetPanelExtraHeight,
            accuracy: 0.5
        )
        XCTAssertEqual(
            MediaExpandedContentSize.panelSize(isCapsule: false, notchHeight: notchH).height,
            MediaExpandedContentSize.topInset(notchHeight: notchH)
                + MediaExpandedContentSize.minContentHeight
                + MediaExpandedContentSize.bottomInset
        )
        // 胶囊面板下限必须跟壳层对称 inset 对齐，禁止再按刘海 topInset+bottomInset 算矮框裁底栏。
        let capsuleInset = IslandCapsulePresentation.expandedContentInset
        XCTAssertEqual(
            MediaExpandedContentSize.panelSize(isCapsule: true).height,
            capsuleInset
                + MediaExpandedContentSize.capsuleMinContentHeight
                + capsuleInset
        )
        XCTAssertEqual(
            MediaExpandedContentSize.panelSize(isCapsule: true).width,
            MediaExpandedContentSize.contentWidth + capsuleInset * 2
        )
        // 刘海顶距≈notchHeight 后，刘海面板可能高于胶囊；不再断言胶囊一定更高。
        // 无 chrome 的内容高 Preference 必须抬回面板下限，否则底栏被裁。
        let contentOnly = CGSize(width: MediaExpandedContentSize.contentWidth, height: 140)
        let flooredCapsule = MediaExpandedContentSize.resolvedPreferenceSize(
            contentOnly,
            isCapsule: true
        )
        XCTAssertEqual(
            flooredCapsule,
            MediaExpandedContentSize.panelSize(isCapsule: true)
        )
        let flooredNotch = MediaExpandedContentSize.resolvedPreferenceSize(
            contentOnly,
            isCapsule: false
        )
        XCTAssertEqual(
            flooredNotch,
            MediaExpandedContentSize.panelSize(isCapsule: false)
        )
        // 收起列表/设备后：偏高面板须能缩回下限（对应 collapseMediaExpandedSheetPanel）。
        let withSheet = CGSize(
            width: flooredCapsule.width,
            height: flooredCapsule.height + 120
        )
        XCTAssertEqual(
            MediaExpandedContentSize.resolvedExpandPanelSize(current: withSheet, isCapsule: true),
            flooredCapsule
        )
    }

    func test_uiStyleLock_mediaCompactStandby() {
        XCTAssertEqual(MediaCompactStandbyMetrics.artworkSide, 22)
        XCTAssertEqual(MediaCompactStandbyMetrics.leftClusterSpacing, 8)
        XCTAssertEqual(MediaCompactStandbyMetrics.equalizerTrailingInset, 2)
        XCTAssertEqual(MediaCompactStandbyMetrics.equalizerElapsedSpacing, 12)
        XCTAssertEqual(MediaCompactStandbyMetrics.titleFontSize, 12)
        XCTAssertEqual(MediaCompactStandbyMetrics.elapsedFontSize, 13)
        XCTAssertEqual(MediaCompactStandbyMetrics.wingNoteFontSize, 15)
        XCTAssertEqual(
            MediaCompactStandbyMetrics.artworkSide,
            FocusTimerCompactMetrics.progressRingDiameter,
            "封面与专注环须同档，禁只改一边"
        )
        // 收起仅封面+律动：壳宽 = 外边距×2 + 封面 + 间距×2 + 刘海 + 律动（两侧内容贴刘海 2pt）。
        XCTAssertEqual(
            NotchGeometry.mediaCompactPanelWidth(notchWidth: 172),
            NotchGeometry.standbyPanelWidth(
                left: MediaCompactStandbyMetrics.artworkSide,
                right: MediaRhythmEqualizerMetrics.compactFrameWidth,
                notchWidth: 172
            ),
            accuracy: 0.5
        )
        XCTAssertEqual(
            NotchGeometry.mediaCompactPanelWidth(notchWidth: 172),
            172 + MediaCompactStandbyMetrics.artworkSide
                + MediaRhythmEqualizerMetrics.compactFrameWidth
                + IslandChrome.wingTipNotchSideGap * 2
                + IslandChrome.contentHorizontal * 2,
            accuracy: 0.5
        )
        // 胶囊态（无刘海）：封面 + 中缝 + 律动 + 外边距。
        XCTAssertEqual(
            NotchGeometry.mediaCompactPanelWidth(notchWidth: 0, isCapsulePresentation: true),
            NotchGeometry.mediaCompactWidth,
            accuracy: 0.5
        )
        XCTAssertLessThan(
            NotchGeometry.mediaCompactWidth,
            88,
            "胶囊态收起应贴内容，不得回到旧 88 地板（中缝已按用户要求扩大二倍）"
        )
        // 律动：7 柱中间高；暂停齐平；音量调幅度。
        XCTAssertEqual(MediaRhythmEqualizerMetrics.expandedBarCount, 7)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.compactBarCount, 5)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.barCount, 7)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.paletteMaxColors, 3)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.expandedPlayingEnvelope.count, 7)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.expandedPeriods.count, 7)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.compactPlayingEnvelope.count, 5)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.compactPeriods.count, 5)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.playingEnvelope.count, 7)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.periods.count, 7)
        XCTAssertEqual(
            MediaRhythmEqualizerMetrics.compactFrameWidth,
            MediaRhythmEqualizerMetrics.frameWidth(
                barCount: 5,
                barWidth: MediaRhythmEqualizerMetrics.compactBarWidth,
                spacing: MediaRhythmEqualizerMetrics.compactBarSpacing
            ),
            accuracy: 0.001
        )
        XCTAssertEqual(MediaRhythmEqualizerMetrics.expandedBarWidth, 2, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.expandedBarSpacing, 2, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.expandedIdleHeight, 7, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.expandedMaxHeight, 22, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.compactBarWidth, 1.8, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.compactBarSpacing, 1.8, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.compactIdleHeight, 5, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.compactMaxHeight, 14, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.minAmplitudeScale, 0.28, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.maxAmplitudeScale, 1.0, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.minEnergy, 0.35, accuracy: 0.001)
        XCTAssertEqual(MediaRhythmEqualizerMetrics.expandedPlayingEnvelope[3], 1.0, accuracy: 0.001)
        XCTAssertLessThan(
            MediaRhythmEqualizerMetrics.expandedPlayingEnvelope[0],
            MediaRhythmEqualizerMetrics.expandedPlayingEnvelope[3]
        )
        XCTAssertEqual(MediaRhythmEqualizerMetrics.compactPlayingEnvelope[2], 1.0, accuracy: 0.001)
        XCTAssertLessThan(
            MediaRhythmEqualizerMetrics.compactPlayingEnvelope[0],
            MediaRhythmEqualizerMetrics.compactPlayingEnvelope[2]
        )
        XCTAssertEqual(
            MediaRhythmEqualizerMetrics.amplitudeScale(volume: 0),
            MediaRhythmEqualizerMetrics.minAmplitudeScale,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MediaRhythmEqualizerMetrics.amplitudeScale(volume: 1),
            MediaRhythmEqualizerMetrics.maxAmplitudeScale,
            accuracy: 0.001
        )
    }

    /// 切歌封面暂缺时沿用上一首主色，不闪回 fallback；采样 64 + 中心加权；偏鲜饱和。
    func test_mediaArtworkAccent_stickyKeepsLastUntilNewArt() {
        XCTAssertEqual(MediaArtworkAccent.sampleSide, 64)
        XCTAssertEqual(MediaArtworkAccent.centerWeightRadiusRatio, 0.55, accuracy: 0.001)
        XCTAssertEqual(MediaArtworkAccent.saturationScoreWeight, 2.4, accuracy: 0.001)
        XCTAssertEqual(MediaArtworkAccent.preferredLuminance, 0.62, accuracy: 0.001)
        XCTAssertEqual(MediaArtworkAccent.minSampleLuminance, 0.18, accuracy: 0.001)
        XCTAssertEqual(MediaArtworkAccent.displayBrightnessFloor, 0.78, accuracy: 0.001)
        XCTAssertEqual(MediaArtworkAccent.averageBlendTowardAvg, 0.12, accuracy: 0.001)
        XCTAssertEqual(MediaArtworkAccent.progressSoftWhiteBlend, 0.12, accuracy: 0.001)
        XCTAssertEqual(MediaArtworkAccent.histogramBitsPerChannel, 5)
        XCTAssertEqual(MediaArtworkAccent.paletteMinHueSeparationDegrees, 18, accuracy: 0.001)
        MediaArtworkAccent.resetStickyAccentForTesting()
        let blue = NSColor(calibratedRed: 0.1, green: 0.3, blue: 0.9, alpha: 1)
        // 无图时尚未抽过 → fallback
        XCTAssertEqual(
            MediaArtworkAccent.token(for: MediaArtworkAccent.stickyColor(from: nil)),
            MediaArtworkAccent.token(for: MediaArtworkAccent.fallback)
        )
        XCTAssertEqual(
            MediaArtworkAccent.paletteToken(for: MediaArtworkAccent.stickyPalette(from: nil)),
            MediaArtworkAccent.paletteToken(for: [MediaArtworkAccent.fallback])
        )
        let swatch = NSImage(size: NSSize(width: 64, height: 64), flipped: false) { rect in
            blue.setFill()
            rect.fill()
            return true
        }
        let resolved = MediaArtworkAccent.stickyColor(from: swatch)
        let resolvedToken = MediaArtworkAccent.token(for: resolved)
        XCTAssertNotEqual(resolvedToken, MediaArtworkAccent.token(for: MediaArtworkAccent.fallback))
        // 封面变 nil（切歌间隙）→ 仍是上一首
        XCTAssertEqual(
            MediaArtworkAccent.token(for: MediaArtworkAccent.stickyColor(from: nil)),
            resolvedToken
        )
        // 三色图：占比 Top ≤3；粘性调色板封面暂缺仍保留。
        let tri = NSImage(size: NSSize(width: 64, height: 64), flipped: false) { rect in
            let w = rect.width / 3
            NSColor(calibratedRed: 0.2, green: 0.8, blue: 0.2, alpha: 1).setFill()
            NSRect(x: 0, y: 0, width: w, height: rect.height).fill()
            NSColor(calibratedRed: 0.95, green: 0.85, blue: 0.2, alpha: 1).setFill()
            NSRect(x: w, y: 0, width: w, height: rect.height).fill()
            NSColor(calibratedRed: 0.9, green: 0.25, blue: 0.35, alpha: 1).setFill()
            NSRect(x: w * 2, y: 0, width: rect.width - w * 2, height: rect.height).fill()
            return true
        }
        let palette = MediaArtworkAccent.stickyPalette(from: tri)
        XCTAssertGreaterThanOrEqual(palette.count, 1)
        XCTAssertLessThanOrEqual(palette.count, MediaRhythmEqualizerMetrics.paletteMaxColors)
        let paletteToken = MediaArtworkAccent.paletteToken(for: palette)
        XCTAssertEqual(
            MediaArtworkAccent.paletteToken(for: MediaArtworkAccent.stickyPalette(from: nil)),
            paletteToken
        )
        MediaArtworkAccent.resetStickyAccentForTesting()
    }

    func test_uiStyleLock_flushWingGeometry() {
        XCTAssertEqual(IslandFlushWingStyle.width, 100)
        XCTAssertEqual(IslandFlushWingStyle.height, 34)
        XCTAssertEqual(IslandFlushWingStyle.horizontalPadding, 10)
        // bare 内容：外缘 = 壳层统一外边距，贴刘海侧 = 2pt。
        XCTAssertEqual(IslandFlushWingStyle.bareContentPadding(side: .leading).leading, IslandChrome.contentHorizontal)
        XCTAssertEqual(IslandFlushWingStyle.bareContentPadding(side: .leading).trailing, IslandChrome.wingTipNotchSideGap)
        XCTAssertEqual(IslandFlushWingStyle.bareContentPadding(side: .trailing).leading, IslandChrome.wingTipNotchSideGap)
        XCTAssertEqual(IslandFlushWingStyle.bareContentPadding(side: .trailing).trailing, IslandChrome.contentHorizontal)
        XCTAssertEqual(IslandFlushWingStyle.iconLabelSpacing, 8)
        XCTAssertEqual(IslandFlushWingStyle.bareContentSpacerMin, 6)
        XCTAssertEqual(IslandFlushWingStyle.outerBottomRadius, 14)
    }

    func test_uiStyleLock_focusCountUpButton() {
        XCTAssertEqual(FocusTimerCountUpButtonLayout.height, 26)
        XCTAssertEqual(FocusTimerCountUpButtonLayout.horizontalPadding, 10)
        XCTAssertEqual(FocusTimerCountUpButtonLayout.iconSide, 14)
        XCTAssertEqual(FocusTimerCountUpButtonLayout.iconTitleGap, 5)
        XCTAssertEqual(FocusTimerCountUpButtonLayout.forbiddenFixedWidth, 88)
        XCTAssertEqual(FocusTimerCountUpButtonLayout.titleFont.pointSize, 12, accuracy: 0.01)
    }

    func test_uiStyleLock_focusCompactMetrics() {
        XCTAssertEqual(FocusTimerCompactMetrics.progressRingDiameter, 22)
        XCTAssertEqual(FocusTimerCompactMetrics.progressRingLineWidth, 2.5, accuracy: 0.01)
        XCTAssertEqual(FocusTimerCompactMetrics.progressRingIconPointSize, 9)
        // 不再有 standbyTopNudge：待命内容（倒计时 / 正计时）一律在岛内垂直居中。
    }

    func test_uiStyleLock_islandChromeContent() {
        XCTAssertEqual(IslandChrome.contentHorizontal, 7)
        XCTAssertEqual(IslandChrome.contentBottom, 7)
        XCTAssertEqual(IslandChrome.topEdgeSealHeight, 2)
        XCTAssertEqual(IslandChrome.compactTipTopInset, 0)
        XCTAssertEqual(IslandChrome.compactTipBottom, 4)
        XCTAssertEqual(IslandChrome.shortTipBottom, 6)
        XCTAssertEqual(IslandChrome.preparedWingWidth, 98)
        XCTAssertEqual(IslandChrome.dualFlushLeftWingWidth, 100)
        XCTAssertEqual(IslandChrome.dualFlushCompactWingWidth, 96)
        XCTAssertEqual(IslandChrome.wingTipNotchSideGap, 2, "两翼内容与刘海间距 = 2pt（贴而不死）")
        // 中空 = 刘海宽；1pt 缝在翼内定宽+clipped，勿再抬中空（会议 fixedSize 不得吃缝）。
        XCTAssertEqual(
            IslandChrome.wingTipCenterClearWidth(notchWidth: 172, isCapsulePresentation: false),
            172,
            accuracy: 0.5
        )
        XCTAssertEqual(
            IslandChrome.wingTipCenterClearWidth(notchWidth: 172, isCapsulePresentation: true),
            0,
            accuracy: 0.5
        )
        XCTAssertEqual(
            IslandChrome.capsuleWingTipCenterGap,
            32,
            accuracy: 0.01,
            "胶囊态同壳两簇中缝 32pt（左右两簇之间要有看得见的黑距）"
        )
    }

    /// 浏览器播放源一律不认（PRODUCT §5.2）。
    func test_mediaPlaybackSourcePolicy_browsersAreRejected() {
        // 主流浏览器正式版 + 变体
        let browserIDs = [
            "com.apple.Safari",
            "com.apple.SafariTechnologyPreview",
            "com.apple.WebKit.WebContent",
            "com.google.Chrome",
            "com.google.Chrome.beta",
            "com.google.Chrome.canary",
            "com.microsoft.edgemac",
            "com.microsoft.edgemac.Beta",
            "org.mozilla.firefox",
            "org.mozilla.nightly",
            "com.brave.Browser",
            "company.thebrowser.Arc",
            "com.operasoftware.Opera",
            "com.vivaldi.Vivaldi",
            "org.chromium.Chromium",
            "com.tencent.qqbrowserappmac",
            "com.tencent.QQBrowser",
            "com.qihoo.360browser"
        ]
        for id in browserIDs {
            XCTAssertTrue(
                MediaPlaybackSourcePolicy.isBrowser(bundleIdentifier: id),
                "浏览器来源必须被拒：\(id)"
            )
        }

        // 应用名兜底：id 认不出时靠名称
        XCTAssertTrue(
            MediaPlaybackSourcePolicy.isBrowser(bundleIdentifier: nil, applicationName: "Google Chrome"),
            "应用名含 chrome 须判浏览器"
        )
        XCTAssertTrue(
            MediaPlaybackSourcePolicy.isBrowser(bundleIdentifier: nil, applicationName: "QQ浏览器"),
            "应用名含「浏览器」须判浏览器"
        )

        // 音乐 App 不得误伤
        let musicIDs = [
            "com.apple.Music",
            "com.spotify.client",
            "com.apple.podcasts",
            "com.tencent.QQMusicMac",
            "com.netease.163music"
        ]
        for id in musicIDs {
            XCTAssertFalse(
                MediaPlaybackSourcePolicy.isBrowser(bundleIdentifier: id),
                "音乐 App 不得被判成浏览器：\(id)"
            )
        }
        XCTAssertFalse(
            MediaPlaybackSourcePolicy.isBrowser(bundleIdentifier: nil, applicationName: "Music"),
            "应用名 Music 不得误判"
        )
        XCTAssertFalse(
            MediaPlaybackSourcePolicy.isBrowser(bundleIdentifier: nil, applicationName: nil),
            "空来源不得判浏览器"
        )
    }

    func test_uiStyleLock_standbyControlChrome() {
        XCTAssertEqual(IslandStandbyControlChrome.visualDiameter, 26)
        XCTAssertEqual(IslandStandbyControlChrome.hitPad, 10)
        XCTAssertEqual(IslandStandbyControlChrome.symbolPointSize, 9)
        XCTAssertGreaterThan(
            IslandStandbyControlChrome.hitPad,
            0,
            "命中外扩须存在；视觉直径改动与 hitPad 须分开审"
        )
    }

    @MainActor
    func test_uiStyleLock_islandMotion() {
        XCTAssertTrue(IslandMotion.expandAnimationEnabled)
        XCTAssertNotNil(IslandMotion.expandSpring(animationSpeed: 1.0, isCapsule: false))
        XCTAssertNotNil(IslandMotion.expandWidthAnimation(animationSpeed: 1.5, isCapsule: true))
        XCTAssertNotNil(IslandMotion.expandHeightAnimation(animationSpeed: 1.0))
        // 宽轴弹簧可抖；高轴零回弹 + 整壳/内容禁竖向 scale。
        XCTAssertEqual(IslandMotion.expandDurationAt1x, 0.45, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.collapseDurationAt1x, 0.30, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandSpringMass, 1.0, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandSpringStiffness, 100.0, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandSpringDamping, 11.0, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandWidthCurveX1, 0.2, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandWidthCurveY1, 0.9, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandWidthCurveX2, 0.32, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandWidthCurveY2, 1.08, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandHeightCurveX1, 0.40, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandHeightCurveY1, 0.0, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandHeightCurveX2, 0.20, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandHeightCurveY2, 1.0, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandResponseAt1x, 0.45, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.expandDamping, 0.80, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.morphResponseAt1x, 0.70, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.morphDamping, 1.0, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.collapseContentHoldAt1x, 0.02, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.contentFadeAt1x, 0.32, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.contentRevealScale, 1.0, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.launchShellMorphSuppressNanoseconds, 1_500_000_000)
        XCTAssertEqual(
            IslandMotion.collapseContentHoldNanoseconds(animationSpeed: 1.0),
            20_000_000
        )
        XCTAssertEqual(
            IslandMotion.collapseContentHoldNanoseconds(animationSpeed: 1.5),
            20_000_000
        )
        // 门闩默认关；解禁由 ContentView onAppear 调度，勿在单测里误开成常开。
        IslandLaunchShellMorphGate.shared.resetForTests()
        XCTAssertFalse(IslandLaunchShellMorphGate.shared.allowsMorph)
        XCTAssertEqual(IslandMotion.capsuleCollapsedScale, 1.0, accuracy: 0.001)
        XCTAssertEqual(IslandMotion.notchCollapsedScale, 1.0, accuracy: 0.001)
        XCTAssertEqual(
            IslandMotion.shellScale(isExpanded: false, isCapsule: true),
            IslandMotion.capsuleCollapsedScale,
            accuracy: 0.001
        )
        XCTAssertEqual(
            IslandMotion.shellScale(isExpanded: true, isCapsule: true),
            1.0,
            accuracy: 0.001
        )
        // 收起后宽轴收尾：isAnimating 期间禁 snap（防收缩态先跳一下）。
        let driver = IslandShellSpringDriver()
        XCTAssertFalse(driver.isAnimating)
        driver.animate(
            fromWidth: 380,
            fromHeight: 120,
            toWidth: 200,
            toHeight: 33,
            duration: 0.30
        )
        XCTAssertTrue(driver.isAnimating)
        driver.snap(width: 200, height: 33)
        XCTAssertFalse(driver.isAnimating)
        XCTAssertEqual(
            IslandMotion.shellScale(isExpanded: false, isCapsule: false),
            1.0,
            accuracy: 0.001
        )
    }

    func test_uiStyleLock_capsulePresentation() {
        XCTAssertEqual(IslandCapsulePresentation.topGap, 4, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.dualWingCenterGap, 4, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.expandedContentInset, 16, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.cornerRadiusFloor, 28, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.syntheticNotchHeight, 36, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.idleHoverOutsetX, 28, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.idleHoverOutsetY, 10, accuracy: 0.01)
        XCTAssertEqual(
            IslandChrome.preparedDualFlushPanelSize(
                notchWidth: 200,
                notchHeight: 36,
                isCapsulePresentation: true
            ).width,
            IslandChrome.dualFlushLeftWingWidth * 2 + IslandCapsulePresentation.dualWingCenterGap,
            accuracy: 0.5
        )
        XCTAssertGreaterThan(
            IslandCapsulePresentation.expandedContentInset,
            IslandChrome.contentBottom
        )
        XCTAssertGreaterThan(
            IslandCapsulePresentation.cornerRadiusFloor,
            CGFloat(IslandSettings.Defaults.bottomCornerRadius)
        )
    }

    // MARK: - island-chrome-double-padding

    func test_islandChromeDoublePadding_contentBottomMatchesHorizontal() {
        // 壳层左右与底同值；内容根再加 padding 即叠两层（规则：根视图禁止外圈 padding）。
        XCTAssertEqual(IslandChrome.contentBottom, IslandChrome.contentHorizontal)
        XCTAssertEqual(IslandChrome.horizontalInsetTotal, IslandChrome.contentHorizontal * 2)
        XCTAssertGreaterThan(IslandChrome.contentBottom, 0)
    }

    /// 展开 hugs：live VM 优先于 overlay 快照，避免媒体黑底卡在预备下限留下大块下边空。
    func test_islandChromeDoublePadding_expandedBodySizePrefersLiveViewModel() {
        let live = CGSize(width: 334, height: 128)
        let staleFloor = MediaExpandedContentSize.panelSize()
        XCTAssertGreaterThan(staleFloor.height, live.height)
        let resolved = IslandPanelSizing.resolvedExpandedBodySize(
            livePanelSize: live,
            overlaySnapshot: staleFloor
        )
        XCTAssertEqual(resolved, live)
        // 媒体展开底距专用收紧（小于通用 contentBottom）；预览与真机同令牌。
        XCTAssertEqual(MediaPreviewChrome.expandedBottom, MediaExpandedContentSize.bottomInset)
        XCTAssertLessThan(MediaExpandedContentSize.bottomInset, IslandChrome.contentBottom)
        XCTAssertEqual(
            MediaExpandedContentSize.panelSize().height,
            MediaExpandedContentSize.topInset(notchHeight: MediaExpandedContentSize.fallbackNotchHeight)
                + MediaExpandedContentSize.minContentHeight
                + MediaExpandedContentSize.bottomInset,
            accuracy: 0.5
        )
        // Preference 未到时才回退快照。
        XCTAssertEqual(
            IslandPanelSizing.resolvedExpandedBodySize(
                livePanelSize: .zero,
                overlaySnapshot: staleFloor
            ),
            staleFloor
        )
    }

    func test_islandChromeDoublePadding_tokensAreFixed() {
        // 左右 / 底是固定令牌；改数须有意为之，并同步本用例。
        XCTAssertEqual(IslandChrome.contentHorizontal, 7)
        XCTAssertEqual(IslandChrome.contentBottom, 7)
        XCTAssertEqual(IslandChrome.compactTipTopInset, 0)
        XCTAssertEqual(IslandChrome.compactTipBottom, 4)
        XCTAssertEqual(IslandChrome.shortTipBottom, 6)
        XCTAssertLessThan(IslandChrome.compactTipBottom, IslandChrome.contentBottom)
        XCTAssertLessThan(IslandChrome.shortTipBottom, IslandChrome.contentBottom)
    }

    func test_islandChromeDoublePadding_surfaceInsetsLockHorizontalAndBottom() {
        let notchH: CGFloat = 32
        let expanded = IslandChrome.insets(for: .expanded, notchHeight: notchH)
        let wing = IslandChrome.insets(for: .notchWingTip, notchHeight: notchH)
        let shortTip = IslandChrome.insets(for: .shortBelowNotchTip, notchHeight: notchH)
        let notice = IslandChrome.insets(for: .notice, notchHeight: notchH)
        let orb = IslandChrome.insets(for: .notchRightOrb, notchHeight: notchH)
        let dualFlush = IslandChrome.insets(for: .dualFlush, notchHeight: notchH)

        // 展开 / 翼 / 短 tip / 普通通知：左右边距同一固定令牌。
        for insets in [expanded, wing, shortTip, notice] {
            XCTAssertEqual(insets.horizontal, IslandChrome.contentHorizontal)
        }
        // 双槽贴刘海 / 圆岛：零 inset，勿叠 tip 边距把内容挤没。
        XCTAssertEqual(dualFlush.top, 0)
        XCTAssertEqual(dualFlush.bottom, 0)
        XCTAssertEqual(dualFlush.horizontal, 0)

        XCTAssertEqual(expanded.bottom, IslandChrome.contentBottom)
        XCTAssertEqual(notice.bottom, IslandChrome.contentBottom)
        // 翼 tip 真岛底距 0（高=音乐收起）；compactTipBottom 仅样张等遗留，禁叠进真岛。
        XCTAssertEqual(wing.bottom, 0, accuracy: 0.01)
        XCTAssertEqual(wing.top, IslandChrome.compactTipTopInset)
        XCTAssertEqual(IslandChrome.compactTipBottom, 4, accuracy: 0.01)
        XCTAssertEqual(shortTip.bottom, IslandChrome.shortTipBottom)
        XCTAssertNotEqual(wing.bottom, IslandChrome.contentBottom)
        XCTAssertNotEqual(shortTip.bottom, IslandChrome.contentBottom)
        // 「已复制」圆岛：内容自撑 Ø32，壳层零 inset。
        XCTAssertEqual(orb.top, 0)
        XCTAssertEqual(orb.bottom, 0)
        XCTAssertEqual(orb.horizontal, 0)
    }

    /// 满岛翼 tip 内容翼宽必须 == 壳层预备翼宽。
    /// 网络 tip 曾硬编码 104、壳层按 98 预备 → 裁切/空边（2026-11-23）。
    func test_islandChromeDoublePadding_wingTipCardsMatchPreparedWingWidth() {
        let defaultWing = IslandChrome.preparedWingWidth
        let meetingWing = IslandChrome.preparedMeetingWingWidth
        let networkWing = IslandChrome.preparedNetworkLinkWingWidth
        XCTAssertEqual(defaultWing, 98)
        XCTAssertEqual(meetingWing, 56)
        XCTAssertEqual(networkWing, 84)
        XCTAssertLessThan(meetingWing, defaultWing)
        XCTAssertLessThan(networkWing, defaultWing)
        XCTAssertEqual(NetworkLinkNoticeCard.liveWingWidth, networkWing)
        XCTAssertEqual(MacBatteryNoticeCard.liveWingWidth, defaultWing)
        XCTAssertEqual(SystemFocusNoticeCard.liveWingWidth, defaultWing)
        XCTAssertEqual(MeetingIslandCardView.liveWingWidth, meetingWing)
        XCTAssertEqual(
            PeripheralBatteryNoticeCard.liveWingWidth,
            IslandChrome.preparedPeripheralWingWidth
        )

        let notchW: CGFloat = 179
        let notchH: CGFloat = 32
        let centerClear = IslandChrome.wingTipCenterClearWidth(
            notchWidth: notchW,
            isCapsulePresentation: false
        )
        XCTAssertEqual(centerClear, max(notchW, 110), accuracy: 0.5)
        XCTAssertEqual(IslandChrome.wingTipNotchSideGap, 2, "两翼内容与刘海间距 = 2pt（贴而不死）")
        let contentW = networkWing * 2 + centerClear
        let prepared = IslandChrome.preparedWingTipPanelSize(
            notchWidth: notchW,
            notchHeight: notchH,
            wingWidth: networkWing
        )
        XCTAssertEqual(
            prepared.width,
            contentW + IslandChrome.horizontalInsetTotal,
            accuracy: 0.5,
            "预备面板宽 = 内容(翼×2+刘海) + chrome；刘海侧 1pt 在翼内 padding，不抬中空"
        )

        let net = IslandNoticePayload.networkWifiConnected(
            .init(id: "n", kind: .wifiConnected, title: "Wi‑Fi")
        )
        XCTAssertFalse(net.usesCompactPeripheralWing)
        XCTAssertTrue(net.usesNetworkLinkWing)
        XCTAssertTrue(net.usesNotchWingChrome)
    }

    /// 外设满岛翼 tip：外缘只计壳层 horizontal 一次；预备宽 = 内容宽 + horizontalInsetTotal。
    /// 卡根再叠一层外缘 padding = 左右空档过大；
    /// 右翼不占满 wingWidth 时 HStack+.frame 居中，左右外缘再空一截（2026-11-23）。
    func test_islandChromeDoublePadding_peripheralWingTipOuterInsetIsChromeOnly() {
        let notchW: CGFloat = 160
        let notchH: CGFloat = 32
        let wingInsets = IslandChrome.insets(for: .notchWingTip, notchHeight: notchH)
        XCTAssertEqual(wingInsets.horizontal, IslandChrome.contentHorizontal)

        let wingW = IslandChrome.preparedPeripheralWingWidth
        // 左右各占满一翼：子宽必须等于 totalWidth，禁止右翼 fixedSize 欠宽导致居中空边。
        let centerClear = IslandChrome.wingTipCenterClearWidth(
            notchWidth: notchW,
            isCapsulePresentation: false
        )
        let contentW = wingW + centerClear + wingW
        XCTAssertEqual(contentW, wingW * 2 + max(notchW, 110), accuracy: 0.5)
        let prepared = IslandChrome.preparedWingTipPanelSize(
            notchWidth: notchW,
            notchHeight: notchH,
            wingWidth: wingW
        )
        XCTAssertEqual(
            prepared.width,
            contentW + IslandChrome.horizontalInsetTotal,
            accuracy: 0.5,
            "预备面板已含左右 chrome；卡内禁止再叠外缘 padding"
        )
        // dualFlush bare 内边距按侧别：外缘 = 壳层统一外边距，贴刘海侧 = 翼 tip 刘海侧间距（2pt）。
        let leadingBare = IslandFlushWingStyle.bareContentPadding(side: .leading)
        let trailingBare = IslandFlushWingStyle.bareContentPadding(side: .trailing)
        XCTAssertEqual(leadingBare.leading, IslandChrome.contentHorizontal)
        XCTAssertEqual(leadingBare.trailing, IslandChrome.wingTipNotchSideGap)
        XCTAssertEqual(trailingBare.leading, IslandChrome.wingTipNotchSideGap)
        XCTAssertEqual(trailingBare.trailing, IslandChrome.contentHorizontal)

        let peripheral = IslandNoticePayload.peripheralConnected(
            BatteryPeripheralNotice(
                id: "pad.test",
                deviceID: "d",
                deviceName: "Mouse",
                kind: .mouse,
                percent: 51,
                threshold: 0,
                detail: "c"
            )
        )
        XCTAssertFalse(peripheral.usesNotchWingChrome, "接入走展开态大面板，不走贴刘海双翼")
        XCTAssertFalse(peripheral.usesCompactPeripheralWing)
        XCTAssertTrue(peripheral.usesExpandedNoticePanel)
    }

    func test_islandChrome_meetingUsesNotchWing_copiedUsesRightOrb() {
        // 会议 / AI / 久坐 / 取色 / 框选：左右翼贴刘海；「已复制」为刘海右侧圆岛。
        let meeting = IslandNoticePayload.meetingLead(meetingID: "test-meeting")
        let aiUsage = IslandNoticePayload.aiUsageAlert(
            id: "aiUsage.test",
            providerName: "Cursor",
            remainingPercent: 40,
            stage: .warning,
            resetsAt: Date().addingTimeInterval(9 * 3600)
        )
        let move = IslandNoticePayload.moveReminder(
            .init(id: "move.test", activeMinutes: 30, restMinutes: 2)
        )
        let copied = IslandNoticePayload.clipboardCaptureHint(
            id: "copy.test",
            text: "已复制",
            symbol: "doc.on.doc"
        )
        XCTAssertTrue(meeting.usesNotchWingChrome)
        XCTAssertFalse(meeting.usesShortBelowNotchChrome)
        XCTAssertTrue(aiUsage.usesNotchWingChrome)
        XCTAssertFalse(aiUsage.usesShortBelowNotchChrome)
        XCTAssertTrue(move.usesNotchWingChrome)
        XCTAssertFalse(move.usesShortBelowNotchChrome)
        XCTAssertTrue(IslandNoticePayload.colorPickTip.usesNotchWingChrome)
        XCTAssertFalse(IslandNoticePayload.colorPickTip.usesShortBelowNotchChrome)
        XCTAssertTrue(IslandNoticePayload.ocrSelectTip.usesNotchWingChrome)
        XCTAssertFalse(IslandNoticePayload.ocrSelectTip.usesShortBelowNotchChrome)
        XCTAssertFalse(copied.usesNotchWingChrome)
        XCTAssertFalse(copied.usesShortBelowNotchChrome)
        XCTAssertTrue(copied.usesNotchRightOrbChrome)
    }

    /// AI 额度右翼重置文案三档。
    func test_aiUsageResetCountdown_tiersMatchSpec() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertEqual(
            AIUsageIslandCardView.resetCountdownText(now.addingTimeInterval(14 * 86_400), now: now),
            "重置 14d 后"
        )
        XCTAssertEqual(
            AIUsageIslandCardView.resetCountdownText(now.addingTimeInterval(9 * 3600), now: now),
            "重置 9h 后"
        )
        XCTAssertEqual(
            AIUsageIslandCardView.resetCountdownText(now.addingTimeInterval(47 * 60), now: now),
            "47m 重置"
        )
        // 边界：恰 24h → 小时档；恰 1h → 分钟档。
        XCTAssertEqual(
            AIUsageIslandCardView.resetCountdownText(now.addingTimeInterval(24 * 3600), now: now),
            "重置 24h 后"
        )
        XCTAssertEqual(
            AIUsageIslandCardView.resetCountdownText(now.addingTimeInterval(3600), now: now),
            "60m 重置"
        )
    }

    func test_meetingLead_keepsExpandedWithoutHover() {
        // 会前提示常驻到入会/结束；移开指针不得 hoverEnd 收岛。
        let meeting = IslandNoticePayload.meetingLead(meetingID: "test-meeting")
        XCTAssertTrue(meeting.keepsExpandedWithoutHover)
        XCTAssertNil(meeting.autoDismissNanoseconds)
    }

    /// meeting-join-wrong-calendar-url：EventKit 日程页不得盖住备注里的真入会链。
    func test_meetingJoinLink_prefersConferenceURLOverCalendarEventPage() {
        let calendarPage = URL(string: "https://www.google.com/calendar/event?eid=abc123")!
        let zoom = URL(string: "https://zoom.us/j/123456789?pwd=secret")!
        XCTAssertTrue(MeetingLinkDetector.isLikelyCalendarEventPage(calendarPage))
        XCTAssertFalse(MeetingLinkDetector.isLikelyCalendarEventPage(zoom))

        let target = MeetingLinkDetector.detect(
            location: nil,
            notes: "Join Zoom: \(zoom.absoluteString)",
            url: calendarPage
        )
        XCTAssertEqual(target?.platform, .zoom)
        XCTAssertEqual(target?.sourceURL.host, "zoom.us")
        XCTAssertEqual(target?.openURL.scheme, "zoommtg")
        XCTAssertTrue(target?.openURL.absoluteString.contains("confno=123456789") == true)

        // 仅日程页、无会议链 → 不入会（禁止打开 Google 日历页冒充 Join）。
        XCTAssertNil(
            MeetingLinkDetector.detect(location: nil, notes: nil, url: calendarPage)
        )

        // 钉钉：保留原 https，勿换成无会议号的通用 conference 深链。
        let ding = URL(string: "https://meeting.dingtalk.com/j/abcdef")!
        let dingTarget = MeetingLinkDetector.detect(location: nil, notes: nil, url: ding)
        XCTAssertEqual(dingTarget?.platform, .dingTalk)
        XCTAssertEqual(dingTarget?.openURL, ding)
    }

    /// meeting-join-wrong-calendar-url：Outlook / iCloud 日程页也须识别并跳过。
    func test_meetingJoinLink_skipsOutlookAndICloudCalendarPages() {
        let outlook = URL(string: "https://outlook.office.com/calendar/item/AAMkAGI")!
        let outlook365 = URL(string: "https://outlook.office365.com/owa/?itemid=abc")!
        let live = URL(string: "https://outlook.live.com/calendar/0/deeplink/compose")!
        let icloud = URL(string: "https://www.icloud.com/calendar/event/abc")!
        let googleHost = URL(string: "https://calendar.google.com/calendar/u/0/r/eventedit/abc")!

        for page in [outlook, outlook365, live, icloud, googleHost] {
            XCTAssertTrue(
                MeetingLinkDetector.isLikelyCalendarEventPage(page),
                "须识别为日程页: \(page.host ?? "")"
            )
            XCTAssertNil(
                MeetingLinkDetector.detect(location: nil, notes: nil, url: page),
                "仅日程页不得冒充入会: \(page.host ?? "")"
            )
        }

        let meet = URL(string: "https://meet.google.com/abc-defg-hij")!
        let fromOutlook = MeetingLinkDetector.detect(
            location: meet.absoluteString,
            notes: nil,
            url: outlook
        )
        XCTAssertEqual(fromOutlook?.platform, .googleMeet)
        XCTAssertEqual(fromOutlook?.openURL, meet)
    }

    /// meeting-join-wrong-calendar-url：location 里的腾讯会优先于 EventKit 日程 url。
    func test_meetingJoinLink_locationTencentBeatsCalendarURL() {
        let calendarPage = URL(string: "https://www.google.com/calendar/event?eid=xyz")!
        let tencent = URL(string: "https://meeting.tencent.com/dm/AbCdEfGh?meeting_code=123456789")!
        let target = MeetingLinkDetector.detect(
            location: "腾讯会议 \(tencent.absoluteString)",
            notes: nil,
            url: calendarPage
        )
        XCTAssertEqual(target?.platform, .tencentMeeting)
        XCTAssertEqual(target?.sourceURL.host, "meeting.tencent.com")
        XCTAssertNotEqual(target?.openURL.host, "www.google.com")
        XCTAssertFalse(
            MeetingLinkDetector.isLikelyCalendarEventPage(target!.openURL),
            "入会 openURL 不得仍是日程页"
        )
    }

    /// meeting-join-wrong-calendar-url：notes 泛型 https 可用；EventKit url 泛型日程页不可。
    func test_meetingJoinLink_genericOnlyFromTextNotCalendarURL() {
        let calendarPage = URL(string: "https://www.google.com/calendar/event?eid=only")!
        let genericJoin = URL(string: "https://example.com/room/42")!

        XCTAssertNil(
            MeetingLinkDetector.detect(location: nil, notes: nil, url: calendarPage),
            "日程页不得当 generic 入会"
        )

        let fromNotes = MeetingLinkDetector.detect(
            location: nil,
            notes: "网页会：\(genericJoin.absoluteString)",
            url: calendarPage
        )
        XCTAssertEqual(fromNotes?.platform, .generic)
        XCTAssertEqual(fromNotes?.openURL, genericJoin)

        // 已知平台须压过同场 notes 里的泛型链接。
        let zoom = URL(string: "https://zoom.us/j/999888777")!
        let preferKnown = MeetingLinkDetector.detect(
            location: nil,
            notes: "\(genericJoin.absoluteString)\n\(zoom.absoluteString)",
            url: calendarPage
        )
        XCTAssertEqual(preferKnown?.platform, .zoom)
    }

    /// capsule-idle：日历空 tick 不得清掉 lab.meeting 样张（否则 tip 槽空壳→假刘海）；显式 testLab/入会才可清。
    @MainActor
    func test_capsuleIdleEmptyBlack_meetingLabSamplePreservesAgainstCalendarClear() {
        let session = MeetingLeadSession.shared
        session.resetForTests()
        defer { session.resetForTests() }

        XCTAssertFalse(session.isLabSampleActive)
        XCTAssertFalse(session.shouldPreserveAgainstCalendarClear(reason: "tick"))

        #if DEBUG
        session.debugPresentSample(urgency: .warning)
        XCTAssertTrue(session.isLabSampleActive)
        XCTAssertTrue(
            session.snapshot?.meetingID.hasPrefix(MeetingLeadSession.labMeetingIDPrefix) == true
        )
        XCTAssertTrue(session.shouldPreserveAgainstCalendarClear(reason: "tick"))
        XCTAssertTrue(session.shouldPreserveAgainstCalendarClear(reason: "meetingChanged"))
        XCTAssertTrue(session.shouldPreserveAgainstCalendarClear(reason: "init"))
        // 测试台自身替换 / 入会 / 保留窗结束：允许清。
        XCTAssertFalse(session.shouldPreserveAgainstCalendarClear(reason: "testLabClearAll"))
        XCTAssertFalse(session.shouldPreserveAgainstCalendarClear(reason: "joined"))
        XCTAssertFalse(session.shouldPreserveAgainstCalendarClear(reason: "leadTickEnded"))
        #else
        // Release 无 debugPresentSample；前缀契约仍钉死。
        XCTAssertEqual(MeetingLeadSession.labMeetingIDPrefix, "lab.meeting.")
        #endif
    }

    /// meeting-join-wrong-calendar-url：会话入会须打开 detector 解析出的链，而非日程页。
    @MainActor
    func test_meetingJoinLink_sessionOpensDetectorURLNotCalendarPage() {
        let session = MeetingLeadSession.shared
        session.resetForTests()
        IslandNoticeCenter.shared.dismiss(id: nil)
        defer {
            session.resetForTests()
            IslandNoticeCenter.shared.dismiss(id: nil)
        }

        let calendarPage = URL(string: "https://www.google.com/calendar/event?eid=session")!
        let zoomWeb = URL(string: "https://zoom.us/j/555666777?pwd=p")!
        let detected = MeetingLinkDetector.detect(
            location: nil,
            notes: zoomWeb.absoluteString,
            url: calendarPage
        )
        XCTAssertEqual(detected?.platform, .zoom)
        guard let join = detected else {
            XCTFail("须解析出 Zoom")
            return
        }

        var opened: [URL] = []
        session.openURLHandler = { url in
            opened.append(url)
            return true
        }

        let now = Date()
        session.publish(
            .init(
                meetingID: "m-join-url",
                title: "入会链验收",
                startDate: now.addingTimeInterval(5 * 60),
                endDate: now.addingTimeInterval(35 * 60),
                secondsToStart: 5 * 60,
                showJoin: true,
                showAuth: false,
                joinOpenURL: join.openURL,
                joinSourceURL: join.sourceURL,
                joinPlatform: join.logLabel
            ),
            reason: "testJoinURL"
        )
        session.joinFromNotice()

        XCTAssertEqual(opened.count, 1)
        XCTAssertEqual(opened.first?.scheme, "zoommtg")
        XCTAssertTrue(opened.first?.absoluteString.contains("confno=555666777") == true)
        XCTAssertFalse(opened.contains(calendarPage), "禁止打开 Google 日程页")
    }

    /// island-focus-steal：选时「正计时」宽自适应 + 文案区可点；禁写死 88 右侧虚空。
    func test_islandFocusSteal_pickingCountUpButtonFitsTitleHitArea() {
        let title = L10n.FocusTimer.countUpMode
        XCTAssertEqual(title, "正计时", "契约锚定中文三字文案")

        let width = FocusTimerCountUpButtonLayout.fittingWidth(title: title)
        let size = FocusTimerCountUpButtonLayout.fittingSize(title: title)

        XCTAssertEqual(size.height, FocusTimerCountUpButtonLayout.height, accuracy: 0.5)
        XCTAssertEqual(size.width, width, accuracy: 0.5)
        XCTAssertLessThan(
            width,
            FocusTimerCountUpButtonLayout.forbiddenFixedWidth - 4,
            "自适应宽须明显窄于曾写死的 88，否则右侧大片空白回归"
        )
        XCTAssertGreaterThan(
            width,
            FocusTimerCountUpButtonLayout.titleMinX + 20,
            "宽须盖住「正计时」文案，不能缩成仅图标"
        )

        // 图标中心可点。
        let iconX = FocusTimerCountUpButtonLayout.iconMinX
            + FocusTimerCountUpButtonLayout.iconSide / 2
        XCTAssertTrue(FocusTimerCountUpButtonLayout.containsTap(localX: iconX, title: title))

        // 文案带中点可点（用户反复踩坑：只图标有用、三字无反应）。
        let titleMidX = (
            FocusTimerCountUpButtonLayout.titleMinX
                + (width - FocusTimerCountUpButtonLayout.horizontalPadding)
        ) / 2
        XCTAssertTrue(
            FocusTimerCountUpButtonLayout.containsTitleTap(localX: titleMidX, title: title),
            "点「正计时」三字中部必须算命中"
        )
        XCTAssertTrue(FocusTimerCountUpButtonLayout.containsTap(localX: titleMidX, title: title))

        // 胶囊外缘外不可点（热区不虚胖）。
        XCTAssertFalse(FocusTimerCountUpButtonLayout.containsTap(localX: width + 2, title: title))
        XCTAssertFalse(
            FocusTimerCountUpButtonLayout.containsTitleTap(
                localX: FocusTimerCountUpButtonLayout.iconMinX + 2,
                title: title
            ),
            "图标带不算文案带"
        )
    }

    /// island-focus-steal：选时页打开时播放不得抢媒体大面板。
    func test_islandFocusSteal_pickingBlocksMediaCompactExpand() {
        XCTAssertTrue(
            MediaFocusPickingGate.shouldBlockMediaExpand(
                focusPhase: .picking,
                activePageID: FocusTimerWidget.manifest.id
            ),
            "专注选时 + 焦点页时须挡媒体悬停抢页"
        )
        XCTAssertFalse(
            MediaFocusPickingGate.shouldBlockMediaExpand(
                focusPhase: .countUp,
                activePageID: FocusTimerWidget.manifest.id
            ),
            "正计时进行中不走选时挡板"
        )
        XCTAssertFalse(
            MediaFocusPickingGate.shouldBlockMediaExpand(
                focusPhase: .picking,
                activePageID: MediaNowPlayingWidget.manifest.id
            ),
            "当前页是媒体时不挡"
        )
        XCTAssertFalse(
            MediaFocusPickingGate.shouldBlockMediaExpand(
                focusPhase: .picking,
                activePageID: nil
            )
        )
    }

    /// island-focus-steal：Hosting 同点下 DirectHit/按钮优先于可编辑外溢。
    func test_islandFocusSteal_hostingPrefersDirectControlOverEditable() {
        XCTAssertTrue(
            IslandHostingHitPolicy.prefersDirectControl(
                hasDirectControlUnderPoint: true,
                hasEditableUnderPoint: true
            ),
            "正计时 DirectHit 与分钟输入重叠时须点到按钮"
        )
        XCTAssertTrue(
            IslandHostingHitPolicy.prefersDirectControl(
                hasDirectControlUnderPoint: true,
                hasEditableUnderPoint: false
            )
        )
        XCTAssertFalse(
            IslandHostingHitPolicy.prefersDirectControl(
                hasDirectControlUnderPoint: false,
                hasEditableUnderPoint: true
            ),
            "无按钮时才轮到可编辑字段"
        )
        XCTAssertTrue(
            IslandHostingHitPolicy.prefersDirectControl(
                hasDirectControlUnderPoint: false,
                hasEditableUnderPoint: false
            )
        )
    }

    /// island-focus-steal：久坐常驻 tip 须 keepExpanded；可点区不得窄于预备双翼宽。
    func test_islandFocusSteal_moveReminderWingTipInteractiveFloor() {
        let move = IslandNoticePayload.moveReminder(
            .init(id: "move.focus", activeMinutes: 30, restMinutes: 2)
        )
        XCTAssertTrue(move.keepsExpandedWithoutHover)
        XCTAssertTrue(move.usesNotchWingChrome)
        XCTAssertEqual(move.autoDismissNanoseconds, UInt64(IslandTipDuration.defaultSeconds) * 1_000_000_000)
        XCTAssertEqual(move.preemptionRank, 50)

        let notchW: CGFloat = 179
        let notchH: CGFloat = 32
        let prepared = IslandChrome.preparedWingTipPanelSize(
            notchWidth: notchW,
            notchHeight: notchH
        )
        XCTAssertEqual(
            prepared.height,
            NotchGeometry.compactPanelHeight(notchHeight: notchH),
            accuracy: 0.5,
            "久坐翼 tip 预备高须跟音乐全岛"
        )
        // 内容贴排后壳宽 = 内容宽（Preference 上报）：可点区不得再把实测宽抬回预备双翼宽。
        let narrow = CGSize(width: notchW - 7, height: prepared.height - 5)
        let kept = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
            current: narrow,
            notchWidth: notchW,
            notchHeight: notchH,
            usesNotchWingChrome: true
        )
        XCTAssertEqual(kept.width, narrow.width, accuracy: 0.5, "实测宽不得被抬回预备宽（否则两侧空黑）")
        XCTAssertEqual(kept.height, narrow.height, accuracy: 0.5)

        let untouched = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
            current: CGSize(width: 200, height: 40),
            notchWidth: notchW,
            notchHeight: notchH,
            usesNotchWingChrome: false
        )
        XCTAssertEqual(untouched.width, 200, accuracy: 0.5)
    }

    /// focus-completed-clipped-by-notch：终局须翼 tip（顶 0），高=刘海，勿掉出刘海下沿。
    func test_focusCompletedClippedByNotch_topInsetClearsNotch() {
        let notchW: CGFloat = 160
        let notchH: CGFloat = 32
        let wingInsets = IslandChrome.insets(for: .notchWingTip, notchHeight: notchH)
        XCTAssertEqual(wingInsets.top, 0, accuracy: 0.5, "终局壳层须 notchWingTip 顶距 0")
        XCTAssertEqual(FocusTimerContentSize.completedPreviewTopInset, 0, accuracy: 0.5)
        XCTAssertEqual(
            FocusTimerContentSize.completedBottomInset,
            0,
            accuracy: 0.5,
            "终局底距须 0，禁止 compactTipBottom 把岛顶出刘海"
        )

        let completed = FocusTimerContentSize.panelSize(
            phase: .completed,
            notchHeight: notchH,
            notchWidth: notchW
        )
        let expandedPick = FocusTimerContentSize.panelSize(
            phase: .picking,
            notchHeight: notchH,
            notchWidth: notchW
        )
        let expected = IslandChrome.preparedFocusCompletedPanelSize(
            notchWidth: notchW + FocusTimerContentSize.completedCenterExtra,
            notchHeight: notchH
        )
        XCTAssertEqual(completed.width, expected.width, accuracy: 0.5)
        XCTAssertEqual(completed.height, expected.height, accuracy: 0.5)
        XCTAssertEqual(
            completed.height,
            NotchGeometry.compactPeninsulaPanelHeight(notchHeight: notchH),
            accuracy: 0.5,
            "终局双翼半岛高须等于刘海齐平（不加全岛 +1pt）"
        )
        let wingTipH = IslandChrome.preparedWingTipPanelSize(
            notchWidth: notchW,
            notchHeight: notchH
        ).height
        XCTAssertEqual(
            wingTipH,
            NotchGeometry.compactPanelHeight(notchHeight: notchH),
            accuracy: 0.5,
            "翼 tip 全岛预备高须等于音乐收起高，禁止再叠 compactTipBottom"
        )
        XCTAssertGreaterThan(
            completed.height,
            wingTipH - 0.5,
            "半岛终局与全岛 tip 均刘海齐平，终局高不得矮于全岛 tip"
        )
        XCTAssertLessThan(
            completed.height,
            expandedPick.height - 20,
            "终局翼 tip 须明显矮于选时展开页，用户才能感到顶空消失"
        )
        XCTAssertEqual(FocusTimerContentSize.completedWingWidth, 120, accuracy: 0.5)
        XCTAssertEqual(FocusTimerContentSize.completedCenterExtra, 0, accuracy: 0.01, "终局内容贴刘海侧 2pt，不再额外加宽中空")
    }

    /// focus-timer-standby-side-margins：待命壳宽须与翼 tip 同一口径（外缘 contentHorizontal、贴刘海侧 2pt）。
    func test_focusTimerStandbySideMargins_trailingClearsCorner() {
        let notchW: CGFloat = 179
        let left: CGFloat = 44
        let right: CGFloat = 62
        let clear = IslandChrome.wingTipCenterClearWidth(
            notchWidth: notchW,
            isCapsulePresentation: false
        )
        XCTAssertEqual(
            NotchGeometry.standbyPanelWidth(left: left, right: right, notchWidth: notchW),
            left + right + clear
                + IslandChrome.wingTipNotchSideGap * 2
                + IslandChrome.contentHorizontal * 2,
            accuracy: 0.5,
            "外缘 = contentHorizontal，贴刘海侧 = 2pt；禁止左右各写一套 padding"
        )
        XCTAssertEqual(IslandChrome.wingTipNotchSideGap, 2, accuracy: 0.01)
        // 胶囊态（无刘海）：左右内容并成一颗，只留一道中缝。
        XCTAssertEqual(
            NotchGeometry.standbyPanelWidth(
                left: left,
                right: right,
                notchWidth: notchW,
                isCapsulePresentation: true
            ),
            left + right + IslandChrome.capsuleWingTipCenterGap + IslandChrome.contentHorizontal * 2,
            accuracy: 0.5
        )
        // 收缩态：左右翼等宽，翼宽以时长文案宽为准（并容下展开态 `+Nm` 芯片与结束钮）。
        let slot = NotchGeometry.focusTimerStandbySlotWidth(
            remainingSeconds: 1_500,
            extendStepMinutes: 5
        )
        let collapsed = NotchGeometry.focusTimerStandbyWidth(
            remainingSeconds: 1_500,
            extendStepMinutes: 5,
            notchWidth: notchW
        )
        XCTAssertEqual(
            collapsed,
            NotchGeometry.standbyPanelWidth(left: slot, right: slot, notchWidth: notchW),
            accuracy: 0.5
        )
        XCTAssertEqual(
            slot,
            IslandTextMetrics.width(
                of: FocusTimerFormatting.clock(1_500),
                fontSize: 15,
                weight: .semibold,
                design: .monospaced
            ),
            accuracy: 0.5,
            "默认步长下翼宽以时长宽为准"
        )
        // 展开态只换内容（左 `+Nm` 芯片 | 右结束钮），岛宽不变。
        XCTAssertEqual(
            NotchGeometry.focusTimerStandbyWidth(
                remainingSeconds: 1_500,
                extendStepMinutes: 5,
                notchWidth: notchW
            ),
            collapsed,
            accuracy: 0.5,
            "悬停展开不得缩放岛宽"
        )
    }

    /// focus-completed-countup-duration-wrong：正计时终局跟进行中墙钟，禁进位 `1h 12m`。
    func test_focusCompletedCountUpDuration_matchesRunningClock() {
        let countUpEnd = 1 * 3600 + 11 * 60 + 18
        XCTAssertEqual(
            FocusTimerFormatting.completedDurationLabel(elapsedSeconds: countUpEnd, kind: .countUp),
            FocusTimerFormatting.countUpClock(countUpEnd)
        )
        XCTAssertEqual(
            FocusTimerFormatting.completedDurationLabel(elapsedSeconds: countUpEnd, kind: .countUp),
            "01:11:18"
        )
        XCTAssertEqual(
            FocusTimerFormatting.completedDurationLabel(elapsedSeconds: 25 * 60 + 40, kind: .preset),
            "25m",
            "倒计时终局按整分向下取，不进位到下一分"
        )
        XCTAssertEqual(FocusTimerSnapshot.completedCountUpPreview.kind, .countUp)
        XCTAssertEqual(
            FocusTimerFormatting.completedDurationLabel(
                elapsedSeconds: FocusTimerSnapshot.completedCountUpPreview.elapsedSeconds,
                kind: FocusTimerSnapshot.completedCountUpPreview.kind
            ),
            "01:11:18"
        )
    }

    /// peripheral-wing-floor-meeting-width：外设窄翼可点区抬升须用 peripheral 预备宽，禁止抬成会议翼（否则左右空一边）。
    func test_peripheralWingFloorMeetingWidth_interactiveUsesCompactWing() {
        let notice = BatteryPeripheralNotice(
            id: "test.peripheral.floor",
            deviceID: "d-floor",
            deviceName: "Magic Mouse",
            kind: .mouse,
            percent: 42,
            threshold: 20,
            detail: "low"
        )
        let peripheral = IslandNoticePayload.peripheralLowBattery(notice)
        XCTAssertTrue(peripheral.usesNotchWingChrome)
        XCTAssertTrue(peripheral.usesCompactPeripheralWing)

        let slots = IslandNoticeSlots(secondary: peripheral)
        XCTAssertEqual(slots.resolvedLayout, .fullNotice(peripheral))
        XCTAssertTrue(slots.anyUsesNotchWingChrome)
        XCTAssertTrue(slots.anyUsesCompactPeripheralWing)
        XCTAssertEqual(slots.wingTipPreparedWingWidth, IslandChrome.preparedPeripheralWingWidth)

        let notchW: CGFloat = 160
        let notchH: CGFloat = 32
        let peripheralPrepared = IslandChrome.preparedWingTipPanelSize(
            notchWidth: notchW,
            notchHeight: notchH,
            wingWidth: IslandChrome.preparedPeripheralWingWidth
        )
        let meetingPrepared = IslandChrome.preparedWingTipPanelSize(
            notchWidth: notchW,
            notchHeight: notchH
        )
        XCTAssertLessThan(peripheralPrepared.width, meetingPrepared.width)

        // 内容贴排后可点区不再抬预备宽：实测宽原样保留（外设备备宽仍窄于会议预备宽）。
        let kept = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
            current: peripheralPrepared,
            notchWidth: notchW,
            notchHeight: notchH,
            usesNotchWingChrome: true,
            wingWidth: slots.wingTipPreparedWingWidth
        )
        XCTAssertEqual(kept.width, peripheralPrepared.width, accuracy: 0.5)
        XCTAssertLessThan(kept.width, meetingPrepared.width)

        let narrow = CGSize(width: notchW - 7, height: notchH)
        let rescued = IslandExpandedPanelPolicy.wingTipInteractivePanelSize(
            current: narrow,
            notchWidth: notchW,
            notchHeight: notchH,
            usesNotchWingChrome: true,
            wingWidth: IslandChrome.preparedPeripheralWingWidth
        )
        XCTAssertEqual(rescued.width, narrow.width, accuracy: 0.5)
        XCTAssertLessThan(rescued.width, meetingPrepared.width)
    }

    /// meeting-tip-preemption：会议 tip 在场时，次档不得整岛替换（改走副槽并排）。
    func test_meetingTipPreemption_blocksLowerPriorityWhileMeetingShowing() {
        let meeting = IslandNoticePayload.meetingLead(meetingID: "m1")
        let otherMeeting = IslandNoticePayload.meetingLead(meetingID: "m2")
        let copy = IslandNoticePayload.clipboardCaptureHint(
            id: "copy.test",
            text: "已复制",
            symbol: "doc.on.doc"
        )
        let exclusive = IslandNoticePayload.colorPickTip
        let move = IslandNoticePayload.moveReminder(
            .init(id: "move.preempt", activeMinutes: 30, restMinutes: 2)
        )

        XCTAssertEqual(meeting.preemptionRank, 100)
        XCTAssertEqual(move.preemptionRank, 50)
        XCTAssertEqual(copy.preemptionRank, 0)
        XCTAssertEqual(meeting.displayLane, .primary)
        XCTAssertEqual(copy.displayLane, .secondary)
        XCTAssertEqual(exclusive.displayLane, .exclusive)
        XCTAssertTrue(IslandNoticePreemption.shouldAccept(incoming: meeting, replacing: nil))
        XCTAssertTrue(IslandNoticePreemption.shouldAccept(incoming: meeting, replacing: copy))
        XCTAssertTrue(IslandNoticePreemption.shouldAccept(incoming: otherMeeting, replacing: meeting))
        XCTAssertTrue(IslandNoticePreemption.shouldAccept(incoming: meeting, replacing: meeting))
        // 旧单槽语义：次档不得整岛盖住主提示。
        XCTAssertFalse(IslandNoticePreemption.shouldAccept(incoming: copy, replacing: meeting))
        // 独占工具可清槽上岛。
        XCTAssertTrue(IslandNoticePreemption.shouldAccept(incoming: exclusive, replacing: meeting))
        // 短 C 可暂占粘性 C（久坐 park，复制上右翼）。
        XCTAssertTrue(IslandNoticePreemption.shouldAccept(incoming: copy, replacing: move))
        XCTAssertTrue(IslandNoticePreemption.shouldAccept(incoming: meeting, replacing: move))
        XCTAssertTrue(IslandNoticePreemption.shouldAccept(incoming: move, replacing: copy))
    }

    /// RAM 高压：窄翼 tip（左图标 / 右%）；盖住常驻；悬停双方钮。
    func test_islandNoticeDualSlots_ramPressureUsesDualFlushSolo() {
        let ram = IslandNoticePayload.ramPressure(
            .init(
                id: "resource.ram.test",
                ramUsedBytes: 28 * 1024 * 1024 * 1024,
                ramPercent: 96,
                topAppName: "Google Chrome",
                topAppBundleID: "com.google.Chrome",
                topAppMemoryBytes: 4_200 * 1024 * 1024
            )
        )
        XCTAssertEqual(ram.displayLane, .secondary)
        XCTAssertEqual(ram.autoDismissNanoseconds, UInt64(IslandTipDuration.defaultSeconds) * 1_000_000_000)
        XCTAssertFalse(ram.usesDualFlushSoloChrome)
        XCTAssertFalse(ram.usesDualFlushTrailingOnlyChrome)
        XCTAssertTrue(ram.usesNotchWingChrome)
        XCTAssertTrue(ram.keepsExpandedWithoutHover)
        XCTAssertTrue(ram.expandsDuringSettingsSession)
        XCTAssertEqual(L10n.ResourceMonitor.tipPercent(96), "96%")
        XCTAssertEqual(L10n.ResourceMonitor.manageTip, "打开进程树")
        XCTAssertEqual(RAMPressureNoticeCard.liveWingWidth, IslandChrome.preparedRAMPressureWingWidth)
        // 左图标框须与右百分比视觉同高（禁再缩 14/15）。
        XCTAssertEqual(RAMPressureNoticeCard.liveIconSide, 28)
        XCTAssertEqual(IslandChrome.preparedRAMPressureWingWidth, 40)
        XCTAssertGreaterThanOrEqual(
            IslandChrome.preparedRAMPressureWingWidth,
            RAMPressureNoticeCard.liveIconSide + IslandChrome.wingTipNotchSideGap
        )
        XCTAssertEqual(AIUsageIslandCardView.liveWingWidth, IslandChrome.preparedAIUsageWingWidth)
        XCTAssertEqual(MoveReminderNoticeCard.liveWingWidth, IslandChrome.preparedMoveReminderWingWidth)
        // 久坐：翼内居中 + 刘海侧 1pt 底缝；外缘只认壳层 contentHorizontal。
        XCTAssertEqual(IslandChrome.contentHorizontal, 7)
        XCTAssertEqual(IslandChrome.wingTipNotchSideGap, 2, "两翼内容与刘海间距 = 2pt（贴而不死）")
        XCTAssertEqual(IslandChrome.preparedMoveReminderWingWidth, 28)

        let solo = IslandNoticeSlotPolicy.applying(incoming: ram, to: IslandNoticeSlots())
        XCTAssertEqual(solo?.secondary?.id, ram.id)
        XCTAssertNil(solo?.primary)
        XCTAssertEqual(solo?.resolvedLayout, .fullNotice(ram))
        XCTAssertFalse(solo?.usesDualFlushChrome == true)
        XCTAssertFalse(solo?.usesDualFlushTrailingOnly == true)
        XCTAssertFalse(solo?.usesDualFlushCompactWings == true)
        XCTAssertTrue(solo?.anyUsesNotchWingChrome == true)
        XCTAssertEqual(solo?.wingTipPreparedWingWidth, IslandChrome.preparedRAMPressureWingWidth)
        XCTAssertTrue(solo?.anyKeepsExpandedWithoutHover == true)

        let meeting = IslandNoticePayload.meetingLead(meetingID: "m-with-ram")
        let withB = IslandNoticeSlotPolicy.applying(incoming: meeting, to: solo!)
        XCTAssertEqual(
            withB?.resolvedLayout,
            .fullNotice(ram),
            "D 满岛盖会议，不并排半岛"
        )
        XCTAssertEqual(withB?.primary?.id, meeting.id)
        XCTAssertFalse(withB?.usesDualFlushChrome == true)
        XCTAssertFalse(withB?.usesDualFlushCompactWings == true)
        XCTAssertTrue(withB?.anyUsesNotchWingChrome == true)
        XCTAssertFalse(withB?.usesDualFlushTrailingOnly == true)
    }

    /// 多条非专注 C：FIFO 排队，同时只展示一条；收起后出下一条。
    func test_islandNoticeDualSlots_secondaryTipsQueueFIFO() {
        let ai = IslandNoticePayload.aiUsageAlert(
            id: "ai.queue",
            providerName: "Cursor",
            remainingPercent: 8,
            stage: .warning,
            resetsAt: nil
        )
        let peripheral = IslandNoticePayload.peripheralConnected(
            .init(
                id: "bat.connect.queue",
                deviceID: "airpods-queue",
                deviceName: "AirPods",
                kind: .headphones,
                percent: 80,
                threshold: 0,
                detail: "已连接"
            )
        )
        XCTAssertEqual(ai.autoDismissNanoseconds, UInt64(IslandTipDuration.defaultSeconds) * 1_000_000_000)
        XCTAssertEqual(peripheral.autoDismissNanoseconds, UInt64(IslandTipDuration.defaultSeconds) * 1_000_000_000)

        let first = IslandNoticeSlotPolicy.applying(incoming: ai, to: IslandNoticeSlots())
        XCTAssertEqual(first?.secondary?.id, ai.id)
        XCTAssertTrue(first?.secondaryQueue.isEmpty == true)
        XCTAssertEqual(first?.resolvedLayout, .fullNotice(ai))

        let queued = IslandNoticeSlotPolicy.applying(incoming: peripheral, to: first!)
        XCTAssertEqual(queued?.secondary?.id, ai.id, "先到的继续展示")
        XCTAssertEqual(queued?.secondaryQueue.map(\.id), [peripheral.id])

        let next = IslandNoticeSlotPolicy.dismissing(id: ai.id, from: queued!)
        XCTAssertEqual(next.secondary?.id, peripheral.id)
        XCTAssertTrue(next.secondaryQueue.isEmpty)
        XCTAssertEqual(next.resolvedLayout, .fullNotice(peripheral))
    }

    /// 双槽：A 满岛；B+C 左右；多 C FIFO；独占清槽。
    func test_islandNoticeDualSlots_primarySecondaryAndExclusive() {
        let meeting = IslandNoticePayload.meetingLead(meetingID: "dual-m")
        let copy = IslandNoticePayload.clipboardCaptureHint(
            id: "copy.dual",
            text: "已复制",
            symbol: "doc.on.doc"
        )
        let move = IslandNoticePayload.moveReminder(
            .init(id: "move.dual", activeMinutes: 30, restMinutes: 2)
        )
        let exclusive = IslandNoticePayload.ocrSelectTip
        let otherMeeting = IslandNoticePayload.meetingLead(meetingID: "dual-m2")

        let withMeeting = IslandNoticeSlotPolicy.applying(
            incoming: meeting,
            to: IslandNoticeSlots()
        )
        XCTAssertEqual(withMeeting?.primary?.id, meeting.id)
        XCTAssertEqual(withMeeting?.resolvedLayout, .fullNotice(meeting))

        // B + 已复制 → 左会议右圆岛半岛
        let dual = IslandNoticeSlotPolicy.applying(incoming: copy, to: withMeeting!)
        XCTAssertEqual(dual?.primary?.id, meeting.id)
        XCTAssertEqual(dual?.secondary?.id, copy.id)
        XCTAssertEqual(
            dual?.resolvedLayout,
            .dual(left: .notice(meeting), right: .notice(copy))
        )
        XCTAssertFalse(dual?.anyUsesNotchRightOrbChrome == true)
        XCTAssertTrue(dual?.usesDualFlushWithRightOrb == true)

        // 久坐后来：复制仍展示，久坐入队（FIFO，不再靠 rank 盖掉）
        let moveQueued = IslandNoticeSlotPolicy.applying(incoming: move, to: dual!)
        XCTAssertEqual(moveQueued?.secondary?.id, copy.id)
        XCTAssertEqual(moveQueued?.secondaryQueue.map(\.id), [move.id])

        // 复制收起 → 久坐出队展示
        let restored = IslandNoticeSlotPolicy.dismissing(id: copy.id, from: moveQueued!)
        XCTAssertEqual(restored.secondary?.id, move.id)
        XCTAssertTrue(restored.secondaryQueue.isEmpty)

        // 另一场会议覆盖主槽，次槽保留。
        let swapped = IslandNoticeSlotPolicy.applying(incoming: otherMeeting, to: restored)
        XCTAssertEqual(swapped?.primary?.id, otherMeeting.id)
        XCTAssertEqual(swapped?.secondary?.id, move.id)

        // 独占清通知槽与 C 队列，专注旗标可保留
        var withFocus = swapped!
        withFocus.focusResident = true
        let cleared = IslandNoticeSlotPolicy.applying(incoming: exclusive, to: withFocus)
        XCTAssertEqual(cleared?.primary?.id, exclusive.id)
        XCTAssertNil(cleared?.secondary)
        XCTAssertTrue(cleared?.secondaryQueue.isEmpty == true)
        XCTAssertTrue(cleared?.focusResident == true)
        XCTAssertEqual(cleared?.resolvedLayout, .fullNotice(exclusive))

        XCTAssertNil(IslandNoticeSlotPolicy.applying(incoming: copy, to: cleared!))

        let afterExclusive = IslandNoticeSlotPolicy.dismissing(id: exclusive.id, from: cleared!)
        XCTAssertNil(afterExclusive.primary)
        XCTAssertTrue(afterExclusive.focusResident)
        XCTAssertEqual(afterExclusive.resolvedLayout, .fullFocus)
    }

    /// 专注 / 音乐常驻：独满岛或半岛；+D 满岛覆盖；D 没后 B/专注回原形态。
    func test_islandNoticeDualSlots_focusResidentLayouts() {
        let meeting = IslandNoticePayload.meetingLead(meetingID: "focus-m")
        let copy = IslandNoticePayload.clipboardCaptureHint(
            id: "copy.focus",
            text: "已复制",
            symbol: "doc.on.doc"
        )

        var focusOnly = IslandNoticeSlots(focusResident: true)
        XCTAssertEqual(focusOnly.resolvedLayout, .fullFocus)

        let focusCopy = IslandNoticeSlotPolicy.applying(incoming: copy, to: focusOnly)
        XCTAssertEqual(
            focusCopy?.resolvedLayout,
            .dual(left: .focus, right: .notice(copy))
        )
        XCTAssertTrue(focusCopy?.usesDualFlushWithRightOrb == true)

        let meetingFocus = IslandNoticeSlotPolicy.applying(
            incoming: meeting,
            to: IslandNoticeSlots(focusResident: true)
        )
        XCTAssertEqual(
            meetingFocus?.resolvedLayout,
            .dual(left: .notice(meeting), right: .focus)
        )

        // B 会议满岛中来已复制 → 半岛右翼；撤后会议回满岛
        let meetingOnly = IslandNoticeSlotPolicy.applying(incoming: meeting, to: IslandNoticeSlots())
        XCTAssertEqual(meetingOnly?.resolvedLayout, .fullNotice(meeting))
        let meetingCopy = IslandNoticeSlotPolicy.applying(incoming: copy, to: meetingOnly!)
        XCTAssertEqual(
            meetingCopy?.resolvedLayout,
            .dual(left: .notice(meeting), right: .notice(copy))
        )
        let meetingBack = IslandNoticeSlotPolicy.dismissing(id: copy.id, from: meetingCopy!)
        XCTAssertEqual(meetingBack.resolvedLayout, .fullNotice(meeting))

        // B 音乐 + 专注 → 左计时右音乐
        var mediaFocus = IslandNoticeSlots(focusResident: true, mediaResident: true)
        XCTAssertEqual(
            mediaFocus.resolvedLayout,
            IslandNoticeLayout.dual(left: .focus, right: .media)
        )
        XCTAssertTrue(mediaFocus.usesDualFlushChrome)

        // 两翼已满时来已复制 → 不挤；撤后半岛不变
        let mediaFocusCopy = IslandNoticeSlotPolicy.applying(incoming: copy, to: mediaFocus)
        XCTAssertEqual(
            mediaFocusCopy?.resolvedLayout,
            IslandNoticeLayout.dual(left: .focus, right: .media)
        )
        XCTAssertTrue(mediaFocusCopy?.focusResident == true)
        let mediaFocusBack = IslandNoticeSlotPolicy.dismissing(id: copy.id, from: mediaFocusCopy!)
        XCTAssertEqual(
            mediaFocusBack.resolvedLayout,
            IslandNoticeLayout.dual(left: .focus, right: .media)
        )

        // 会议 + 专注，来已复制 → 两翼已满不挤
        let meetingFocusCopy = IslandNoticeSlotPolicy.applying(incoming: copy, to: meetingFocus!)
        XCTAssertEqual(
            meetingFocusCopy?.resolvedLayout,
            IslandNoticeLayout.dual(left: .notice(meeting), right: .focus)
        )
        let meetingFocusBack = IslandNoticeSlotPolicy.dismissing(id: copy.id, from: meetingFocusCopy!)
        XCTAssertEqual(
            meetingFocusBack.resolvedLayout,
            IslandNoticeLayout.dual(left: .notice(meeting), right: .focus)
        )

        // 会议 + 播放 → 左音乐右会议
        var meetingMedia = IslandNoticeSlots(mediaResident: true)
        meetingMedia = IslandNoticeSlotPolicy.applying(incoming: meeting, to: meetingMedia)!
        XCTAssertTrue(meetingMedia.mediaResident)
        XCTAssertEqual(
            meetingMedia.resolvedLayout,
            .dual(left: .media, right: .notice(meeting))
        )

        // B 音乐 + 已复制 → 左音乐右圆岛；撤后音乐满岛
        var mediaSlots = IslandNoticeSlots(mediaResident: true)
        XCTAssertEqual(mediaSlots.resolvedLayout, .fullMedia)
        let mediaCopy = IslandNoticeSlotPolicy.applying(incoming: copy, to: mediaSlots)
        XCTAssertEqual(
            mediaCopy?.resolvedLayout,
            .dual(left: .media, right: .notice(copy))
        )
        XCTAssertTrue(mediaCopy?.usesDualFlushChrome == true)
        XCTAssertTrue(mediaCopy?.usesDualFlushWithRightOrb == true)
        XCTAssertFalse(mediaCopy?.anyUsesNotchWingChrome == true)
        XCTAssertFalse(mediaCopy?.anyUsesNotchRightOrbChrome == true)
        let dualFlush = IslandChrome.preparedDualFlushPanelSize(
            notchWidth: 172,
            notchHeight: 32,
            rightIsOrb: true
        )
        let capsuleOrbFlush = IslandChrome.preparedDualFlushPanelSize(
            notchWidth: 200,
            notchHeight: 36,
            rightIsOrb: true,
            isCapsulePresentation: true
        )
        let wing = IslandChrome.preparedWingTipPanelSize(notchWidth: 172, notchHeight: 32)
        let dualInsets = IslandChrome.insets(for: .dualFlush, notchHeight: 32)
        let expectedDualW = IslandChrome.dualFlushLeftWingWidth
            + 172
            + IslandChrome.notchRightOrbGap
            + IslandChrome.notchRightOrbDiameter
        let expectedCapsuleOrbW = IslandChrome.dualFlushLeftWingWidth
            + IslandCapsulePresentation.dualWingCenterGap
            + IslandChrome.notchRightOrbDiameter
        let dualOffset = IslandChrome.dualFlushHorizontalOffsetX(rightIsOrb: true)
        // 贴刘海：半岛高=刘海齐平；左翼略宽于 flush、右仅圆岛可留缝；零 inset；偏移为负=往左伸。
        XCTAssertEqual(
            dualFlush.height,
            NotchGeometry.compactPeninsulaPanelHeight(notchHeight: 32),
            accuracy: 0.5
        )
        XCTAssertEqual(dualFlush.height, 32, accuracy: 0.01)
        XCTAssertEqual(dualFlush.width, expectedDualW)
        // 壳弹簧滞后（如仍 247）时黑底仍须按 dual body 宽铺开，禁止绑 shellWidth 导致左右透壁纸。
        XCTAssertEqual(
            IslandChrome.dualFlushFillSpanWidth(dualBodyWidth: dualFlush.width),
            dualFlush.width,
            accuracy: 0.5
        )
        // 壳仍停在全岛 33 时，黑底高仍须 = dual（32），禁止探出刘海。
        XCTAssertEqual(
            IslandChrome.dualFlushFillSpanHeight(shellHeight: 33, dualBodyHeight: dualFlush.height),
            dualFlush.height,
            accuracy: 0.01
        )
        XCTAssertEqual(
            IslandChrome.dualFlushFillSpanHeight(shellHeight: 30, dualBodyHeight: dualFlush.height),
            dualFlush.height,
            accuracy: 0.01
        )
        // 外接胶囊 + 圆岛：中缝=dualWingCenterGap，禁止再吞假刘海 200。
        XCTAssertEqual(capsuleOrbFlush.width, expectedCapsuleOrbW, accuracy: 0.5)
        XCTAssertEqual(
            IslandChrome.dualFlushRightSideWidth(rightIsOrb: true, isCapsulePresentation: true),
            IslandChrome.notchRightOrbDiameter
        )
        XCTAssertGreaterThanOrEqual(
            IslandChrome.dualFlushLeftWingWidth,
            IslandFlushWingStyle.width
        )
        XCTAssertLessThan(
            IslandChrome.dualFlushLeftWingWidth,
            140,
            "左翼过宽会让音符与时长之间空洞过大"
        )
        XCTAssertEqual(IslandChrome.dualFlushNotchUnderlap, 16, accuracy: 0.01)
        XCTAssertGreaterThanOrEqual(IslandChrome.dualFlushNotchUnderlap, 10)
        XCTAssertEqual(
            IslandChrome.dualFlushLeftNotchBleed,
            IslandChrome.dualFlushNotchUnderlap
        )
        XCTAssertLessThan(dualFlush.width, wing.width)
        XCTAssertLessThan(dualOffset, 0, "左翼更宽时应左移面板，勿往右顶进刘海")
        XCTAssertEqual(
            dualOffset,
            (IslandChrome.dualFlushRightSideWidth(rightIsOrb: true)
                - IslandChrome.dualFlushLeftWingWidth) / 2
        )
        // 仅圆岛与刘海有缝；非圆岛右翼贴死。
        XCTAssertEqual(
            IslandChrome.dualFlushRightSideWidth(rightIsOrb: true),
            IslandChrome.notchRightOrbGap + IslandChrome.notchRightOrbDiameter
        )
        // 非圆岛右翼与左翼同宽（音乐标准），禁止再缩成 112 胶囊造成左右不对称。
        XCTAssertEqual(
            IslandChrome.dualFlushRightSideWidth(rightIsOrb: false),
            IslandChrome.dualFlushLeftWingWidth
        )
        XCTAssertEqual(
            IslandChrome.dualFlushHorizontalOffsetX(rightIsOrb: false),
            0,
            "左右同宽时应无水平偏移"
        )
        XCTAssertEqual(dualInsets.top, 0)
        XCTAssertEqual(dualInsets.bottom, 0)
        XCTAssertEqual(dualInsets.horizontal, 0)
        let mediaBack = IslandNoticeSlotPolicy.dismissing(id: copy.id, from: mediaCopy!)
        XCTAssertEqual(mediaBack.resolvedLayout, .fullMedia)

        // 会议+复制：双槽 dualFlush，右 Ø32（勿抬会议双翼宽）
        XCTAssertFalse(meetingCopy?.anyUsesNotchWingChrome == true)
        XCTAssertFalse(meetingCopy?.anyUsesNotchRightOrbChrome == true)
        XCTAssertTrue(meetingCopy?.usesDualFlushChrome == true)
        XCTAssertTrue(meetingCopy?.usesDualFlushWithRightOrb == true)

        // 两 B（会议+音乐）：左音乐右会议半岛
        var meetingOverMedia = IslandNoticeSlots(mediaResident: true)
        meetingOverMedia = IslandNoticeSlotPolicy.applying(incoming: meeting, to: meetingOverMedia)!
        meetingOverMedia.mediaResident = true
        XCTAssertEqual(
            meetingOverMedia.resolvedLayout,
            .dual(left: .media, right: .notice(meeting))
        )
        XCTAssertFalse(meetingOverMedia.anyUsesNotchWingChrome)
        XCTAssertTrue(meetingOverMedia.usesDualFlushChrome)

        // 两 B + 已复制：两翼已满仍会议+音乐；复制挂 secondary 不挤
        let meetingMediaCopy = IslandNoticeSlotPolicy.applying(
            incoming: copy,
            to: meetingOverMedia
        )
        XCTAssertEqual(
            meetingMediaCopy?.resolvedLayout,
            .dual(left: .media, right: .notice(meeting))
        )
        XCTAssertEqual(meetingMediaCopy?.secondary?.id, copy.id)
        XCTAssertTrue(meetingMediaCopy?.usesDualFlushChrome == true)
        XCTAssertFalse(meetingMediaCopy?.anyUsesNotchWingChrome == true)
        // 复制撤后仍会议+音乐
        let meetingMediaBack = IslandNoticeSlotPolicy.dismissing(
            id: copy.id,
            from: meetingMediaCopy!
        )
        XCTAssertEqual(
            meetingMediaBack.resolvedLayout,
            .dual(left: .media, right: .notice(meeting))
        )
        XCTAssertTrue(meetingMediaBack.mediaResident)
    }

    func test_islandOutline_panelKeepsSquareTopCorners() {
        // tip-outline：真岛（有刘海）仍上直角；左上 (1,1) 须在路径内。
        let rect = CGRect(x: 0, y: 0, width: 200, height: 40)
        let panel = IslandPanelShape(bottomRadius: 12).path(in: rect)
        XCTAssertTrue(panel.contains(CGPoint(x: 1, y: 1)), "左上应为直角填实")
        XCTAssertTrue(panel.contains(CGPoint(x: 199, y: 1)), "右上应为直角填实")
        XCTAssertFalse(panel.contains(CGPoint(x: 1, y: 39)), "左下应挖空圆角")
        XCTAssertTrue(panel.contains(CGPoint(x: 100, y: 20)))
    }

    /// tip-outline / PRODUCT §7：设置库卡与详情预览统一胶囊（「已复制」除外）。
    @MainActor
    func test_settingsPreview_usesCapsuleOutline() {
        XCTAssertEqual(WidgetSamplePreview.outlineStyle(for: "builtin.meeting"), .capsule)
        XCTAssertEqual(WidgetSamplePreview.outlineStyle(for: "builtin.media"), .capsule)
        XCTAssertEqual(WidgetSamplePreview.outlineStyle(for: "builtin.focusTimer"), .capsule)
        XCTAssertEqual(WidgetSamplePreview.outlineStyle(for: "builtin.peripheralTip"), .capsule)
        XCTAssertEqual(WidgetSamplePreview.outlineStyle(for: "builtin.screenshot"), .capsule)
        XCTAssertEqual(
            WidgetSamplePreview.outlineStyle(for: LockedInvariants.CopiedNotice.widgetID),
            .circle
        )
        let rect = CGRect(x: 0, y: 0, width: 200, height: 40)
        let capsule = IslandOutlineShape(style: .capsule, bottomRadius: 20).path(in: rect)
        XCTAssertFalse(capsule.contains(CGPoint(x: 1, y: 1)), "胶囊左上应挖空圆角")
        XCTAssertFalse(capsule.contains(CGPoint(x: 199, y: 1)), "胶囊右上应挖空圆角")
        XCTAssertTrue(capsule.contains(CGPoint(x: 100, y: 20)))
        let option = SettingsIslandStageOption(
            id: "probe",
            title: "",
            badge: "",
            symbol: "",
            tint: .clear
        )
        XCTAssertEqual(option.outlineStyle, .capsule)
    }

    /// island-bottom-corner-preview-dead：库卡/详情壳不得写死下圆角，须跟设置（与真岛左下/右下一致）。
    @MainActor
    func test_islandBottomCornerPreviewDead_libraryAndDetailFollowSettings() {
        let option = SettingsIslandStageOption(
            id: "probe",
            title: "",
            badge: "",
            symbol: "",
            tint: .clear
        )
        XCTAssertNil(
            option.bottomRadius,
            "SettingsIslandStageOption 默认 bottomRadius 须为 nil，由 WidgetIslandPreviewShell 读 IslandSettings"
        )
        XCTAssertEqual(IslandSettings.Defaults.bottomCornerRadius, 18.0, accuracy: 0.5)
        // 圆岛仍固定半直径，不跟面板下圆角。
        XCTAssertEqual(
            IslandChrome.notchRightOrbDiameter / 2,
            16,
            accuracy: 0.5
        )
    }

    /// island-bottom-corner-preview-dead：迷你预览与主题色块同高；须能区分 8/18；24/32 可同钳半高，勿再矮到旧 24pt 死区。
    func test_islandBottomCornerPreviewDead_settingsPreviewDistinguishesPresets() {
        let previewH = IslandBottomRadiusPolicy.settingsGeometryPreviewHeight
        let previewW = IslandBottomRadiusPolicy.settingsGeometryPreviewWidth
        XCTAssertEqual(
            previewH,
            IslandBottomRadiusPolicy.settingsIslandSwatchHeight,
            accuracy: 0.5,
            "下圆角迷你预览须与主题色块黑岛同高"
        )
        XCTAssertEqual(previewH, 40, accuracy: 0.5)
        XCTAssertEqual(IslandSettings.Defaults.bottomCornerRadius, 18.0, accuracy: 0.5)
        let flat = IslandBottomRadiusPolicy.clamped(preferred: 8, panelWidth: previewW, panelHeight: previewH)
        let classic = IslandBottomRadiusPolicy.clamped(preferred: 18, panelWidth: previewW, panelHeight: previewH)
        let standard = IslandBottomRadiusPolicy.clamped(preferred: 24, panelWidth: previewW, panelHeight: previewH)
        let sliderMax = IslandBottomRadiusPolicy.clamped(preferred: 32, panelWidth: previewW, panelHeight: previewH)
        let halfH = previewH / 2
        XCTAssertEqual(flat, 8, accuracy: 0.5)
        XCTAssertEqual(classic, 18, accuracy: 0.5)
        XCTAssertEqual(standard, halfH, accuracy: 0.5)
        XCTAssertEqual(sliderMax, halfH, accuracy: 0.5)
        XCTAssertLessThan(flat, classic)
        XCTAssertLessThan(classic, standard)
        XCTAssertEqual(standard, sliderMax, accuracy: 0.5)

        // 旧 24pt 矮预览：18/24/32 全部钳成 12，调了「没反应」。
        let deadH: CGFloat = 24
        let deadClassic = IslandBottomRadiusPolicy.clamped(preferred: 18, panelWidth: previewW, panelHeight: deadH)
        let deadRound = IslandBottomRadiusPolicy.clamped(preferred: 32, panelWidth: previewW, panelHeight: deadH)
        XCTAssertEqual(deadClassic, deadRound, accuracy: 0.5)

        // 真岛：非控制台跟设置；控制台有 26 下限；圆岛固定半径。
        let tall = IslandBottomRadiusPolicy.applied(
            settingsRadius: 8,
            isNotchRightOrb: false,
            isControlDeckPage: false,
            panelWidth: 400,
            panelHeight: 120
        )
        XCTAssertEqual(tall, 8, accuracy: 0.5)
        let deck = IslandBottomRadiusPolicy.applied(
            settingsRadius: 8,
            isNotchRightOrb: false,
            isControlDeckPage: true,
            panelWidth: 400,
            panelHeight: 120
        )
        XCTAssertEqual(deck, IslandBottomRadiusPolicy.controlDeckFloor, accuracy: 0.5)
        let orb = IslandBottomRadiusPolicy.applied(
            settingsRadius: 8,
            isNotchRightOrb: true,
            isControlDeckPage: false,
            panelWidth: 32,
            panelHeight: 32
        )
        XCTAssertEqual(orb, IslandChrome.notchRightOrbDiameter / 2, accuracy: 0.5)
    }

    @MainActor
    func test_meetingTipDismiss_retainWindowMatchesMode() {
        let settings = MeetingSettings.shared
        let previousMode = settings.tipDismissMode
        let previousMinutes = settings.tipDismissMinutes
        defer {
            settings.tipDismissMode = previousMode
            settings.tipDismissMinutes = previousMinutes
        }

        settings.tipDismissMode = .atStart
        XCTAssertTrue(settings.shouldRetainLeadTip(secondsToStart: 60, secondsToEnd: 3600))
        XCTAssertFalse(settings.shouldRetainLeadTip(secondsToStart: 0, secondsToEnd: 3600))
        XCTAssertFalse(settings.shouldRetainLeadTip(secondsToStart: -1, secondsToEnd: 3600))

        settings.tipDismissMode = .afterMinutes
        settings.tipDismissMinutes = 5
        XCTAssertTrue(settings.shouldRetainLeadTip(secondsToStart: -299, secondsToEnd: 3600))
        XCTAssertFalse(settings.shouldRetainLeadTip(secondsToStart: -300, secondsToEnd: 3600))

        settings.tipDismissMode = .untilEnd
        XCTAssertTrue(settings.shouldRetainLeadTip(secondsToStart: -600, secondsToEnd: 10))
        XCTAssertFalse(settings.shouldRetainLeadTip(secondsToStart: -600, secondsToEnd: 0))
    }

    /// meeting-tip-advance-next：第一场开始后保留窗口结束，应立刻选中仍在 lead 窗口内的第二场。
    func test_meetingTipAdvanceNext_selectsSecondWhenFirstGraceExpired() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let first = MeetingEvent(
            id: "m1",
            title: "第一场",
            startDate: now.addingTimeInterval(-6 * 60),
            endDate: now.addingTimeInterval(24 * 60),
            calendarIdentifier: "cal",
            calendarTitle: "日历",
            join: nil
        )
        let second = MeetingEvent(
            id: "m2",
            title: "第二场",
            startDate: now.addingTimeInterval(4 * 60),
            endDate: now.addingTimeInterval(34 * 60),
            calendarIdentifier: "cal",
            calendarTitle: "日历",
            join: nil
        )

        let afterFirstGrace = MeetingLeadTipSelector.Input(
            now: now,
            leadSeconds: 10 * 60,
            tipDismissMode: .afterMinutes,
            tipDismissMinutes: 5,
            dismissedAfterJoinID: nil,
            latchedMeetingID: first.id
        )
        let selected = MeetingLeadTipSelector.select(from: [first, second], input: afterFirstGrace)
        XCTAssertEqual(selected?.meeting.id, second.id)

        // 第一场开始后仅 3 分钟：仍在 5 分钟保留内，应继续 latched 第一场。
        let duringFirstGrace = MeetingLeadTipSelector.Input(
            now: first.startDate.addingTimeInterval(3 * 60),
            leadSeconds: 10 * 60,
            tipDismissMode: .afterMinutes,
            tipDismissMinutes: 5,
            dismissedAfterJoinID: nil,
            latchedMeetingID: first.id
        )
        XCTAssertEqual(
            MeetingLeadTipSelector.select(from: [first, second], input: duringFirstGrace)?.meeting.id,
            first.id
        )
    }

    /// 入会撤掉第一场后，第二场已进入 lead 窗口时应被选中。
    func test_meetingTipAdvanceNext_selectsSecondAfterJoinDismiss() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let first = MeetingEvent(
            id: "m1",
            title: "第一场",
            startDate: now.addingTimeInterval(-2 * 60),
            endDate: now.addingTimeInterval(28 * 60),
            calendarIdentifier: "cal",
            calendarTitle: "日历",
            join: nil
        )
        let second = MeetingEvent(
            id: "m2",
            title: "第二场",
            startDate: now.addingTimeInterval(5 * 60),
            endDate: now.addingTimeInterval(35 * 60),
            calendarIdentifier: "cal",
            calendarTitle: "日历",
            join: nil
        )
        let input = MeetingLeadTipSelector.Input(
            now: now,
            leadSeconds: 10 * 60,
            tipDismissMode: .afterMinutes,
            tipDismissMinutes: 5,
            dismissedAfterJoinID: first.id,
            latchedMeetingID: nil
        )
        let selected = MeetingLeadTipSelector.select(from: [first, second], input: input)
        XCTAssertEqual(selected?.meeting.id, second.id)
    }

    /// meeting-tip-stays-after-join：入会后即使 latch 未清，也不得再选同一场。
    func test_meetingTipAfterJoin_skipsDismissedEvenIfStillLatched() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let meeting = MeetingEvent(
            id: "m-join",
            title: "已入会场",
            startDate: now.addingTimeInterval(3 * 60),
            endDate: now.addingTimeInterval(33 * 60),
            calendarIdentifier: "cal",
            calendarTitle: "日历",
            join: nil
        )
        let stillLatched = MeetingLeadTipSelector.Input(
            now: now,
            leadSeconds: 10 * 60,
            tipDismissMode: .afterMinutes,
            tipDismissMinutes: 5,
            dismissedAfterJoinID: meeting.id,
            latchedMeetingID: meeting.id
        )
        XCTAssertNil(
            MeetingLeadTipSelector.select(from: [meeting], input: stillLatched),
            "入会后 tip 须消失：dismissed 优先于 latch"
        )
    }

    /// meeting-tip-stays-after-join：会话级 join 须立刻撤 tip，且后续 publish 不得贴回同一场。
    @MainActor
    func test_meetingTipAfterJoin_sessionDismissesAndRejectsRepublish() {
        let session = MeetingLeadSession.shared
        session.resetForTests()
        IslandNoticeCenter.shared.dismiss(id: nil)
        defer {
            session.resetForTests()
            IslandNoticeCenter.shared.dismiss(id: nil)
        }

        var openedURLs: [URL] = []
        session.openURLHandler = { url in
            openedURLs.append(url)
            return true
        }

        let meetingID = "m-session-join"
        let joinURL = URL(string: "https://zoom.us/j/123456789")!
        let now = Date()
        let snap = MeetingLeadSession.Snapshot(
            meetingID: meetingID,
            title: "入会后须撤 tip",
            startDate: now.addingTimeInterval(3 * 60),
            endDate: now.addingTimeInterval(33 * 60),
            secondsToStart: 3 * 60,
            showJoin: true,
            showAuth: false,
            joinOpenURL: joinURL,
            joinSourceURL: joinURL,
            joinPlatform: "zoom"
        )
        session.publish(snap, reason: "testPresent")
        XCTAssertEqual(session.snapshot?.meetingID, meetingID)
        XCTAssertEqual(IslandNoticeCenter.shared.current?.id, "meeting.lead.\(meetingID)")

        session.joinFromNotice()
        XCTAssertEqual(openedURLs, [joinURL])
        XCTAssertEqual(session.dismissedAfterJoinID, meetingID)
        XCTAssertNil(session.snapshot, "入会后快照须清空")
        XCTAssertNotEqual(
            IslandNoticeCenter.shared.current?.id,
            "meeting.lead.\(meetingID)",
            "入会后岛上须撤回会前提示"
        )

        // 模拟 widget tick / joinedAdvance 再次投递同一场：须拒收。
        session.publish(snap, reason: "tick")
        XCTAssertNil(session.snapshot, "已入会场次不得再 present")
        XCTAssertEqual(session.dismissedAfterJoinID, meetingID)
        XCTAssertNotEqual(
            IslandNoticeCenter.shared.current?.id,
            "meeting.lead.\(meetingID)"
        )
    }

    /// meeting-tip-stays-after-join：open 失败也必须撤 tip 并打 dismissed。
    @MainActor
    func test_meetingTipAfterJoin_openFailureStillDismissesTip() {
        let session = MeetingLeadSession.shared
        session.resetForTests()
        IslandNoticeCenter.shared.dismiss(id: nil)
        defer {
            session.resetForTests()
            IslandNoticeCenter.shared.dismiss(id: nil)
        }

        session.openURLHandler = { _ in false }

        let meetingID = "m-open-fail"
        let joinURL = URL(string: "https://meeting.tencent.com/dm/abc")!
        let now = Date()
        session.publish(
            .init(
                meetingID: meetingID,
                title: "打开失败仍撤",
                startDate: now.addingTimeInterval(2 * 60),
                endDate: now.addingTimeInterval(32 * 60),
                secondsToStart: 2 * 60,
                showJoin: true,
                showAuth: false,
                joinOpenURL: joinURL,
                joinSourceURL: joinURL,
                joinPlatform: "tencent"
            ),
            reason: "testPresent"
        )
        XCTAssertNotNil(session.snapshot)

        session.joinFromNotice()
        XCTAssertEqual(session.dismissedAfterJoinID, meetingID)
        XCTAssertNil(session.snapshot)
        XCTAssertNotEqual(
            IslandNoticeCenter.shared.current?.id,
            "meeting.lead.\(meetingID)"
        )
    }

    func test_islandFocusPolicy_neverStealsOnHoverOrPlainClick() {
        // island-focus-steal：悬停关穿透 / 展开 / 普通点击均不得 activate；穿透开启须交还 key。
        // 普通点击仍须 makeKey，否则 SwiftUI 按钮首击无响应。
        XCTAssertFalse(IslandFocusPolicy.shouldActivateAppWhenDisablingClickThrough)
        XCTAssertFalse(IslandFocusPolicy.shouldActivateAppOnExpand)
        XCTAssertFalse(IslandFocusPolicy.shouldActivateAppOnPlainIslandMouseDown)
        XCTAssertTrue(IslandFocusPolicy.shouldMakeKeyOnPlainIslandMouseDown)
        XCTAssertTrue(IslandFocusPolicy.shouldResignKeyWhenEnablingClickThrough)
    }

    /// 媒体/会议操作钮须抬高可点下限；矮框会导致「矫枉后点不中」。
    func test_islandFocusSteal_mediaAndControlDeckFloorsAreTallEnoughToClick() {
        let media = MediaExpandedContentSize.panelSize()
        XCTAssertGreaterThan(media.height, NotchGeometry.compactIslandHeight + 80)
        XCTAssertGreaterThanOrEqual(MediaExpandedContentSize.minContentHeight, 130)
        XCTAssertEqual(NotchGeometry.controlDeckMinHeight, 300)
        XCTAssertEqual(NotchGeometry.controlDeckPreferredWidth, 660)
        // 控制台展开地板须高于保展开下限，否则仍可能「移一半就收」。
        let floor = IslandExpandedPanelPolicy.expandedRetentionFloor(
            notch: CGSize(width: 179, height: 32)
        )
        XCTAssertGreaterThanOrEqual(NotchGeometry.controlDeckMinHeight, floor.height)
    }

    // MARK: - settings-preview-live-data（股票样张条数）

    func test_settingsPreviewLiveData_stockSampleUsesFixedFakePair() {
        // 库卡/详情必须假数据固定两卡，禁止实时行情空态。
        let sample = StockIslandView.previewSnapshots()
        XCTAssertEqual(sample.count, 2, "股票设置预览样张必须固定 2 条")
    }

    /// 设置预览入口须走假数据分支，禁止库卡/详情依赖实时空源。
    @MainActor
    func test_settingsPreviewLiveData_widgetSamplePreviewUsesFakeSamples() {
        XCTAssertEqual(BatteryDeckView.sampleDevices.count, 2)
        XCTAssertFalse(BatteryDeckView.sampleDevices.isEmpty)
        // 媒体 / 会议 / 番茄预览样张可构造且非空标题。
        let media = MediaIslandCardView.previewSample(animatedEqualizer: false)
        XCTAssertFalse(media.title.isEmpty)
        let meeting = MeetingIslandCardView.previewSample(urgency: .relaxed, compact: true)
        XCTAssertFalse(meeting.title.isEmpty)
        XCTAssertTrue(WidgetSamplePreview.hugsIslandContent(for: "system.controlDeck.battery"))
        XCTAssertTrue(WidgetSamplePreview.contentProvidesOpaqueShell(for: "system.controlDeck.battery"))
        // 股票固定两卡（与上条一致，防止只测 snapshot 漏入口）。
        XCTAssertEqual(StockIslandView.previewSnapshots().count, 2)
    }

    // MARK: - library-island-stage-stretch（电量预览勿按双行留黑空）

    @MainActor
    func test_libraryIslandStageStretch_tipLibraryChromeMatchesMeeting() {
        // 外设/本机电池/网络/专注库卡须与会议同款 chrome，避免窄内容 scale>1 虚高。
        XCTAssertEqual(SettingsIslandPreviewWidth.library, 290)
        XCTAssertEqual(SettingsIslandPreviewWidth.tipBarHeight, 30)
        XCTAssertEqual(SettingsIslandPreviewWidth.tipPreviewMinHeight, 30)
        let compactWing: CGFloat = 90
        XCTAssertEqual(SettingsIslandPreviewWidth.libraryPreviewWingWidth, compactWing)
        // 库卡黑岛只收宽（290 → 203，高不变）：内容宽 183 = 90×2 + 中空 3。
        XCTAssertEqual(SettingsIslandPreviewWidth.libraryPreviewWidth, 203, accuracy: 0.01)
        XCTAssertEqual(
            SettingsIslandPreviewWidth.libraryPreviewContentWidth,
            203 - SettingsIslandPreviewWidth.libraryInset * 2,
            accuracy: 0.01
        )
        XCTAssertEqual(
            compactWing * 2 + SettingsIslandPreviewWidth.libraryPreviewCenterClear(),
            SettingsIslandPreviewWidth.libraryPreviewContentWidth,
            accuracy: 0.01,
            "库卡中空须绕开非胶囊 110 下限，否则 90×2+110 又回到 290"
        )
        XCTAssertEqual(SettingsIslandPreviewWidth.libraryPreviewCenterClear(), 3, accuracy: 0.01)
        // chrome 原生宽 = 内容宽 + 左右留白 = 203，缩放 1 ⇒ 高度保持 34，禁再等比压扁。
        let chromeNativeWidth =
            SettingsIslandPreviewWidth.libraryPreviewContentWidth
            + SettingsIslandPreviewWidth.libraryInset * 2
        XCTAssertEqual(chromeNativeWidth, SettingsIslandPreviewWidth.libraryPreviewWidth, accuracy: 0.01)
        XCTAssertEqual(
            SettingsIslandPreviewWidth.libraryPreviewScale(nativeWidth: chromeNativeWidth),
            1,
            accuracy: 0.001,
            "库卡翼行已按 203 原生排布，禁止再缩放把高度一起缩掉"
        )
        // 上下留白对称（各 compactTipBottom/2），高 = 30 + 4 = 34 不变。
        let chromeNativeHeight =
            SettingsIslandPreviewWidth.tipBarHeight + IslandChrome.compactTipBottom
        XCTAssertEqual(chromeNativeHeight, 34, accuracy: 0.5)
        for id in [
            "builtin.peripheralTip",
            "builtin.macBatteryTip",
            "builtin.networkLinkTip",
            "builtin.systemFocusTip",
            "builtin.moveReminder",
            "builtin.meeting",
            "builtin.downloadComplete",
        ] as [WidgetID] {
            XCTAssertTrue(
                WidgetSamplePreview.hugsIslandContent(for: id),
                "\(id) 库卡须 hugs + meetingMatchedCompactChrome"
            )
            XCTAssertNil(WidgetSamplePreview.libraryIslandWidth(for: id))
        }
    }

    @MainActor
    func test_libraryIslandStageStretch_batteryPreviewSingleRowHeight() {
        let devices = BatteryDeckView.sampleDevices
        XCTAssertEqual(devices.count, 2, "电量样张固定 2 台一行")
        XCTAssertLessThanOrEqual(
            devices.count,
            NotchGeometry.batteryDeckColumns,
            "样张不得超过单行列数，否则应改双行高"
        )
        let detailH = WidgetSamplePreview.batterySampleContentHeight(compact: false)
        let compactH = WidgetSamplePreview.batterySampleContentHeight(compact: true)
        XCTAssertEqual(
            detailH,
            ControlDeckContentSize.batteryContentCanvasHeight(deviceCount: 2),
            "详情预览画布须与真岛内容高一致"
        )
        XCTAssertEqual(compactH, detailH)
        XCTAssertTrue(
            WidgetSamplePreview.hugsIslandContent(for: "system.controlDeck.battery"),
            "电量预览黑岛须 hugs"
        )
        XCTAssertTrue(
            WidgetSamplePreview.contentProvidesOpaqueShell(for: "system.controlDeck.battery"),
            "电量预览自带岛底（sRGB palette.fill），避免 device 黑在设置窗发灰"
        )
        // 经典黑预览底须为纯黑，与「正在播放」等库卡一致。
        XCTAssertEqual(
            IslandTheme.midnight.palette.fill,
            Color(.sRGB, red: 0, green: 0, blue: 0, opacity: 1)
        )
        XCTAssertEqual(
            ControlDeckContentSize.batteryPanelHeight(deviceCount: 2, notchHeight: 32),
            IslandChrome.expandedTopInset(notchHeight: 32)
                + detailH
                + IslandChrome.contentBottom
        )
        XCTAssertLessThan(detailH, 140)
        // 库卡：黑岛统一同比到 290（灰舞台不缩）；「已复制」除外。
        XCTAssertEqual(SettingsIslandPreviewWidth.library, 290)
        XCTAssertEqual(SettingsIslandPreviewWidth.libraryScale(nativeWidth: 580), 0.5, accuracy: 0.001)
        XCTAssertGreaterThan(
            SettingsIslandPreviewWidth.libraryScale(nativeWidth: 200),
            1,
            "短于 290 的样张亦同比拉到 290"
        )
        let nativeW = BatteryDeckIslandPreview.nativePanelSize().width
        let scale = BatteryDeckIslandPreview.libraryPreviewScale
        XCTAssertLessThan(scale, 1, "双卡样张固有宽超过 library，库卡须缩小黑岛")
        XCTAssertEqual(
            nativeW * scale,
            SettingsIslandPreviewWidth.library,
            accuracy: 0.5
        )
        XCTAssertFalse(
            WidgetSamplePreview.scalesBlackIslandToLibraryWidth(for: "builtin.copiedNotice")
        )
        XCTAssertTrue(
            WidgetSamplePreview.scalesBlackIslandToLibraryWidth(for: "system.controlDeck.battery")
        )
    }

    // MARK: - settings-preview-island-width（媒体 / 番茄预览黑岛宽统一；tip 必须 hugs）

    @MainActor
    func test_settingsPreviewIslandWidth_tipAndMediaFocusAligned() {
        // 详情 tip=360；库卡 library=290；媒体/番茄详情 standby/expanded=380。
        XCTAssertEqual(SettingsIslandPreviewWidth.tip, 360)
        XCTAssertEqual(SettingsIslandPreviewWidth.library, 290)
        XCTAssertEqual(SettingsIslandPreviewWidth.standby, SettingsIslandPreviewWidth.expanded)
        XCTAssertEqual(SettingsIslandPreviewWidth.standby, 380)
        XCTAssertEqual(SettingsIslandPreviewWidth.tipBarHeight, 30)
        XCTAssertNil(WidgetSamplePreview.libraryIslandWidth(for: "builtin.meeting"))
        XCTAssertNil(WidgetSamplePreview.libraryIslandWidth(for: "builtin.media"))
        XCTAssertNil(WidgetSamplePreview.libraryIslandWidth(for: "builtin.focusTimer"))
        XCTAssertEqual(
            WidgetSamplePreview.libraryIslandWidth(for: "system.controlDeck.volume"),
            NotchGeometry.controlDeckPreferredWidth
        )
        XCTAssertEqual(
            WidgetSamplePreview.detailIslandWidth(for: "system.controlDeck.shelf"),
            NotchGeometry.controlDeckPreferredWidth
        )
        XCTAssertNil(WidgetSamplePreview.detailIslandWidth(for: "builtin.media"))
        // 库卡才缩到 290；详情舞台不套 library 缩放。
        XCTAssertTrue(WidgetSamplePreview.scalesBlackIslandToLibraryWidth(for: "builtin.media"))
        XCTAssertTrue(WidgetSamplePreview.scalesBlackIslandToLibraryWidth(for: "system.controlDeck.battery"))
        XCTAssertFalse(WidgetSamplePreview.scalesBlackIslandToLibraryWidth(for: "builtin.copiedNotice"))
        XCTAssertNotEqual(
            NotchGeometry.mediaCompactWidth,
            NotchGeometry.focusTimerStandbyWidth(
                remainingSeconds: 1_500,
                extendStepMinutes: 5,
                notchWidth: 0,
                isCapsulePresentation: true
            )
        )
    }

    // MARK: - settings-preview-tip-forced-stretch（tip 预览禁强制拉宽 / 番茄禁 minStageHeight 撑高黑岛）

    @MainActor
    func test_settingsPreviewTipForcedStretch_tipsMustHugAndChromeFixed() {
        XCTAssertTrue(
            WidgetSamplePreview.tipPreviewHugsContent,
            "tip 详情 hugsContent 须为 true，禁止拉满 maxIslandWidth 撑开左右空档"
        )
        let tipIDs: [WidgetID] = [
            "builtin.meeting",
            "builtin.aiUsage",
            "builtin.moveReminder",
            "builtin.colorPick",
            "builtin.ocrSelect",
            "builtin.screenshot",
            "builtin.screenRecord",
            "builtin.peripheralTip",
            "builtin.peripheralTip.low",
            "builtin.peripheralTip.full",
            "builtin.peripheralTip.connect",
            "builtin.macBatteryTip",
            "builtin.macBatteryTip.charging",
            "builtin.macBatteryTip.low",
            "builtin.macBatteryTip.full",
            "builtin.macBatteryTip.unplugged",
            "builtin.networkLinkTip",
            "builtin.networkLinkTip.wifiConnected",
            "builtin.networkLinkTip.wiredConnected",
            "builtin.networkLinkTip.vpnConnected",
            "builtin.networkLinkTip.wifiDisconnected",
            "builtin.networkLinkTip.vpnDisconnected",
            "builtin.systemFocusTip",
            "builtin.systemFocusTip.onUntil",
            "builtin.systemFocusTip.onOpened",
            "builtin.systemFocusTip.off",
            "builtin.downloadComplete",
        ]
        for id in tipIDs {
            XCTAssertTrue(
                WidgetSamplePreview.hugsIslandContent(for: id),
                "\(id) 库卡预览须 hugs，翼宽与 chrome 定死"
            )
            XCTAssertNil(
                WidgetSamplePreview.libraryIslandWidth(for: id),
                "\(id) 不得强制 libraryIslandWidth，否则左右间距被拉大"
            )
        }
        // tip 左右边距令牌不得漂移（与 island-chrome-double-padding 同值）。
        XCTAssertEqual(IslandChrome.contentHorizontal, 7)
        XCTAssertEqual(IslandChrome.compactTipBottom, 4)
        // 媒体/番茄可固定预览宽，但高度须贴内容（stageCanvas 不得把 minStageHeight 作用在黑岛上）。
        XCTAssertTrue(
            WidgetSamplePreview.hugsIslandContent(for: "builtin.focusTimer"),
            "专注待命预览与会议 tip 同 hugs"
        )
        XCTAssertNil(WidgetSamplePreview.libraryIslandWidth(for: "builtin.focusTimer"))
    }

    // MARK: - settings-preview-island-appearance（预览深色 + 可见顶距；禁 disabled 降透明度）

    @MainActor
    func test_settingsPreviewIslandAppearance_visibleTopInsetAndAbsoluteFill() {
        // 设置预览无刘海遮挡：顶距只留可见间隙，勿照搬含盲区的 expandedTopInset。
        let notch: CGFloat = 32
        let visible = IslandChrome.previewExpandedVisibleTopInset(notchHeight: notch)
        let full = IslandChrome.expandedTopInset(notchHeight: notch)
        XCTAssertEqual(visible, max(IslandChrome.contentBottom, full - notch))
        XCTAssertLessThan(visible, full, "预览顶距须短于真岛含盲区顶距，避免大块空黑发闷")
        // 经典黑底保持 sRGB 纯黑（与真岛视觉对齐的设置窗路径）。
        XCTAssertEqual(
            IslandTheme.midnight.palette.fill,
            Color(.sRGB, red: 0, green: 0, blue: 0, opacity: 1)
        )
        // 预览样张须走假数据路径；卡片交互用 allowsHitTesting，禁止 Button.disabled（会整卡降透明度）。
        XCTAssertEqual(BatteryDeckView.sampleDevices.count, 2)
        XCTAssertTrue(
            WidgetSamplePreview.contentProvidesOpaqueShell(for: "system.controlDeck.battery")
        )
        // 电量预览自带岛底；库卡缩放后宽须落到 library，避免发闷大黑岛。
        let native = BatteryDeckIslandPreview.nativePanelSize()
        XCTAssertGreaterThan(native.width, SettingsIslandPreviewWidth.library)
        XCTAssertEqual(
            native.width * BatteryDeckIslandPreview.libraryPreviewScale,
            SettingsIslandPreviewWidth.library,
            accuracy: 0.5
        )
    }

    // MARK: - volume adaptive height（控制台混音台）

    func test_controlDeckVolumeHeight_adaptsBelowMaxAndCapsAtMax() {
        let maxPanel = NotchGeometry.controlDeckMinHeight
        let sparse = ControlDeckContentSize.volumePanelHeight(deviceCount: 1, appCount: 0)
        let dense = ControlDeckContentSize.volumePanelHeight(deviceCount: 5, appCount: 7)
        XCTAssertLessThanOrEqual(sparse, maxPanel, "内容少时不超过最大高度")
        XCTAssertEqual(dense, maxPanel, "内容多时不得超过原最大高度")
        XCTAssertGreaterThanOrEqual(sparse, ControlDeckContentSize.volumePanelMinHeight)
        XCTAssertEqual(ControlDeckContentSize.volumePanelMinHeight, 230)
    }

    /// 混音台 applyRoute 必须用宿主 key；进程自身 `.helper` bundle 对不上 UI 行。
    func test_soundAppVolumeHostKey_helperBundleDoesNotEqualHostKey() {
        let helper = "com.soda.music.helper"
        let hosts = SoundHostAppResolver.parentBundleIDCandidates(helper)
        XCTAssertTrue(hosts.contains("com.soda.music"), "Helper 应剥到宿主 bundle")
        XCTAssertFalse(hosts.contains(helper))
        // 旧逻辑 `process.bundleID == key` 在 key=宿主 时永远空匹配。
        XCTAssertNotEqual(helper, "com.soda.music")
    }

    /// 电量岛：列数/行数随台数收缩；两台不得占满三列宽。
    func test_controlDeckBattery_adaptsWidthAndCapsAtTwoRows() {
        XCTAssertEqual(ControlDeckContentSize.batteryColumnCount(deviceCount: 1), 1)
        XCTAssertEqual(ControlDeckContentSize.batteryColumnCount(deviceCount: 2), 2)
        XCTAssertEqual(ControlDeckContentSize.batteryColumnCount(deviceCount: 3), 3)
        XCTAssertEqual(ControlDeckContentSize.batteryColumnCount(deviceCount: 5), 3)

        XCTAssertEqual(ControlDeckContentSize.batteryVisualRowCount(deviceCount: 2), 1)
        XCTAssertEqual(ControlDeckContentSize.batteryVisualRowCount(deviceCount: 3), 1)
        XCTAssertEqual(ControlDeckContentSize.batteryVisualRowCount(deviceCount: 4), 2)
        XCTAssertEqual(ControlDeckContentSize.batteryVisualRowCount(deviceCount: 9), 2)

        let full = ControlDeckContentSize.width
        let two = ControlDeckContentSize.batteryContentWidth(deviceCount: 2)
        let three = ControlDeckContentSize.batteryContentWidth(deviceCount: 3)
        XCTAssertLessThan(two, three, "两台应明显窄于三台满宽")
        XCTAssertEqual(three, full)

        let oneRowCanvas = ControlDeckContentSize.batteryContentCanvasHeight(deviceCount: 2)
        let twoRowCanvas = ControlDeckContentSize.batteryContentCanvasHeight(deviceCount: 5)
        XCTAssertEqual(
            oneRowCanvas,
            ControlDeckContentSize.batteryGridPadTop
                + ControlDeckContentSize.batteryGridPadBottom
                + ControlDeckContentSize.batteryCardHeight
        )
        XCTAssertEqual(
            twoRowCanvas,
            ControlDeckContentSize.batteryGridPadTop
                + ControlDeckContentSize.batteryGridPadBottom
                + ControlDeckContentSize.batteryCardHeight * 2
                + ControlDeckContentSize.batteryRowSpacing
        )
        XCTAssertLessThan(oneRowCanvas, twoRowCanvas)
        // 画布贴合卡片，不得再按旧 178 面板减 chrome 多留底空。
        XCTAssertLessThan(oneRowCanvas, 140)
    }

    // MARK: - widget library family（提示 → 实况 → 面板）

    /// 提示 / 实况 / 面板库卡灰舞台与整卡高度一律一致。
    func test_widgetLibraryCard_livePanelShareTipChrome() {
        XCTAssertEqual(WidgetLibraryCardLayout.islandStageHeight, 106)
        XCTAssertEqual(WidgetLibraryCardLayout.cardHeight, 196)
        XCTAssertEqual(
            WidgetLibraryCardLayout.islandStageHeight(for: .tip),
            WidgetLibraryCardLayout.islandStageHeight(for: .live)
        )
        XCTAssertEqual(
            WidgetLibraryCardLayout.islandStageHeight(for: .live),
            WidgetLibraryCardLayout.islandStageHeight(for: .panel)
        )
        XCTAssertEqual(
            WidgetLibraryCardLayout.cardHeight(for: .tip),
            WidgetLibraryCardLayout.cardHeight(for: .panel)
        )
        XCTAssertEqual(SettingsIslandPreviewWidth.tipStageMinHeight, 88)
        // 库卡岛内左右留白统一 10pt（下载/专注/AI 不再自加内边距）。
        XCTAssertEqual(SettingsIslandPreviewWidth.libraryInset, 10, "库卡岛内左右留白须统一 10pt")
        // 详情 tip/待命灰区与库卡令牌对齐，避免各页再写 96/100/120。
        XCTAssertEqual(
            SettingsIslandPreviewWidth.tipStageMinHeight,
            88,
            "详情 tip/待命 minStageHeight 须统一"
        )
    }

    /// library-preview-copy-truncated：库卡翼宽只有 90pt，样张文案过长会被轮播/裁成半字。
    func test_widgetLibraryPreview_copyFitsWings() {
        XCTAssertLessThanOrEqual(
            L10n.PeripheralTip.tipSampleHeadphones.count,
            7,
            "外设样张设备名须短：290 宽库卡左翼放不下「AirPods Pro」"
        )
        XCTAssertEqual(
            L10n.DownloadComplete.downloadingLabel,
            "下载中",
            "下载样张主文案须中文短词，英文 Download 会被截成 Do…"
        )
    }

    func test_widgetLibraryFamily_displayOrderIsTipLivePanel() {
        XCTAssertEqual(
            WidgetLibraryFamily.displayOrder,
            [.tip, .live, .panel]
        )
    }

    /// 库页：被动在前、主动工具置底；开发者卡仅 UI 分区。
    func test_widgetLibraryLayout_flatDefaultOrder() {
        let order = WidgetLibraryLayout.defaultFlatDisplayOrder
        XCTAssertEqual(order.first, "builtin.copiedNotice")
        let focus = order.firstIndex(of: "builtin.focusTimer")!
        let shelf = order.firstIndex(of: "system.controlDeck.shelf")!
        XCTAssertEqual(focus + 1, shelf)
        let moveReminder = order.firstIndex(of: "builtin.moveReminder")!
        let peripheral = order.firstIndex(of: "builtin.peripheralTip")!
        let macBattery = order.firstIndex(of: "builtin.macBatteryTip")!
        let network = order.firstIndex(of: "builtin.networkLinkTip")!
        let systemFocus = order.firstIndex(of: "builtin.systemFocusTip")!
        let download = order.firstIndex(of: "builtin.downloadComplete")!
        let media = order.firstIndex(of: "builtin.media")!
        XCTAssertEqual(moveReminder + 1, peripheral)
        XCTAssertEqual(peripheral + 1, macBattery)
        XCTAssertEqual(macBattery + 1, network)
        XCTAssertEqual(network + 1, systemFocus)
        XCTAssertEqual(systemFocus + 1, download)
        XCTAssertEqual(download + 1, media)
        XCTAssertEqual(media + 1, focus)
        XCTAssertEqual(order[order.count - 4], "builtin.colorPick")
        XCTAssertEqual(order[order.count - 3], "builtin.ocrSelect")
        XCTAssertEqual(order[order.count - 2], "builtin.screenshot")
        XCTAssertEqual(order.last, "builtin.screenRecord")
        XCTAssertEqual(order[2], "builtin.aiUsage")
        XCTAssertTrue(WidgetLibraryLayout.isDeveloperWidget("builtin.aiUsage"))
        XCTAssertFalse(WidgetLibraryLayout.isDeveloperWidget("builtin.meeting"))
        XCTAssertTrue(WidgetLibraryLayout.isActiveTool("builtin.colorPick"))
        XCTAssertTrue(WidgetLibraryLayout.isActiveTool("builtin.ocrSelect"))
        XCTAssertTrue(WidgetLibraryLayout.isActiveTool("builtin.screenshot"))
        XCTAssertTrue(WidgetLibraryLayout.isActiveTool("builtin.screenRecord"))
        XCTAssertFalse(WidgetLibraryLayout.showsLibraryMasterSwitch("builtin.colorPick"))
        XCTAssertTrue(WidgetLibraryLayout.showsLibraryMasterSwitch("builtin.meeting"))
        XCTAssertFalse(WidgetLibraryLayout.showsInWidgetLibrary("builtin.worldClock"))
        XCTAssertFalse(WidgetLibraryLayout.showsInWidgetLibrary("builtin.stocks"))
        XCTAssertFalse(WidgetLibraryLayout.showsInWidgetLibrary("system.controlDeck.shelf"))
        XCTAssertFalse(WidgetLibraryLayout.showsInWidgetLibrary("system.controlDeck.volume"))
        XCTAssertFalse(WidgetLibraryLayout.showsInWidgetLibrary("system.controlDeck.battery"))
        XCTAssertTrue(WidgetLibraryLayout.showsInWidgetLibrary("builtin.meeting"))
        XCTAssertEqual(
            WidgetLibraryLayout.defaultContentOrder,
            [
                "builtin.copiedNotice",
                "builtin.meeting",
                "builtin.aiUsage",
                "builtin.moveReminder",
                "builtin.peripheralTip",
                "builtin.macBatteryTip",
                "builtin.networkLinkTip",
                "builtin.systemFocusTip",
                "builtin.downloadComplete",
                "builtin.media",
                "builtin.focusTimer",
                "builtin.worldClock",
                "builtin.stocks",
                "builtin.colorPick",
                "builtin.ocrSelect",
                "builtin.screenshot",
                "builtin.screenRecord",
            ]
        )
        let ocr = order.firstIndex(of: "builtin.ocrSelect")!
        let screenshot = order.firstIndex(of: "builtin.screenshot")!
        let screenRecord = order.firstIndex(of: "builtin.screenRecord")!
        XCTAssertEqual(ocr + 1, screenshot)
        XCTAssertEqual(screenshot + 1, screenRecord)
        XCTAssertGreaterThan(ocr, order.firstIndex(of: "builtin.copiedNotice")!)
    }

    func test_widgetLibraryFamily_mapsKnownWidgets() {
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.meeting"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.colorPick"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.ocrSelect"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.screenshot"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.screenRecord"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.peripheralTip"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.macBatteryTip"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.networkLinkTip"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.systemFocusTip"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.downloadComplete"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.copiedNotice"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.media"), .live)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "system.controlDeck.battery"), .panel)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "system.controlDeck.volume"), .panel)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.focusTimer"), .panel)
        XCTAssertNil(WidgetLibraryFamily.family(for: "system.empty"))
    }

    @MainActor
    func test_widgetLibraryFamily_peripheralAndCopiedTipsNeverContentPage() {
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.peripheralTip"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.macBatteryTip"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.networkLinkTip"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.systemFocusTip"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.downloadComplete"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.copiedNotice"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.screenshot"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.screenRecord"))
    }

    func test_downloadPeninsulaProgress_edgeLineHeightIsHairline() {
        // catalog: download-peninsula-progress-too-tall — 半岛底缘须是细边缘线，禁抬成悬浮条。
        XCTAssertEqual(DownloadPeninsulaProgressMetrics.edgeLineHeight, 1.5, accuracy: 0.01)
        XCTAssertEqual(
            DownloadCompactStandbyView.peninsulaEdgeProgressHeight,
            DownloadPeninsulaProgressMetrics.edgeLineHeight,
            accuracy: 0.01
        )
        // 底轨须能铺满整翼：双槽翼宽令牌 > 0，边缘线高远小于翼高。
        XCTAssertEqual(IslandChrome.dualFlushLeftWingWidth, 100, accuracy: 0.01)
        XCTAssertLessThan(
            DownloadPeninsulaProgressMetrics.edgeLineHeight * 4,
            IslandFlushWingStyle.height
        )
    }

    @MainActor
    func test_downloadComplete_layoutBetweenMediaAndFocus() {
        // 仅下载 → 全岛
        var only = IslandNoticeSlots(downloadResident: true)
        XCTAssertEqual(only.resolvedLayout, .fullDownload)
        // 播放 + 下载 → 左下载 · 右音乐
        only.mediaResident = true
        XCTAssertEqual(
            only.resolvedLayout,
            .dual(left: .download, right: .media)
        )
        // 播放 + 下载 + 计时 → 左下载右计时；音乐等；下载结束后才露音乐
        only.focusResident = true
        XCTAssertEqual(
            only.resolvedLayout,
            .dual(left: .download, right: .focus)
        )
        only.downloadResident = false
        XCTAssertEqual(
            only.resolvedLayout,
            .dual(left: .focus, right: .media)
        )
        only.mediaResident = false
        only.downloadResident = true
        // 下载 + 计时 → 左下载 · 右计时（系统专注 tip 仍是普通 C，不走 focusResident）
        XCTAssertEqual(
            only.resolvedLayout,
            .dual(left: .download, right: .focus)
        )
        // 点击动作 / 快捷键默认值（先恢复，避免本机 UserDefaults 污染）
        let settings = DownloadCompleteSettings.shared
        let savedAction = settings.clickAction
        let savedShortcut = settings.keyboardShortcutEnabled
        let savedChord = settings.hotKey
        settings.restoreDefaults()
        XCTAssertEqual(settings.clickAction, .openWithDefaultApp)
        XCTAssertTrue(settings.keyboardShortcutEnabled)
        XCTAssertEqual(settings.hotKey, .downloadCompleteDefault)
        settings.clickAction = savedAction
        settings.keyboardShortcutEnabled = savedShortcut
        settings.hotKey = savedChord
    }

    func test_downloadTransferFormatting_speedAndProgressDegrade() {
        XCTAssertNil(DownloadTransferFormatting.speedText(bytesPerSecond: nil))
        XCTAssertNil(DownloadTransferFormatting.speedText(bytesPerSecond: 100))
        let text = DownloadTransferFormatting.speedText(bytesPerSecond: 2_400_000)
        XCTAssertNotNil(text)
        XCTAssertTrue(text?.hasSuffix("/s") == true)

        let downloading = DownloadCompleteItem(
            path: "/tmp/a.crdownload",
            fileName: "a.zip",
            phase: .downloading,
            bytesReceived: 500,
            totalBytes: nil
        )
        XCTAssertNil(downloading.progressFraction)

        let withTotal = DownloadCompleteItem(
            path: "/tmp/a.crdownload",
            fileName: "a.zip",
            phase: .downloading,
            bytesReceived: 50,
            totalBytes: 100
        )
        XCTAssertEqual(withTotal.progressFraction, 0.5)
    }

    func test_islandFullscreenHide_systemOverlayAlwaysHides() {
        // Dock「App」启动台不受「全屏时禁用」开关影响，必须让路。
        XCTAssertTrue(
            IslandFullscreenHidePolicy.shouldHideIsland(
                appFullscreen: false,
                systemOverlay: true,
                hideInFullscreenSetting: false
            )
        )
        XCTAssertTrue(
            IslandFullscreenHidePolicy.shouldHideIsland(
                appFullscreen: false,
                systemOverlay: true,
                hideInFullscreenSetting: true
            )
        )
        // 普通全屏仍跟设置走。
        XCTAssertFalse(
            IslandFullscreenHidePolicy.shouldHideIsland(
                appFullscreen: true,
                systemOverlay: false,
                hideInFullscreenSetting: false
            )
        )
        XCTAssertTrue(
            IslandFullscreenHidePolicy.shouldHideIsland(
                appFullscreen: true,
                systemOverlay: false,
                hideInFullscreenSetting: true
            )
        )
        XCTAssertFalse(
            IslandFullscreenHidePolicy.shouldHideIsland(
                appFullscreen: false,
                systemOverlay: false,
                hideInFullscreenSetting: true
            )
        )
    }

    /// 多屏：只藏被铺满的那块；笔记本全屏不得带走外接岛。
    func test_islandFullscreenHide_perDisplayOnlyCoveredScreen() {
        XCTAssertTrue(
            IslandFullscreenHidePolicy.shouldHideOverlay(
                displayIsFullscreenCovered: true,
                systemOverlay: false,
                hideInFullscreenSetting: true
            )
        )
        XCTAssertFalse(
            IslandFullscreenHidePolicy.shouldHideOverlay(
                displayIsFullscreenCovered: false,
                systemOverlay: false,
                hideInFullscreenSetting: true
            )
        )
        XCTAssertTrue(
            IslandFullscreenHidePolicy.shouldHideOverlay(
                displayIsFullscreenCovered: false,
                systemOverlay: true,
                hideInFullscreenSetting: false
            )
        )
        // 窗在笔记本上铺满：不得因「宽高够大」误判盖住另一块屏。
        let laptop = CGRect(x: 0, y: 0, width: 1728, height: 1117)
        let external = CGRect(x: 1728, y: 0, width: 1920, height: 1080)
        let cursorOnLaptop = CGRect(x: 0, y: 0, width: 1728, height: 1117)
        XCTAssertTrue(
            IslandFullscreenHidePolicy.windowCoversDisplay(
                windowBounds: cursorOnLaptop,
                displayBounds: laptop
            )
        )
        XCTAssertFalse(
            IslandFullscreenHidePolicy.windowCoversDisplay(
                windowBounds: cursorOnLaptop,
                displayBounds: external
            )
        )
        // 影视/沉浸全屏常留菜单栏带（约 33pt）：须仍判定为盖屏；普通可见区最大化则否。
        let display = CGRect(x: 0, y: 0, width: 1470, height: 956)
        let immersiveVideo = CGRect(x: 0, y: 33, width: 1470, height: 923)
        XCTAssertTrue(
            IslandFullscreenHidePolicy.windowCoversDisplay(
                windowBounds: immersiveVideo,
                displayBounds: display
            ),
            "菜单栏下沉浸全屏应隐藏岛"
        )
        let zoomedVisible = CGRect(x: 0, y: 33, width: 1470, height: 840)
        XCTAssertFalse(
            IslandFullscreenHidePolicy.windowCoversDisplay(
                windowBounds: zoomedVisible,
                displayBounds: display
            ),
            "仅铺满可见区（未过菜单栏余量）不应当全屏"
        )
        XCTAssertEqual(IslandFullscreenHidePolicy.menuBarCoverAllowance, 48, accuracy: 0.1)
    }

    func test_downloadComplete_openSuppressesHoverExpand() {
        XCTAssertEqual(
            IslandExpandedPanelPolicy.postDownloadOpenHoverSuppress,
            1.6,
            accuracy: 0.05,
            "下载打开后须短冷却，避免伸手点访达时掀开底层面板"
        )
        XCTAssertGreaterThan(
            IslandExpandedPanelPolicy.postDownloadOpenHoverSuppress,
            IslandExpandedPanelPolicy.postFileDragHoverSuppress
        )
        // 完成态瞬态全局热键 id 须稳定，便于与取色/OCR 冲突检查并存、撤 tip 可注销。
        XCTAssertEqual(
            HotKeyOwnerID.downloadComplete.rawValue,
            "builtin.downloadComplete"
        )
        XCTAssertNotEqual(
            HotKeyOwnerID.downloadComplete.rawValue,
            CaptureHotKeyCoordinator.colorPickHotKeyID
        )
        // 下载常驻须挡住番茄终局 sticky，否则「打开」不在树上、整段点穿。
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldBlockFocusCompletedSticky(downloadCompactActive: true)
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldBlockFocusCompletedSticky(downloadCompactActive: false)
        )
    }

    func test_downloadComplete_resolveFinalAfterTempRename() {
        XCTAssertEqual(DownloadPathLogic.matchedTempSuffix("a.dmg.crdownload"), ".crdownload")
        XCTAssertEqual(DownloadPathLogic.matchedTempSuffix("Unconfirmed 123.crdownload"), ".crdownload")
        XCTAssertEqual(DownloadPathLogic.matchedTempSuffix("未确认 121328.crdownload"), ".crdownload")
        XCTAssertNil(DownloadPathLogic.matchedTempSuffix("a.dmg"))
        XCTAssertTrue(DownloadPathLogic.isUnconfirmedTempBase("Unconfirmed 123"))
        XCTAssertTrue(DownloadPathLogic.isUnconfirmedTempBase("未确认 121328"))
        XCTAssertFalse(DownloadPathLogic.isUnconfirmedTempBase("googlechrome (5).dmg"))
        XCTAssertEqual(
            DownloadPathLogic.canonicalBaseName("googlechrome (5).dmg"),
            "googlechrome.dmg"
        )

        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ridge-download-resolve-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let old = dir.appendingPathComponent("googlechrome.dmg")
        FileManager.default.createFile(atPath: old.path, contents: Data("old".utf8))
        // 把旧文件 mtime 拨到过去，模拟「早已存在的同名」。
        try? FileManager.default.setAttributes(
            [.modificationDate: Date(timeIntervalSinceNow: -3600)],
            ofItemAtPath: old.path
        )

        let fresh = dir.appendingPathComponent("googlechrome (5).dmg")
        FileManager.default.createFile(atPath: fresh.path, contents: Data("new".utf8))

        // 旧同名不能当 preferred；短窗应落到刚下的 (5)。
        let resolved = DownloadPathLogic.resolveFinalURL(
            preferredPath: old.path,
            displayName: "googlechrome.dmg",
            placeholderName: "正在下载",
            directory: dir,
            entries: [old, fresh],
            recentWindow: 60,
            notBefore: Date(timeIntervalSinceNow: -30)
        )
        XCTAssertEqual(resolved?.lastPathComponent, "googlechrome (5).dmg")

        // 中文未确认：无 displayName，靠短窗最新成品。
        let resolvedRecent = DownloadPathLogic.resolveFinalURL(
            preferredPath: nil,
            displayName: nil,
            placeholderName: "正在下载",
            directory: dir,
            entries: [old, fresh],
            recentWindow: 60,
            notBefore: Date(timeIntervalSinceNow: -30)
        )
        XCTAssertEqual(resolvedRecent?.lastPathComponent, "googlechrome (5).dmg")
    }

    func test_downloadProgressLookup_safariPackageTotal() {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ridge-dl-safari-\(UUID().uuidString)", isDirectory: true)
        let pkg = dir.appendingPathComponent("Sample.dmg.download", isDirectory: true)
        try? FileManager.default.createDirectory(at: pkg, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let info: [String: Any] = [
            "DownloadEntryProgressBytesSoFar": 40,
            "DownloadEntryProgressTotalToLoad": 160,
        ]
        let infoURL = pkg.appendingPathComponent("Info.plist")
        let data = try? PropertyListSerialization.data(
            fromPropertyList: info,
            format: .xml,
            options: 0
        )
        try? data?.write(to: infoURL)

        let snap = DownloadProgressLookup.snapshot(tempURL: pkg, displayName: "Sample.dmg")
        XCTAssertEqual(snap.receivedBytes, 40)
        XCTAssertEqual(snap.totalBytes, 160)

        let item = DownloadCompleteItem(
            path: pkg.path,
            fileName: "Sample.dmg",
            phase: .downloading,
            bytesReceived: snap.receivedBytes,
            totalBytes: snap.totalBytes
        )
        XCTAssertEqual(item.progressFraction, 0.25)
    }

    func test_systemFocusTip_detailAndOffSymbol() {
        XCTAssertEqual(SystemFocusPalette.offSymbol(from: "moon.fill"), "moon.slash.fill")
        XCTAssertEqual(SystemFocusPalette.offSymbol(from: "brain.head.profile"), "brain.head.profile.slash")
        // 自定义表情图标无 slash；关闭态沿用原名。
        XCTAssertEqual(SystemFocusPalette.offSymbol(from: "emoji.face.grinning"), "emoji.face.grinning")
        // 私有符号（游戏火箭等）公开 Image(systemName:) 为空，须走私有 CoreGlyphs。
        XCTAssertTrue(SystemFocusSymbol.canResolve("emoji.face.grinning"))
        XCTAssertTrue(SystemFocusSymbol.canResolve("rocket.fill"))
        let emojiImg = SystemFocusSymbol.nsImage(named: "emoji.face.grinning", pointSize: 14)
        XCTAssertGreaterThan(emojiImg.size.width, 0)
        let until = SystemFocusNoticeCard.previewNotice(preview: .onUntil)
        XCTAssertEqual(until.kind, .on)
        XCTAssertTrue(until.detail.contains("18:00"))
        let opened = SystemFocusNoticeCard.previewNotice(preview: .onOpened)
        XCTAssertEqual(opened.detail, L10n.SystemFocus.openedBadge)
        XCTAssertEqual(opened.name, L10n.SystemFocus.fallbackSleep)
        XCTAssertEqual(opened.symbolImageName, "bed.double.fill")
        let off = SystemFocusNoticeCard.previewNotice(preview: .off)
        XCTAssertEqual(off.kind, .off)
        XCTAssertEqual(off.detail, L10n.SystemFocus.closedBadge)
        XCTAssertEqual(off.name, L10n.SystemFocus.fallbackSleep)
        let onPayload = IslandNoticePayload.systemFocusOn(until)
        XCTAssertTrue(onPayload.usesNotchWingChrome)
        XCTAssertFalse(onPayload.usesNetworkLinkWing)
        // C 类：secondary 队列，可与音乐/专注并排成半岛。
        XCTAssertEqual(onPayload.displayLane, .secondary)
        // 内置勿扰：库内英文名不得直接上岛。
        XCTAssertEqual(L10n.SystemFocus.fallbackDoNotDisturb, "勿扰模式")
        XCTAssertEqual(until.name, L10n.SystemFocus.fallbackDoNotDisturb)
        // 睡眠 tint → mint；开启态用模式色。
        let mint = SystemFocusPalette.accent(for: "systemMintColor", active: true)
        XCTAssertNotEqual(mint, SystemFocusPalette.activeAccent)
        XCTAssertEqual(
            SystemFocusPalette.accent(for: "systemMintColor", active: false),
            SystemFocusPalette.offIcon
        )
    }

    func test_islandNoticePayload_peripheralConnectedIsTransient() {
        let notice = BatteryPeripheralNotice(
            id: "test.connect",
            deviceID: "d1",
            deviceName: "Mouse",
            kind: .mouse,
            percent: 80,
            threshold: 0,
            detail: "connected"
        )
        let payload = IslandNoticePayload.peripheralConnected(notice)
        XCTAssertEqual(payload.autoDismissNanoseconds, UInt64(IslandTipDuration.defaultSeconds) * 1_000_000_000)
        XCTAssertEqual(payload.sourceTag, "battery.connect")
        XCTAssertFalse(payload.usesNotchWingChrome, "接入走展开态大面板")
        XCTAssertTrue(payload.usesExpandedNoticePanel)
        XCTAssertEqual(
            PeripheralBatteryNoticeCard.cleanedDeviceName("妙控鼠标 2 0x3C44"),
            "妙控鼠标 2"
        )
    }

    func test_widgetLibraryFamily_tipNeverPlacesContentDirectly() {
        XCTAssertFalse(WidgetLibraryFamily.tip.placesContentDirectlyOnIsland)
        XCTAssertFalse(WidgetLibraryFamily.live.placesContentDirectlyOnIsland)
        XCTAssertTrue(WidgetLibraryFamily.panel.placesContentDirectlyOnIsland)
    }

    @MainActor
    func test_widgetLibraryFamily_tipAndClosedLiveRejectedFromContentPage() {
        LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "testReset")
        LiveIslandGate.shared.close(LiveIslandGate.batteryID, reason: "testReset")
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.meeting"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage(LiveIslandGate.mediaID))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage(LiveIslandGate.batteryID))
        XCTAssertTrue(WidgetLibraryFamily.allowsIslandContentPage("builtin.focusTimer"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("system.controlDeck.volume"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("system.controlDeck.shelf"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.worldClock"))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage("builtin.stocks"))
    }

    /// live-invite-removed：实况有状态时 admit 即可上岛，不再依赖「打开」邀请 tip。
    @MainActor
    func test_liveInviteRemoved_admitAllowsContentPage() {
        LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "testReset")
        LiveIslandGate.shared.close(LiveIslandGate.batteryID, reason: "testReset")
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage(LiveIslandGate.mediaID))
        LiveIslandGate.shared.admit(LiveIslandGate.mediaID, reason: "test")
        XCTAssertTrue(WidgetLibraryFamily.allowsIslandContentPage(LiveIslandGate.mediaID))
        // 电量已改控制中心：admit 无效，仍不上岛分页。
        LiveIslandGate.shared.admit(LiveIslandGate.batteryID, reason: "test")
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage(LiveIslandGate.batteryID))
        LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "testReset")
        LiveIslandGate.shared.close(LiveIslandGate.batteryID, reason: "testReset")
    }

    /// 媒体展开下限须高于小岛，否则底栏暂停/切歌落在 interactiveFrame 外。
    func test_mediaExpandedContentSize_tallerThanCompactIsland() {
        let panel = MediaExpandedContentSize.panelSize()
        XCTAssertGreaterThan(
            panel.height,
            NotchGeometry.compactPanelHeight(notchHeight: NotchGeometry.compactIslandHeight) + 40
        )
        XCTAssertEqual(
            panel.width,
            MediaExpandedContentSize.contentWidth + IslandChrome.horizontalInsetTotal,
            accuracy: 0.5
        )
        XCTAssertGreaterThanOrEqual(MediaExpandedContentSize.minContentHeight, 130)
    }

    /// 媒体展开不得把控制台等它页残留大尺寸继续 max 抬高（否则保展开热区远大于可见媒体岛）。
    func test_islandHoverRetention_mediaExpandStripsOtherPagePanelResidue() {
        let floor = MediaExpandedContentSize.panelSize()
        let controlDeckResidue = CGSize(width: 660, height: 300)
        let stripped = MediaExpandedContentSize.resolvedExpandPanelSize(current: controlDeckResidue)
        XCTAssertEqual(stripped.width, floor.width, accuracy: 0.5)
        XCTAssertEqual(stripped.height, floor.height, accuracy: 0.5)

        let compactPending = CGSize(width: 171, height: 32)
        let grown = MediaExpandedContentSize.resolvedExpandPanelSize(current: compactPending)
        XCTAssertEqual(grown.width, floor.width, accuracy: 0.5)
        XCTAssertEqual(grown.height, floor.height, accuracy: 0.5)

        let alreadyMedia = CGSize(width: floor.width + 12, height: floor.height + 8)
        let kept = MediaExpandedContentSize.resolvedExpandPanelSize(current: alreadyMedia)
        XCTAssertEqual(kept.width, alreadyMedia.width, accuracy: 0.5)
        XCTAssertEqual(kept.height, alreadyMedia.height, accuracy: 0.5)
    }

    /// 媒体设置预览：收起贴真岛定高；展开顶用可见 inset（>0），底=媒体专用 bottomInset。
    func test_mediaPreviewChrome_matchesLiveIslandInsets() {
        XCTAssertEqual(MediaPreviewChrome.compactHorizontal, 10)
        XCTAssertEqual(
            MediaPreviewChrome.compactContentHeight,
            max(0, NotchGeometry.compactPanelHeight(notchHeight: NotchGeometry.compactIslandHeight) - 4),
            accuracy: 0.5
        )
        XCTAssertEqual(
            MediaPreviewChrome.expandedTop,
            IslandChrome.previewExpandedVisibleTopInset(),
            accuracy: 0.5
        )
        XCTAssertGreaterThan(MediaPreviewChrome.expandedTop, 0)
        XCTAssertEqual(MediaPreviewChrome.expandedBottom, MediaExpandedContentSize.bottomInset)
        XCTAssertEqual(MediaPreviewChrome.expandedHorizontal, IslandChrome.contentHorizontal)
        // 真岛面板下限 = 底对齐上探后的顶距 + 内容 + 媒体底距；预览顶距另走 MediaPreviewChrome.expandedTop。
        let notchH = MediaExpandedContentSize.fallbackNotchHeight
        let panel = MediaExpandedContentSize.panelSize(notchHeight: notchH)
        let overhang = MediaExpandedMetrics.artworkSide - MediaExpandedMetrics.titleArtistBlockHeight
        XCTAssertEqual(
            MediaExpandedContentSize.topInset(notchHeight: notchH),
            notchH - overhang + MediaExpandedMetrics.notchTitleTopGap,
            accuracy: 0.5
        )
        XCTAssertEqual(
            panel.height,
            MediaExpandedContentSize.topInset(notchHeight: notchH)
                + MediaExpandedContentSize.minContentHeight
                + MediaExpandedContentSize.bottomInset,
            accuracy: 0.5
        )
    }

    /// 收起态小岛：高度统一；壳宽跟内容走（播放收起仅封面+律动，明显窄于番茄待命）。
    func test_compactIsland_sharedHeightAndMediaWidth() {
        let notchW: CGFloat = 178
        let clear = IslandChrome.wingTipCenterClearWidth(
            notchWidth: notchW,
            isCapsulePresentation: false
        )
        // 高度：全岛 / 半岛收起与翼 tip 预备高同一口径。
        XCTAssertEqual(
            IslandChrome.preparedWingTipPanelSize(notchWidth: notchW, notchHeight: 32).height,
            NotchGeometry.compactPanelHeight(notchHeight: 32),
            accuracy: 0.5
        )
        XCTAssertEqual(
            NotchGeometry.compactPeninsulaPanelHeight(notchHeight: 32),
            NotchGeometry.compactPanelHeight(notchHeight: 32),
            accuracy: 0.5
        )
        // 播放收起：封面 | 刘海 | 律动；不得沿用写死宽。
        let media = NotchGeometry.mediaCompactPanelWidth(notchWidth: notchW)
        XCTAssertEqual(
            media,
            NotchGeometry.standbyPanelWidth(
                left: MediaCompactStandbyMetrics.artworkSide,
                right: MediaRhythmEqualizerMetrics.compactFrameWidth,
                notchWidth: notchW
            ),
            accuracy: 0.5
        )
        let countdown = NotchGeometry.focusTimerStandbyWidth(
            remainingSeconds: 1_500,
            extendStepMinutes: 5,
            notchWidth: notchW
        )
        XCTAssertLessThan(media - clear, countdown - clear, "收起仅封面+律动，应明显窄于番茄待命")
        // 胶囊态（无刘海）：左右内容并成一颗，只留一道中缝。
        XCTAssertEqual(
            NotchGeometry.mediaCompactPanelWidth(notchWidth: notchW, isCapsulePresentation: true),
            MediaCompactStandbyMetrics.artworkSide
                + MediaRhythmEqualizerMetrics.compactFrameWidth
                + IslandChrome.capsuleWingTipCenterGap
                + IslandChrome.contentHorizontal * 2,
            accuracy: 0.5
        )
        // 下载待命：进行中 / 完成都按内容算宽，不写死 380。
        let downloading = NotchGeometry.downloadStandbyWidth(
            phase: .downloading,
            showsOpenShortcutChip: false,
            shortcutLabel: "",
            notchWidth: notchW
        )
        let completed = NotchGeometry.downloadStandbyWidth(
            phase: .completed,
            showsOpenShortcutChip: false,
            shortcutLabel: "",
            notchWidth: notchW
        )
        XCTAssertGreaterThan(downloading, clear + IslandChrome.contentHorizontal * 2)
        XCTAssertGreaterThan(completed, clear + IslandChrome.contentHorizontal * 2)
        // 正计时：左右翼等宽，翼宽恒按「分:秒」档文案宽；出小时只滚动不改宽。
        let countUpSlot = NotchGeometry.focusTimerCountUpSlotWidth()
        let countUp45 = NotchGeometry.focusTimerCountUpStandbyWidth(notchWidth: notchW)
        XCTAssertEqual(
            countUp45,
            NotchGeometry.standbyPanelWidth(left: countUpSlot, right: countUpSlot, notchWidth: notchW),
            accuracy: 0.5
        )
        XCTAssertEqual(
            countUpSlot,
            IslandTextMetrics.width(
                of: FocusTimerFormatting.countUpClock(45),
                fontSize: 15,
                weight: .semibold,
                design: .monospaced
            ),
            accuracy: 0.5,
            "翼宽以「分:秒」档文案宽为准"
        )
        XCTAssertGreaterThan(
            IslandTextMetrics.width(
                of: FocusTimerFormatting.countUpClock(3_600),
                fontSize: 15,
                weight: .semibold,
                design: .monospaced
            ),
            countUpSlot,
            "出小时文案更宽，须在翼宽内滚动而非加宽"
        )
        // 两套公式互不复用：倒计时按自身时长文案，剩余出「三位数分钟」档时岛更宽；正计时恒按「分:秒」档。
        XCTAssertGreaterThan(
            NotchGeometry.focusTimerStandbyWidth(
                remainingSeconds: 36_000,
                extendStepMinutes: 5,
                notchWidth: notchW
            ),
            countUp45 + 1,
            "正计时岛不得复用倒计时待命宽"
        )
        XCTAssertEqual(
            FocusTimerFormatting.countUpClock(45),
            "00:45",
            "不足 1 分也显示分:秒，禁止只露秒把「分」藏掉"
        )
        XCTAssertEqual(
            FocusTimerFormatting.countUpClock(90),
            "01:30"
        )
        XCTAssertEqual(
            FocusTimerFormatting.countUpClock(1 * 3600 + 27 * 60 + 32),
            "01:27:32"
        )
        // 库卡待命外框 290×30（详情另走 standby）；环径令牌保留供双翼小标对齐参考。
        XCTAssertEqual(FocusTimerCompactMetrics.progressRingDiameter, 22)
        XCTAssertEqual(SettingsIslandPreviewWidth.library, 290)
        XCTAssertEqual(SettingsIslandPreviewWidth.tipBarHeight, 30)
        XCTAssertEqual(SettingsIslandPreviewWidth.tip, 360)
    }

    /// 待命壳宽公式必须等于内容实际排布宽（公式与 `IslandNotchWingTipRow` 同源）。
    /// 离屏 `NSHostingView.fittingSize` 量真实排布，防「公式改了、视图没改」。
    @MainActor
    func test_standbyShellWidth_matchesLaidOutContent() {
        let notchW: CGFloat = 179
        let notchH: CGFloat = 32
        let inset = IslandChrome.horizontalInsetTotal

        func fittingWidth<V: View>(_ view: V, capsule: Bool) -> CGFloat {
            let hosting = NSHostingView(
                rootView: view
                    .environment(\.islandNotchWidth, notchW)
                    .environment(\.islandNotchHeight, notchH)
                    .environment(\.islandUsesCapsulePresentation, capsule)
            )
            hosting.layoutSubtreeIfNeeded()
            return hosting.fittingSize.width
        }

        for capsule in [false, true] {
            let media = fittingWidth(
                MediaCompactStandbyView(
                    title: "Sample",
                    artwork: nil,
                    elapsedText: "02:14",
                    isPlaying: false,
                    animatedEqualizer: false
                ),
                capsule: capsule
            )
            XCTAssertEqual(
                media,
                NotchGeometry.mediaCompactPanelWidth(
                    notchWidth: notchW,
                    isCapsulePresentation: capsule
                ) - inset,
                accuracy: 1,
                "媒体收起：壳宽须等于内容排布宽（capsule=\(capsule)）"
            )

            let countdown = fittingWidth(
                FocusTimerStandbyView(snapshot: .runningStandbyPreview, extendStepMinutes: 5),
                capsule: capsule
            )
            XCTAssertEqual(
                countdown,
                NotchGeometry.focusTimerStandbyWidth(
                    remainingSeconds: FocusTimerSnapshot.runningStandbyPreview.remainingSeconds,
                    extendStepMinutes: 5,
                    notchWidth: notchW,
                    isCapsulePresentation: capsule
                ) - inset,
                accuracy: 1,
                "倒计时待命：壳宽须等于内容排布宽（capsule=\(capsule)）"
            )

            let countUp = fittingWidth(
                FocusTimerStandbyView(snapshot: .countUpPreview),
                capsule: capsule
            )
            XCTAssertEqual(
                countUp,
                NotchGeometry.focusTimerCountUpStandbyWidth(
                    notchWidth: notchW,
                    isCapsulePresentation: capsule
                ) - inset,
                accuracy: 1,
                "正计时待命：壳宽须等于内容排布宽（capsule=\(capsule)）"
            )

            for fraction in [0.04, 0.4, 1.0] {
                let downloading = fittingWidth(
                    DownloadCompactStandbyView(
                        fileName: "sample.zip",
                        phase: .downloading,
                        progressFraction: fraction
                    ),
                    capsule: capsule
                )
                XCTAssertEqual(
                    downloading,
                    NotchGeometry.downloadStandbyWidth(
                        phase: .downloading,
                        showsOpenShortcutChip: false,
                        shortcutLabel: "",
                        notchWidth: notchW,
                        isCapsulePresentation: capsule
                    ) - inset,
                    accuracy: 1,
                    "下载进行中：壳宽须等于内容排布宽（fraction=\(fraction) capsule=\(capsule)）"
                )
            }
        }
    }

    /// 翼 tip 行须上报左右实测宽：壳据此偏移 `(右 − 左) / 2` 让中空对准硬件刘海，
    /// 只把行居中在壳里会让宽侧伸进刘海被挡（2026-12-15 实测 17 个状态被遮挡）。
    @MainActor
    func test_islandWingTipRow_reportsSideWidthsForNotchAlignment() {
        final class Box {
            var left: CGFloat = -1
            var right: CGFloat = -1
        }
        let box = Box()
        let hosting = NSHostingView(
            rootView: IslandNotchWingTipRow(centerClearWidth: 179, height: 32) {
                Color.white.frame(width: 60, height: 10)
            } right: {
                Color.white.frame(width: 20, height: 10)
            }
            .onPreferenceChange(IslandWingLeftWidthKey.self) { box.left = $0 }
            .onPreferenceChange(IslandWingRightWidthKey.self) { box.right = $0 }
        )
        hosting.frame = CGRect(x: 0, y: 0, width: 400, height: 32)
        hosting.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        XCTAssertEqual(box.left, 60, accuracy: 0.5, "左内容实测宽须上报")
        XCTAssertEqual(box.right, 20, accuracy: 0.5, "右内容实测宽须上报")
    }

    /// 翼排布偏移只应在变化时通知可点区重算。
    @MainActor
    func test_islandWingAlignment_updatesOnlyOnChange() {
        let alignment = IslandWingAlignment()
        var changes = 0
        alignment.onChange = { changes += 1 }
        alignment.update(-17.5, left: 86.5, right: 51.5)
        alignment.update(-17.5, left: 86.5, right: 51.5)
        XCTAssertEqual(alignment.horizontalOffset, -17.5, accuracy: 0.01)
        XCTAssertEqual(changes, 1, "同值不得重复通知")
        alignment.update(0, left: 0, right: 0)
        XCTAssertEqual(alignment.horizontalOffset, 0, accuracy: 0.01)
        XCTAssertEqual(changes, 2)
    }

    /// 根视图必须撑满浮层窗并顶对齐：壳是固定尺寸，宿主只会把根内容**居中**放进 1438×384 的窗，
    /// 丢了外层撑满 frame 岛会掉到窗口竖向中心（2026-12-15 实测离屏顶 176pt）。
    @MainActor
    func test_islandRoot_fillsOverlayWindowTopAligned() {
        func firstShellView(_ view: NSView) -> NSView? {
            for sub in view.subviews {
                if abs(sub.frame.height - 32) < 1, sub.frame.width < 400 { return sub }
                if let hit = firstShellView(sub) { return hit }
            }
            return nil
        }

        let windowSize = CGSize(width: 1438, height: 384)
        let hosting = NSHostingView(
            rootView: IslandContentView(
                viewModel: IslandViewModel(),
                settings: IslandSettings.shared,
                runtime: WidgetRuntime.shared,
                overlayUsesCapsule: false,
                overlayNotchHeight: 32,
                overlayNotchWidth: 179,
                overlayHidesIdleVisual: false
            )
        )
        hosting.frame = CGRect(origin: .zero, size: windowSize)
        hosting.layoutSubtreeIfNeeded()
        guard let shell = firstShellView(hosting) else {
            return XCTFail("宿主内未找到 32pt 高的壳视图")
        }
        XCTAssertEqual(shell.frame.minY, 0, accuracy: 0.5, "壳须贴浮层窗顶")
        XCTAssertEqual(shell.frame.midX, windowSize.width / 2, accuracy: 0.5, "壳须水平居中")
    }

    /// 全岛 / 半岛收起均与刘海齐平；翼 tip 预备高跟音乐全岛；禁止再 −1 / +1。
    func test_compactIsland_heightMatchesNotchBottomAlignment() {
        XCTAssertEqual(NotchGeometry.compactHeightExtra, 0, accuracy: 0.001)
        XCTAssertEqual(NotchGeometry.compactPeninsulaHeightExtra, 0, accuracy: 0.001)
        for notchH: CGFloat in [30, 32, 33, 37] {
            let full = NotchGeometry.compactPanelHeight(notchHeight: notchH)
            let peninsula = NotchGeometry.compactPeninsulaPanelHeight(notchHeight: notchH)
            let wingTip = IslandChrome.preparedWingTipPanelSize(
                notchWidth: 160,
                notchHeight: notchH
            ).height
            XCTAssertEqual(
                full,
                notchH + NotchGeometry.compactHeightExtra,
                accuracy: 0.5,
                "full notchH=\(notchH)"
            )
            XCTAssertEqual(
                wingTip,
                full,
                accuracy: 0.5,
                "翼 tip 须与音乐全岛同高，禁叠 compactTipBottom；notchH=\(notchH)"
            )
            XCTAssertEqual(
                peninsula,
                notchH + NotchGeometry.compactPeninsulaHeightExtra,
                accuracy: 0.01,
                "peninsula notchH=\(notchH)"
            )
            XCTAssertEqual(
                IslandChrome.preparedDualFlushPanelSize(notchWidth: 172, notchHeight: notchH).height,
                peninsula,
                accuracy: 0.01,
                "dualFlush notchH=\(notchH)"
            )
        }
        // 预览 fallback 仍表示典型刘海高（不含加高）。
        XCTAssertLessThanOrEqual(NotchGeometry.compactIslandHeight, 34)
        XCTAssertEqual(
            MediaPreviewChrome.compactContentHeight,
            max(0, NotchGeometry.compactPanelHeight(notchHeight: NotchGeometry.compactIslandHeight) - 4),
            accuracy: 0.5
        )
    }

    /// media-compact-not-resident：媒体大面板默认关闭；悬停准入后 close 须再拒绝（勿用 open，避免测里拉起 MediaRemote）。
    @MainActor
    func test_mediaCompactNotResident_gateClosedUntilOpen() {
        LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "testReset")
        XCTAssertFalse(LiveIslandGate.shared.isOpened(LiveIslandGate.mediaID))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage(LiveIslandGate.mediaID))

        // 产品上是 compactHover → open；闸门语义与 admit 相同，测 admit 避免 ensureInstance 拖死。
        LiveIslandGate.shared.admit(LiveIslandGate.mediaID, reason: "testCompactHover")
        XCTAssertTrue(LiveIslandGate.shared.isOpened(LiveIslandGate.mediaID))
        XCTAssertTrue(WidgetLibraryFamily.allowsIslandContentPage(LiveIslandGate.mediaID))

        LiveIslandGate.shared.close(LiveIslandGate.mediaID, reason: "testCollapse")
        XCTAssertFalse(LiveIslandGate.shared.isOpened(LiveIslandGate.mediaID))
        XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage(LiveIslandGate.mediaID))
        XCTAssertFalse(WidgetRuntime.shared.isDemanding(LiveIslandGate.mediaID))
    }

    /// media-compact-not-resident：非复制 D 满岛覆盖时不算「正显示播放小岛」。
    @MainActor
    func test_mediaCompactNotResident_meetingTipBlocksVisibleCompact() {
        IslandNoticeCenter.shared.dismiss(id: nil)
        XCTAssertNil(IslandNoticeCenter.shared.current)
        // 久坐等 D 满岛盖住常驻；layout 无 .media → 不得开媒体。
        IslandNoticeCenter.shared.present(
            .moveReminder(.init(id: "media-hover-guard", activeMinutes: 45, restMinutes: 5))
        )
        XCTAssertNotNil(IslandNoticeCenter.shared.current)
        XCTAssertFalse(
            MediaCompactPresence.isVisiblyShowingCompact,
            "非复制 D 满岛时悬停不得开播放大面板"
        )
        IslandNoticeCenter.shared.dismiss(id: "media-hover-guard")
        XCTAssertNil(IslandNoticeCenter.shared.current)
    }

    /// media-compact-not-resident：左翼/刘海开媒体；右专注翼排除；仅专注翼不算。
    func test_mediaCompactNotResident_dualWingHoverCountsAsExpand() {
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForMediaCompact(
                notchHover: false,
                pointerOverCompactPanel: true,
                mediaCompactVisible: true,
                hoverExpandSuppressed: false,
                pointerOverFocusTrailingWing: false
            ),
            "播放小岛可见时悬停左翼须能开媒体"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForMediaCompact(
                notchHover: false,
                pointerOverCompactPanel: true,
                mediaCompactVisible: true,
                hoverExpandSuppressed: false,
                pointerOverFocusTrailingWing: true
            ),
            "右专注翼不得因悬停开媒体（留给 +Nm/暂停）"
        )
        XCTAssertTrue(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForMediaCompact(
                notchHover: true,
                pointerOverCompactPanel: false,
                mediaCompactVisible: true,
                hoverExpandSuppressed: false,
                pointerOverFocusTrailingWing: false
            ),
            "悬停刘海仍须展开"
        )
        // 刘海命中优先；即便误标 trailing 也不应挡刘海（调用方应保证互斥，闸门仍以 trailing 为准）。
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForMediaCompact(
                notchHover: true,
                pointerOverCompactPanel: false,
                mediaCompactVisible: true,
                hoverExpandSuppressed: false,
                pointerOverFocusTrailingWing: true
            ),
            "右翼标记时即便 notchHover 也不开媒体"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForMediaCompact(
                notchHover: false,
                pointerOverCompactPanel: true,
                mediaCompactVisible: false,
                hoverExpandSuppressed: false
            ),
            "仅专注待命翼不得因悬停开媒体"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.shouldExpandCollapsedForMediaCompact(
                notchHover: false,
                pointerOverCompactPanel: true,
                mediaCompactVisible: true,
                hoverExpandSuppressed: true
            ),
            "拖文件松手冷却中不得展开"
        )

        let notch = CGRect(x: 100, y: 0, width: 200, height: 32)
        XCTAssertTrue(
            IslandExpandedPanelPolicy.isPointerOverMediaFocusTrailingWing(
                mouse: CGPoint(x: 320, y: 16),
                notchFrame: notch,
                mediaFocusDualVisible: true
            )
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.isPointerOverMediaFocusTrailingWing(
                mouse: CGPoint(x: 80, y: 16),
                notchFrame: notch,
                mediaFocusDualVisible: true
            ),
            "左翼不算专注 trailing"
        )
        XCTAssertFalse(
            IslandExpandedPanelPolicy.isPointerOverMediaFocusTrailingWing(
                mouse: CGPoint(x: 320, y: 16),
                notchFrame: notch,
                mediaFocusDualVisible: false
            ),
            "非双翼时不算"
        )
    }
}
