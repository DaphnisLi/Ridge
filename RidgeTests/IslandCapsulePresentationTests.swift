import XCTest
@testable import Ridge

final class IslandCapsulePresentationTests: XCTestCase {
    func test_isActive_onlyWithoutHardwareNotch() {
        XCTAssertTrue(IslandCapsulePresentation.isActive(hasHardwareNotch: false))
        XCTAssertFalse(IslandCapsulePresentation.isActive(hasHardwareNotch: true))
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

    func test_geometryConstants_locked() {
        XCTAssertEqual(IslandCapsulePresentation.topGap, 12, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.syntheticNotchWidth, 200, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.syntheticNotchHeight, 36, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.expandedContentInset, 16, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.cornerRadiusFloor, 28, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.idleHoverOutsetX, 28, accuracy: 0.01)
        XCTAssertEqual(IslandCapsulePresentation.idleHoverOutsetY, 10, accuracy: 0.01)
        XCTAssertGreaterThan(
            IslandCapsulePresentation.expandedContentInset,
            IslandChrome.contentBottom
        )
        XCTAssertTrue(
            IslandCapsulePresentation.usesExpandedContentInsets(surface: .expanded)
        )
        XCTAssertFalse(
            IslandCapsulePresentation.usesExpandedContentInsets(surface: .dualFlush)
        )
    }

    func test_hoverNotchFrame_expandsOnlyForCapsule() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let capsule = IslandCapsulePresentation.makeGeometry(screenID: 1, screenFrame: screen)
        let hover = IslandCapsulePresentation.hoverNotchFrame(for: capsule)
        XCTAssertLessThan(hover.minX, capsule.notchFrame.minX)
        XCTAssertGreaterThan(hover.width, capsule.notchFrame.width)

        let notch = NotchGeometry(
            screenID: 2,
            screenFrame: screen,
            notchFrame: CGRect(x: 800, y: 1040, width: 160, height: 32),
            hasNotch: true,
            topGap: 0
        )
        XCTAssertEqual(
            IslandCapsulePresentation.hoverNotchFrame(for: notch),
            notch.notchFrame
        )
    }

    func test_capsuleCornerRadiusFloor_appliedAboveSettingsDefault() {
        let radius = IslandBottomRadiusPolicy.applied(
            settingsRadius: 18,
            isNotchRightOrb: false,
            isControlDeckPage: false,
            panelWidth: 380,
            panelHeight: 160,
            isCapsulePresentation: true
        )
        XCTAssertEqual(radius, IslandCapsulePresentation.cornerRadiusFloor, accuracy: 0.01)

        let notchStyle = IslandBottomRadiusPolicy.applied(
            settingsRadius: 18,
            isNotchRightOrb: false,
            isControlDeckPage: false,
            panelWidth: 380,
            panelHeight: 160,
            isCapsulePresentation: false
        )
        XCTAssertEqual(notchStyle, 18, accuracy: 0.01)
    }

    func test_shouldHideIdleVisual_onlyCapsuleCollapsedWithoutContent() {
        XCTAssertTrue(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: false
            )
        )
        XCTAssertFalse(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: true,
                hasNotice: false,
                hasCompactResident: false
            )
        )
        XCTAssertFalse(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: true,
                hasCompactResident: false
            )
        )
        XCTAssertFalse(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: true
            )
        )
        XCTAssertFalse(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: false,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: false
            )
        )
    }

    /// catalog: `capsule-idle-empty-black` — 展开中必须显形（外接悬停控制台）；tip 闪空由先 collapse 兜住。
    func test_capsuleIdleEmptyBlack_expandedAlwaysShowsEvenWithoutPointer() {
        let expanded = IslandCapsulePresentation.effectiveExpandedForIdleHide(
            isExpanded: true,
            hasNotice: false,
            hasCompactResident: false,
            pointerOverIsland: false,
            settingsLivePreview: false
        )
        XCTAssertTrue(expanded)
        XCTAssertFalse(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: expanded,
                hasNotice: false,
                hasCompactResident: false
            )
        )
    }

    func test_capsuleIdleEmptyBlack_hoverExpandStillShows() {
        let hovering = IslandCapsulePresentation.effectiveExpandedForIdleHide(
            isExpanded: true,
            hasNotice: false,
            hasCompactResident: false,
            pointerOverIsland: true,
            settingsLivePreview: false
        )
        XCTAssertTrue(hovering)
        XCTAssertFalse(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: hovering,
                hasNotice: false,
                hasCompactResident: false
            )
        )
    }

    func test_capsuleIdleEmptyBlack_mediaCompactShowsWhileCollapsed() {
        XCTAssertFalse(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: true
            )
        )
    }

    func test_capsuleIdleEmptyBlack_idleAlwaysHides() {
        XCTAssertTrue(
            IslandCapsulePresentation.shouldHideIdleVisual(
                isCapsule: true,
                isExpanded: false,
                hasNotice: false,
                hasCompactResident: false
            )
        )
    }
}
