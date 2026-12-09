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
        XCTAssertEqual(L10n.ControlCenter.screenshotModeToggleHint, "Tab 切换")
        XCTAssertEqual(ScreenshotMode.toggleKeyCode, 48)
        XCTAssertEqual(ScreenshotMode.short.toggled(), .long)
        XCTAssertEqual(ScreenshotMode.long.toggled(), .short)
        XCTAssertFalse(L10n.ControlCenter.screenshotNeedAccessibility.isEmpty)
        XCTAssertFalse(L10n.ControlCenter.screenshotNeedScreenCapture.isEmpty)
    }
}
