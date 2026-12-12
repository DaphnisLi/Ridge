import XCTest
@testable import Ridge

/// 岛测试台：DEBUG 策略与播种参数；不测 UI。
final class IslandTestLabTests: XCTestCase {
    #if DEBUG
    func test_meetingSeederUrgencyOffsetsMatchLeadRules() {
        let relaxed = IslandTestLabMeetingSeeder.secondsUntilStart(for: .relaxed)
        let warning = IslandTestLabMeetingSeeder.secondsUntilStart(for: .warning)
        let critical = IslandTestLabMeetingSeeder.secondsUntilStart(for: .critical)
        XCTAssertEqual(MeetingLeadUrgency.resolve(secondsToStart: relaxed), .relaxed)
        XCTAssertEqual(MeetingLeadUrgency.resolve(secondsToStart: warning), .warning)
        XCTAssertEqual(MeetingLeadUrgency.resolve(secondsToStart: critical), .critical)
        XCTAssertGreaterThan(relaxed, 5 * 60)
        XCTAssertGreaterThan(warning, 2 * 60)
        XCTAssertLessThanOrEqual(warning, 5 * 60)
        XCTAssertLessThanOrEqual(critical, 2 * 60)
    }

    func test_meetingSeederSampleURLsParse() {
        for platform in MeetingPlatform.supportedForJoin {
            let url = IslandTestLabMeetingSeeder.sampleJoinURL(for: platform)
            XCTAssertFalse(url.absoluteString.isEmpty, platform.rawValue)
        }
    }

    @MainActor
    func test_clearAllTestDataDismissesNotices() {
        let center = IslandNoticeCenter.shared
        center.dismiss(id: nil)
        defer { center.dismiss(id: nil) }

        center.present(
            .ramPressure(
                .init(
                    id: "lab.clear.ram",
                    ramUsedBytes: 1,
                    ramPercent: 96,
                    topAppName: "Xcode",
                    topAppMemoryBytes: 1
                )
            )
        )
        XCTAssertNotNil(center.current)

        IslandTestHarness.shared.clearAllTestData()

        XCTAssertNil(center.current)
        XCTAssertNil(center.slots.secondary)
        XCTAssertEqual(IslandTestHarness.shared.statusMessage, L10n.TestLab.statusClearedAll)
    }
    #else
    func test_testLabExcludedFromRelease() {
        XCTAssertTrue(true, "Release 不编译测试台类型")
    }
    #endif
}
