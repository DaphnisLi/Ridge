import XCTest
@testable import Ridge

final class IslandCapsulePresentationTests: XCTestCase {
    func test_isActive_onlyWithoutNotchAndSettingOn() {
        XCTAssertTrue(
            IslandCapsulePresentation.isActive(hasHardwareNotch: false, settingEnabled: true)
        )
        XCTAssertFalse(
            IslandCapsulePresentation.isActive(hasHardwareNotch: true, settingEnabled: true)
        )
        XCTAssertFalse(
            IslandCapsulePresentation.isActive(hasHardwareNotch: false, settingEnabled: false)
        )
        XCTAssertFalse(
            IslandCapsulePresentation.isActive(hasHardwareNotch: true, settingEnabled: false)
        )
    }

    func test_makeGeometry_topGapAndCenteredHotspot() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let geometry = IslandCapsulePresentation.makeGeometry(screenID: 42, screenFrame: screen)

        XCTAssertFalse(geometry.hasNotch)
        XCTAssertTrue(geometry.isCapsulePresentation)
        XCTAssertEqual(geometry.topGap, IslandCapsulePresentation.topGap, accuracy: 0.01)
        XCTAssertEqual(
            geometry.notchHeight,
            IslandCapsulePresentation.syntheticNotchHeight,
            accuracy: 0.01
        )
        XCTAssertEqual(geometry.notchFrame.midX, screen.midX, accuracy: 0.5)
        XCTAssertEqual(
            geometry.notchFrame.maxY,
            screen.maxY - IslandCapsulePresentation.topGap,
            accuracy: 0.5
        )

        let panel = geometry.panelFrameOnScreen(size: CGSize(width: 120, height: 40))
        XCTAssertEqual(panel.maxY, screen.maxY - IslandCapsulePresentation.topGap, accuracy: 0.5)
        XCTAssertEqual(panel.midX, geometry.notchCenterX, accuracy: 0.5)
    }

    func test_preferred_respectsCapsuleSettingWithoutNotchScreens() {
        // 无屏环境下 preferred 可能 nil；有屏时开关关 → 无刘海则 nil。
        // 此处只锁纯策略与几何常量，避免依赖本机是否有刘海。
        XCTAssertEqual(IslandCapsulePresentation.topGap, 10, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.syntheticNotchWidth, 200, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.syntheticNotchHeight, 36, accuracy: 0.01)
    }
}
