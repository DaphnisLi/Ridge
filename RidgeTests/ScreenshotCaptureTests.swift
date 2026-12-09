import XCTest
@testable import Ridge

final class ScreenshotCaptureTests: XCTestCase {
    func test_screenshotMode_defaultsToShort() {
        XCTAssertEqual(ScreenshotMode.default, .short)
        XCTAssertEqual(ScreenshotMode.allCases, [.short, .long])
    }

    func test_screenshotWindowHitTest_cgAppKitRoundTrip() {
        let appKit = CGRect(x: 100, y: 200, width: 300, height: 400)
        let cg = ScreenshotWindowHitTest.cgRect(fromAppKit: appKit)
        let back = ScreenshotWindowHitTest.appKitRect(fromCG: cg)
        XCTAssertEqual(back.origin.x, appKit.origin.x, accuracy: 0.5)
        XCTAssertEqual(back.origin.y, appKit.origin.y, accuracy: 0.5)
        XCTAssertEqual(back.width, appKit.width, accuracy: 0.5)
        XCTAssertEqual(back.height, appKit.height, accuracy: 0.5)
    }

    func test_controlCenter_screenshotModeCopy() {
        XCTAssertEqual(L10n.ControlCenter.screenshotModeShort, "截屏")
        XCTAssertEqual(L10n.ControlCenter.screenshotModeLong, "长截屏")
        XCTAssertEqual(L10n.ControlCenter.screenshotModeToggleHint, "Tab")
        XCTAssertEqual(ScreenshotMode.toggleKeyCode, 48)
        XCTAssertEqual(ScreenshotMode.short.toggled(), .long)
        XCTAssertEqual(ScreenshotMode.long.toggled(), .short)
        XCTAssertTrue(LockedInvariants.CopiedNotice.isCopiedTipID("copy.screenshot.uuid"))
        XCTAssertFalse(LockedInvariants.CopiedNotice.isCopiedTipID("screenshot.copied"))
        XCTAssertEqual(IslandNoticePayload.screenCaptureTipID, "capture.screenshotTip")
        XCTAssertFalse(L10n.ControlCenter.screenshotNeedAccessibility.isEmpty)
        XCTAssertFalse(L10n.ControlCenter.screenshotNeedScreenCapture.isEmpty)
    }

    /// A 独占未撤时「已复制」进不了槽；撤后再投才能上岛。
    func test_screenshotGuide_mustDismissBeforeCopiedTip() {
        var slots = IslandNoticeSlots()
        slots = IslandNoticeSlotPolicy.applying(
            incoming: .screenCaptureTip,
            to: slots
        )!
        XCTAssertEqual(slots.primary?.id, IslandNoticePayload.screenCaptureTipID)

        let copy = IslandNoticePayload.clipboardCaptureHint(
            id: "copy.screenshot.test",
            text: "已复制截图",
            symbol: "camera.viewfinder"
        )
        XCTAssertNil(
            IslandNoticeSlotPolicy.applying(incoming: copy, to: slots),
            "独占截屏 tip 仍在时不得投递已复制"
        )

        slots = IslandNoticeSlotPolicy.dismissing(
            id: IslandNoticePayload.screenCaptureTipID,
            from: slots
        )
        XCTAssertNil(slots.primary)
        let after = IslandNoticeSlotPolicy.applying(incoming: copy, to: slots)
        XCTAssertEqual(after?.secondary?.id, copy.id)
    }
}
