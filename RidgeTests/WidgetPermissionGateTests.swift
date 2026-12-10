import XCTest
@testable import Ridge

final class WidgetPermissionGateTests: XCTestCase {
    func test_needs_meetingRequiresCalendar() {
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "builtin.meeting"), [.calendar])
    }

    func test_needs_captureWidgetsRequireScreenCapture() {
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "builtin.colorPick"), [.screenCapture])
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "builtin.ocrSelect"), [.screenCapture])
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "builtin.screenRecord"), [.screenCapture])
        XCTAssertEqual(
            WidgetPermissionGate.needs(forWidgetID: "builtin.screenshot"),
            [.screenCapture, .accessibility]
        )
        XCTAssertEqual(WidgetPermissionGate.needs(forDeckModule: "volume"), [.screenCapture])
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "system.controlDeck.volume"), [.screenCapture])
    }

    func test_needs_batteryRequiresBluetooth() {
        XCTAssertEqual(WidgetPermissionGate.needs(forDeckModule: "battery"), [.bluetooth])
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "system.controlDeck.battery"), [.bluetooth])
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "builtin.peripheralTip"), [.bluetooth])
    }

    func test_needs_networkLinkRequiresLocation() {
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "builtin.networkLinkTip"), [.location])
    }

    func test_needs_systemFocusRequiresFullDisk() {
        XCTAssertEqual(WidgetPermissionGate.needs(forWidgetID: "builtin.systemFocusTip"), [.fullDiskAccess])
    }

    func test_needs_permissionFreeWidgetsEmpty() {
        XCTAssertTrue(WidgetPermissionGate.needs(forWidgetID: "builtin.media").isEmpty)
        XCTAssertTrue(WidgetPermissionGate.needs(forWidgetID: "builtin.focusTimer").isEmpty)
        XCTAssertTrue(WidgetPermissionGate.needs(forWidgetID: "builtin.copiedNotice").isEmpty)
        XCTAssertTrue(WidgetPermissionGate.needs(forWidgetID: "builtin.macBatteryTip").isEmpty)
        XCTAssertTrue(WidgetPermissionGate.needs(forWidgetID: "builtin.downloadComplete").isEmpty)
        XCTAssertTrue(WidgetPermissionGate.needs(forDeckModule: "shelf").isEmpty)
        XCTAssertTrue(WidgetPermissionGate.needs(forDeckModule: "projects").isEmpty)
    }

    func test_defaults_contentWidgetsStartDisabled() {
        let disabled = Set(WidgetSettings.Defaults.disabled)
        XCTAssertTrue(disabled.contains("builtin.meeting"))
        XCTAssertFalse(disabled.contains("builtin.colorPick"))
        XCTAssertFalse(disabled.contains("builtin.ocrSelect"))
        XCTAssertFalse(disabled.contains("builtin.screenshot"))
        XCTAssertFalse(disabled.contains("builtin.screenRecord"))
        XCTAssertTrue(disabled.contains("builtin.networkLinkTip"))
        XCTAssertTrue(disabled.contains("builtin.systemFocusTip"))
        XCTAssertTrue(disabled.contains("builtin.media"))
        XCTAssertTrue(disabled.contains("builtin.copiedNotice"))
        let passiveCount = WidgetLibraryLayout.defaultContentOrder
            .filter { !WidgetLibraryLayout.isActiveTool($0) }
            .count
        XCTAssertEqual(disabled.count, passiveCount)
        // 推荐清单 ⊆ 库序；其中被动项仍默认关（主动工具不进 disabled）。
        let recommended = Set(OnboardingProgress.recommendedWidgetIDs)
        XCTAssertTrue(recommended.isSubset(of: Set(WidgetLibraryLayout.defaultContentOrder)))
        let recommendedPassive = recommended.filter { !WidgetLibraryLayout.isActiveTool($0) }
        XCTAssertTrue(recommendedPassive.isSubset(of: disabled))
    }

    func test_onboardingRecommended_includesRecentTips() {
        let ids = Set(OnboardingProgress.recommendedWidgetIDs)
        for tip in [
            "builtin.macBatteryTip",
            "builtin.networkLinkTip",
            "builtin.systemFocusTip",
            "builtin.downloadComplete",
        ] {
            XCTAssertTrue(ids.contains(tip), tip)
        }
        XCTAssertFalse(ids.contains("builtin.airDropReceive"))
        XCTAssertEqual(
            OnboardingProgress.baselinePermissionNeeds,
            [.inputMonitoring, .accessibility]
        )
    }

    func test_onboardingPermissionQueue_dedupesNeedsFromSelectedWidgets() {
        var progress = OnboardingProgress.fresh()
        progress.selectedWidgetIDs = [
            "builtin.meeting",
            "builtin.colorPick",
            "builtin.ocrSelect",
            "builtin.peripheralTip",
            "builtin.networkLinkTip",
            "builtin.systemFocusTip"
        ]
        progress.rebuildPermissionQueue()
        XCTAssertEqual(
            progress.permissionQueue,
            [
                WidgetPermissionGate.Need.calendar.rawValue,
                WidgetPermissionGate.Need.screenCapture.rawValue,
                WidgetPermissionGate.Need.bluetooth.rawValue,
                WidgetPermissionGate.Need.location.rawValue,
                WidgetPermissionGate.Need.fullDiskAccess.rawValue,
                WidgetPermissionGate.Need.inputMonitoring.rawValue,
                WidgetPermissionGate.Need.accessibility.rawValue,
            ]
        )
    }

    func test_onboardingFresh_defaultQueueCoversAllGateNeeds() {
        var progress = OnboardingProgress.fresh()
        XCTAssertEqual(progress.selectedWidgetIDs, OnboardingProgress.recommendedWidgetIDs)
        progress.rebuildPermissionQueue()
        let needs = Set(progress.permissionQueue)
        for raw in [
            WidgetPermissionGate.Need.calendar.rawValue,
            WidgetPermissionGate.Need.screenCapture.rawValue,
            WidgetPermissionGate.Need.bluetooth.rawValue,
            WidgetPermissionGate.Need.location.rawValue,
            WidgetPermissionGate.Need.fullDiskAccess.rawValue,
            WidgetPermissionGate.Need.inputMonitoring.rawValue,
            WidgetPermissionGate.Need.accessibility.rawValue,
        ] {
            XCTAssertTrue(needs.contains(raw), raw)
        }
        XCTAssertEqual(
            progress.allPermissionNeeds().map(\.rawValue),
            progress.permissionQueue
        )
    }
}
