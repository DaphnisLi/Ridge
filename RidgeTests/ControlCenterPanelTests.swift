import XCTest
@testable import Ridge

/// 菜单栏控制中心：磁贴契约与底栏高度（PRODUCT §6.1）。
final class ControlCenterPanelTests: XCTestCase {
    func test_controlCenter_tileIDs_coverProductShortcuts() {
        let expected: Set<String> = [
            "ocrSelect", "colorPick",
            "screenshot", "screenRecord",
            "countUp", "countdown",
            "shelf", "stocks", "volume", "projects"
        ]
        XCTAssertEqual(Set(MenuControlCenterTileID.allCases.map(\.rawValue)), expected)
        XCTAssertFalse(expected.contains("settings"), "设置只走右键菜单，不进控制中心磁贴")
    }

    func test_controlCenter_bottomSheetHeight_is200() {
        XCTAssertEqual(ControlCenterChrome.bottomSheetHeight, 200, accuracy: 0.1)
    }

    func test_controlCenter_panelLayout_keepsTopAnchoredWhenTall() {
        // 内容过高时限高，顶边不变，禁止整板上推导致上半被盖。
        let visible = CGRect(x: 0, y: 0, width: 1400, height: 900)
        let anchorTopY: CGFloat = 860
        let place = ControlCenterPanelLayout.placement(
            preferredHeight: 900,
            width: ControlCenterChrome.panelWidth,
            anchorTopY: anchorTopY,
            visibleFrame: visible,
            preferredMidX: 700
        )
        XCTAssertTrue(place.needsScroll)
        XCTAssertEqual(place.origin.y + place.size.height, anchorTopY, accuracy: 0.5)
        XCTAssertLessThan(place.size.height, 900)
        XCTAssertGreaterThanOrEqual(place.origin.y, visible.minY + ControlCenterChrome.panelScreenEdgeGap - 0.5)
    }

    func test_controlCenter_tiles_areCapsuleEllipse() {
        // 左右两端半圆（半径 = 短边一半）。
        XCTAssertTrue(ControlCenterChrome.tileUsesCapsuleEnds)
        XCTAssertGreaterThan(ControlCenterChrome.panelCorner, 20)
        XCTAssertTrue(ControlCenterChrome.tileAppearanceIgnoresHover)
        XCTAssertFalse(ControlCenterChrome.tileUsesLiveLiquidGlass)
        XCTAssertFalse(ControlCenterChrome.tileGlassEffectInteractive)
    }

    func test_controlCenter_panelWash_andTileSmoke_andHairlines() {
        // 面板底：极淡朦胧黑；缝隙吞点击；磁贴熏黑×0.22；缘线透明无色。
        XCTAssertFalse(ControlCenterChrome.panelFogUsesHardShape)
        XCTAssertTrue(ControlCenterChrome.panelAbsorbsClicksInBounds)
        XCTAssertGreaterThan(ControlCenterChrome.panelFogBleed, 20)
        XCTAssertEqual(ControlCenterChrome.panelFogBaseOpacity, 0.04, accuracy: 0.005)
        XCTAssertLessThan(ControlCenterChrome.panelFogBaseOpacity, 0.1)
        XCTAssertGreaterThan(ControlCenterChrome.panelFogBlur, 20)
        XCTAssertEqual(ControlCenterChrome.panelFogCenterOpacity, 0.06, accuracy: 0.01)
        XCTAssertLessThan(ControlCenterChrome.panelFogCenterOpacity, 0.12)
        XCTAssertEqual(ControlCenterChrome.panelFogOuterOpacity, 0, accuracy: 0.01)
        XCTAssertEqual(ControlCenterChrome.panelGlassTintAlpha, 0, accuracy: 0.001)
        XCTAssertLessThan(
            ControlCenterChrome.estimatedPanelHeight,
            ControlCenterChrome.panelMeasureInflateThreshold
        )
        XCTAssertEqual(
            ControlCenterChrome.tileRowMinHeight,
            56,
            accuracy: 0.1,
            "快捷行定高，面板随行数收束"
        )
        XCTAssertEqual(ControlCenterChrome.onTileSecondaryOpacity, 0.92, accuracy: 0.01)
        XCTAssertEqual(ControlCenterChrome.tileSmokeOpacityScale, 0.22, accuracy: 0.001)
        XCTAssertEqual(
            ControlCenterChrome.tileSmokeOpacity,
            MediaExpandedMetrics.smokedGlassVeilOpacity(
                from: MediaExpandedMetrics.smokedGlassBottomAmount
            ) * 0.22,
            accuracy: 0.0001
        )
        XCTAssertTrue(ControlCenterChrome.tileEdgeHairlineColorless)
        XCTAssertEqual(ControlCenterChrome.tileEdgeHairlineOpacityVertical, 0, accuracy: 0.001)
        XCTAssertEqual(ControlCenterChrome.tileEdgeHairlineOpacityHorizontal, 0, accuracy: 0.001)
        XCTAssertEqual(ControlCenterChrome.tileEdgeHairlineWidth, 0.7, accuracy: 0.01)
        XCTAssertEqual(ControlCenterChrome.tileEdgeHairlineCornerCoverage, 1.0, accuracy: 0.01)
        XCTAssertTrue(ControlCenterChrome.tileEdgeHairlineTapersOnlyOnArc)
        XCTAssertFalse(ControlCenterChrome.tileEdgeHairlineGlassLike)
        let bottom = RoundedRectArcHairline.samples(
            edge: .bottom,
            in: CGRect(x: 0, y: 0, width: 200, height: 80),
            cornerRadius: 40,
            coverage: 1.0
        )
        XCTAssertTrue(
            RoundedRectArcHairline.midStraightIsFullWidth(bottom),
            "直线段必须等宽满宽"
        )
        XCTAssertEqual(bottom.first?.taper ?? 1, 0, accuracy: 0.05)
        XCTAssertEqual(bottom.last?.taper ?? 1, 0, accuracy: 0.05)
        // 弧中点约半宽：整段弧匀速渐细。
        if let midArc = bottom.dropFirst().prefix(8).last {
            XCTAssertEqual(midArc.taper, 0.5, accuracy: 0.2)
        }
        if #available(macOS 26.0, *) {
            XCTAssertTrue(ControlCenterChrome.usesDesktopSamplingGlass)
        }
    }

    func test_controlCenter_countdown_opensDetailPanelNotMenu() {
        XCTAssertFalse(MenuControlCenterTileID.countdown.opensBottomSheet)
        XCTAssertGreaterThan(ControlCenterChrome.estimatedCountdownPanelHeight, 100)
        XCTAssertLessThan(
            ControlCenterChrome.estimatedCountdownPanelHeight,
            ControlCenterChrome.estimatedPanelHeight
        )
    }

    func test_controlCenter_countUpCountdown_sameSpec() {
        XCTAssertEqual(MenuControlCenterTileID.countUp.symbolName.isEmpty, false)
        XCTAssertEqual(MenuControlCenterTileID.countdown.symbolName.isEmpty, false)
        XCTAssertEqual(ControlCenterChrome.tileMinHeight, 48, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.tileRowMinHeight, 56, accuracy: 0.1)
        XCTAssertLessThan(ControlCenterChrome.tileRowMinHeight, 70)
    }

    func test_mediaExpanded_bottomHairline_isColorlessTransparent() {
        XCTAssertTrue(
            MediaExpandedMetrics.expandedBottomHairlineColorless,
            "底缘透明无色，禁白描边"
        )
        XCTAssertEqual(
            MediaExpandedMetrics.expandedBottomHairlineOpacity,
            0,
            accuracy: 0.001
        )
    }

    func test_controlCenter_sheetTiles_openBottomSheet() {
        let sheetTiles: [MenuControlCenterTileID] = [.shelf, .stocks, .volume, .projects]
        for id in sheetTiles {
            XCTAssertTrue(id.opensBottomSheet, id.rawValue)
            XCTAssertNotNil(MenuControlCenterSheetKind(tile: id), id.rawValue)
        }
        XCTAssertFalse(MenuControlCenterTileID.countdown.opensBottomSheet)
        XCTAssertFalse(MenuControlCenterTileID.ocrSelect.opensBottomSheet)
    }
}
