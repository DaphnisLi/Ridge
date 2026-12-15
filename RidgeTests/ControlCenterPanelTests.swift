import XCTest
@testable import Ridge

/// 菜单栏控制中心：磁贴契约与底栏高度（PRODUCT §6.1）。
final class ControlCenterPanelTests: XCTestCase {
    func test_controlCenter_tileIDs_coverProductShortcuts() {
        let expected: Set<String> = [
            "ocrSelect", "colorPick",
            "screenshot", "screenRecord",
            "countUp", "countdown",
            "shelf", "stocks", "volume"
        ]
        XCTAssertEqual(Set(MenuControlCenterTileID.allCases.map(\.rawValue)), expected)
        XCTAssertFalse(expected.contains("settings"), "设置走底栏文字钮/右键，不进快捷磁贴")
    }

    func test_controlCenter_bottomSheetHeight_is200() {
        XCTAssertEqual(ControlCenterChrome.bottomSheetHeight, 200, accuracy: 0.1)
    }

    func test_controlCenter_bottomSheetClearsDock() {
        let screen = CGRect(x: 0, y: 0, width: 1470, height: 956)
        let visible = CGRect(x: 0, y: 98, width: 1470, height: 825)
        let place = ControlCenterChrome.bottomSheetPlacement(
            screenFrame: screen,
            visibleFrame: visible
        )
        // 玻璃贴屏幕最底；宽=可见区 80% 居中；内容抬到坞上沿 + 空隙；滑入自屏底之下。
        XCTAssertEqual(place.travelFrame.minY, screen.minY, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.bottomSheetWidthFraction, 0.80, accuracy: 0.001)
        XCTAssertEqual(
            place.travelFrame.width,
            visible.width * ControlCenterChrome.bottomSheetWidthFraction,
            accuracy: 0.1
        )
        XCTAssertEqual(
            place.travelFrame.midX,
            visible.midX,
            accuracy: 0.1
        )
        XCTAssertEqual(
            place.contentBottomInset,
            (visible.minY - screen.minY) + ControlCenterChrome.bottomSheetDockClearance,
            accuracy: 0.1
        )
        XCTAssertEqual(place.contentHeight, 200, accuracy: 0.1)
        let contentMinY = place.travelFrame.minY + place.contentBottomInset
        XCTAssertEqual(
            contentMinY,
            visible.minY + ControlCenterChrome.bottomSheetDockClearance,
            accuracy: 0.1
        )
        XCTAssertGreaterThan(contentMinY, visible.minY)
        let start = ControlCenterChrome.bottomSheetOffscreenFrame(
            screenFrame: screen,
            travelFrame: place.travelFrame
        )
        XCTAssertEqual(start.minY, screen.minY - place.travelFrame.height, accuracy: 0.1)
        XCTAssertEqual(start.maxY, screen.minY, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.bottomSheetDockClearance, 3, accuracy: 0.1)
        // 内容区吞点击：坞带以下才点穿（PRODUCT §6.1）。
        let pass = ControlCenterBottomSheetPassthroughView(
            frame: NSRect(x: 0, y: 0, width: 800, height: 300)
        )
        pass.passthroughHeight = 100
        pass.allowsDockPassthrough = true
        XCTAssertNil(pass.hitTest(NSPoint(x: 10, y: 40)), "坞带应点穿")
        XCTAssertNotNil(pass.hitTest(NSPoint(x: 10, y: 150)), "内容区应吞点击")
        XCTAssertEqual(ControlCenterChrome.bottomSheetTopCornerRadius, 16, accuracy: 0.1)
        // 混音台左右栏 / 当前输出卡：圆角矩形玻璃（非胶囊）。
        XCTAssertEqual(ControlCenterRoundedGlassChrome.panelCornerRadius, 14, accuracy: 0.1)
        XCTAssertEqual(ControlCenterRoundedGlassChrome.cardCornerRadius, 12, accuracy: 0.1)
        XCTAssertEqual(ControlCenterRoundedGlassChrome.stockCardCornerRadius, 10, accuracy: 0.1)
        XCTAssertLessThan(
            ControlCenterRoundedGlassChrome.stockCardCornerRadius,
            ControlCenterRoundedGlassChrome.cardCornerRadius + 0.1,
            "行情卡圆角须明显小于胶囊半圆，且不大于混音台小卡"
        )
        // 点卡 → Yahoo Finance 该标的详情（PRODUCT §5.4）。
        XCTAssertEqual(
            StockDetailLink.quoteURL(symbol: "AAPL")?.absoluteString,
            "https://finance.yahoo.com/quote/AAPL"
        )
        XCTAssertEqual(
            StockDetailLink.quoteURL(symbol: " 0700.HK ")?.absoluteString,
            "https://finance.yahoo.com/quote/0700.HK"
        )
        XCTAssertNil(StockDetailLink.quoteURL(symbol: "   "))
        XCTAssertGreaterThan(ControlCenterChrome.bottomSheetSlideDuration, 0)
        // popUpMenu 高于程序坞；整窗偏白半透明（非全透明）。
        XCTAssertEqual(ControlCenterChrome.bottomSheetWindowLevel, .popUpMenu)
        XCTAssertGreaterThan(
            ControlCenterChrome.bottomSheetWindowLevel.rawValue,
            Int(CGWindowLevelForKey(.dockWindow))
        )
        // 可 key 弹层禁 transient，否则失焦被系统秒收（召唤打不开）。
        XCTAssertFalse(
            ControlCenterChrome.bottomSheetCollectionBehavior.contains(.transient),
            "bottom sheet must not use .transient"
        )
        XCTAssertTrue(
            ControlCenterChrome.bottomSheetCollectionBehavior.contains(.canJoinAllSpaces)
        )
        XCTAssertTrue(
            ControlCenterChrome.bottomSheetCollectionBehavior.contains(.fullScreenAuxiliary)
        )
        // 无边框 NSPanel 默认不能 key；屏底须用可 key 子类，否则搜索无法输入。
        let sheetPanel = ControlCenterBottomSheetPanel(
            contentRect: NSRect(x: 0, y: 0, width: 100, height: 80),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        XCTAssertTrue(sheetPanel.canBecomeKey, "bottom sheet panel must become key for search")
        XCTAssertFalse(sheetPanel.canBecomeMain)
        XCTAssertFalse(
            sheetPanel.becomesKeyOnlyIfNeeded,
            "becomesKeyOnlyIfNeeded must be false or keyboard/IME never reaches search"
        )
        XCTAssertEqual(ControlCenterChrome.bottomSheetWhiteTintAlpha, 0.3744, accuracy: 0.001)
        XCTAssertGreaterThan(ControlCenterChrome.bottomSheetWhiteTintAlpha, 0.08)
        XCTAssertLessThan(ControlCenterChrome.bottomSheetWhiteTintAlpha, 0.55)
        XCTAssertEqual(ControlCenterChrome.bottomSheetShadowOpacity, 0.234, accuracy: 0.001)
        XCTAssertEqual(ControlCenterChrome.bottomSheetShadowRadius, 37.44, accuracy: 0.01)
        XCTAssertEqual(ControlCenterChrome.bottomSheetShadowY, -9.36, accuracy: 0.01)
        // 二级面板控件 = 控制中心同款玻璃 + 近白文案（PRODUCT §6.1）。
        XCTAssertEqual(ControlCenterChrome.bottomSheetActionDiameter, 28, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.bottomSheetPanelFillOpacity, 0, accuracy: 0.001)
        XCTAssertEqual(ControlCenterChrome.bottomSheetTitleWhite, 1.0, accuracy: 0.001)
        XCTAssertEqual(ControlCenterChrome.bottomSheetActionIconWhite, 1.0, accuracy: 0.001)
        // 剪贴板 / 股票 / 音量：倒计时同款二级面板；条目单列；仅搜索。
        XCTAssertEqual(ControlCenterChrome.bottomSheetClipboardColumns, 1)
        XCTAssertEqual(ControlCenterChrome.bottomSheetClipboardGridSpacing, 6, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.bottomSheetClipboardToolbarTopPadding, 8, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.clipboardSearchRowMinHeight, 48, accuracy: 0.1)
        // 整行可点：文字内缩只让开图标/清除，热区仍铺满搜索行高。
        XCTAssertEqual(ControlCenterChrome.clipboardSearchTextLeadingInset, 34, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.clipboardSearchTextTrailingInset, 36, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.clipboardItemRowMinHeight, 31.2, accuracy: 0.1)
        XCTAssertEqual(
            ControlCenterChrome.clipboardItemRowMinHeight,
            ControlCenterChrome.clipboardSearchRowMinHeight * 0.5 * 1.3,
            accuracy: 0.1
        )
        XCTAssertEqual(ControlCenterChrome.clipboardItemRowVerticalPadding, 4, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.clipboardItemRowSpacing, 6, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.estimatedSecondaryDeckPanelHeight, 360, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.bottomSheetClipboardBounceInset, 10, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.bottomSheetClipboardPageHorizontalPadding, 10, accuracy: 0.1)
        XCTAssertEqual(ControlCenterChrome.bottomSheetClipboardTapScale, 1.02, accuracy: 0.001)
        XCTAssertEqual(ControlCenterChrome.bottomSheetClipboardTapLiftY, -1, accuracy: 0.1)
        XCTAssertTrue(ClipboardCategory.looksLikeCode("func foo() { return 1 }"))
        XCTAssertTrue(ClipboardCategory.looksLikeCode("const x = () => {\n  return 1;\n}"))
        XCTAssertFalse(ClipboardCategory.looksLikeCode("普通一句话"))
        // 中文常无 ASCII 空格：不得因「长且无空格」标成代码。
        XCTAssertFalse(
            ClipboardCategory.looksLikeCode("这是一段超过二十四字的中文普通说明文字没有空格也会很长")
        )
        XCTAssertFalse(ClipboardCategory.looksLikeCode("https://example.com/path/to/resource"))
        XCTAssertFalse(ClipboardCategory.looksLikeCode("just a longer english sentence without braces"))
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
        // SwiftUI clear 玻璃路径须跟此旗走 interactive(false)，禁指针移出跳色。
        XCTAssertFalse(ControlCenterChrome.tileGlassEffectInteractive)
        XCTAssertFalse(ControlCenterChrome.tileUsesLiveLiquidGlass)
        XCTAssertTrue(ControlCenterChrome.tileAppearanceIgnoresHover)
    }

    @MainActor
    func test_controlCenter_panelWash_andTileSmoke_andHairlines() {
        // 无整板雾底；缝隙吞点击；磁贴=clear 玻璃+淡黑罩；缘线保留。
        XCTAssertFalse(ControlCenterChrome.panelFogDrawsWash)
        XCTAssertFalse(ControlCenterChrome.panelFogUsesHardShape)
        XCTAssertTrue(ControlCenterChrome.panelAbsorbsClicksInBounds)
        XCTAssertEqual(
            ControlCenterChrome.panelHitContentInset,
            ControlCenterChrome.panelFogBleed,
            accuracy: 0.01
        )
        let windowBounds = NSRect(x: 0, y: 0, width: 400, height: 500)
        let hit = ControlCenterChrome.contentHitRect(inWindowBounds: windowBounds)
        XCTAssertEqual(hit.minX, ControlCenterChrome.panelFogBleed, accuracy: 0.01)
        XCTAssertEqual(hit.maxX, windowBounds.width - ControlCenterChrome.panelFogBleed, accuracy: 0.01)
        XCTAssertEqual(hit.minY, ControlCenterChrome.panelFogBleed, accuracy: 0.01)
        XCTAssertEqual(hit.maxY, windowBounds.height - ControlCenterChrome.panelFogBleed, accuracy: 0.01)
        // wash 关闭：bleed=0、无着色；即便重开也禁 popover/aqua/椭圆。
        XCTAssertEqual(ControlCenterChrome.panelFogBleed, 0, accuracy: 0.01)
        XCTAssertEqual(ControlCenterChrome.panelFogOpacity, 0, accuracy: 0.001)
        XCTAssertEqual(ControlCenterChrome.contentInset, 0, accuracy: 0.01)
        XCTAssertFalse(ControlCenterChrome.panelFogUsesPopoverMaterial)
        XCTAssertFalse(ControlCenterChrome.panelFogForcesAquaAppearance)
        XCTAssertFalse(ControlCenterChrome.panelFogUsesEllipse)
        XCTAssertEqual(ControlCenterChrome.panelGlassTintAlpha, 0, accuracy: 0.001)
        // 磁贴↔外设间距；世界时钟摘要最多 4 城均分。
        XCTAssertEqual(ControlCenterChrome.tileToResidentSpacing, 20, accuracy: 0.01)
        XCTAssertGreaterThan(
            ControlCenterChrome.tileToResidentSpacing,
            ControlCenterChrome.sectionSpacing
        )
        XCTAssertEqual(ControlCenterChrome.worldClockSummaryMaxCities, 4)
        XCTAssertEqual(
            WorldClockSettings.maxCities,
            ControlCenterChrome.worldClockSummaryMaxCities
        )
        XCTAssertEqual(
            WorldClockSettings.defaultCityNames,
            ["London", "San Francisco", "Tokyo", "Paris"]
        )
        XCTAssertEqual(WorldClockSettings.defaultCities().count, 4)
        XCTAssertEqual(
            WorldClockSettings.defaultCities().map(\.cityName),
            WorldClockSettings.defaultCityNames
        )
        XCTAssertEqual(BatteryDeviceKind.phone.systemSymbol, "iphone")
        XCTAssertEqual(BatteryDeviceKind.tablet.systemSymbol, "ipad")
        XCTAssertEqual(BatteryDeviceKind.headphones.systemSymbol, "headphones")
        // 底栏弹层等分：3 城均分整行；5 城按 4 格宽（同宽横滑）。
        let sheetW: CGFloat = 400
        let three = WorldClockIslandView.equalCardWidth(count: 3, containerWidth: sheetW)
        XCTAssertEqual(three * 3 + 8 * 2, sheetW, accuracy: 0.5)
        let five = WorldClockIslandView.equalCardWidth(count: 5, containerWidth: sheetW)
        let fourSlot = WorldClockIslandView.equalCardWidth(count: 4, containerWidth: sheetW)
        XCTAssertEqual(five, fourSlot, accuracy: 0.01)
        XCTAssertGreaterThan(five * 5 + 8 * 4, sheetW)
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
        XCTAssertEqual(ControlCenterChrome.editBadgeEdgeInset, 3, accuracy: 0.1)
        XCTAssertGreaterThan(ControlCenterChrome.editBadgeEdgeInset, 0)
        XCTAssertEqual(ControlCenterChrome.onTileSecondaryOpacity, 0.92, accuracy: 0.01)
        // 磁贴淡黑罩：淡淡黑玻璃（上略深下略淡，禁发白 / 禁过黑）。
        XCTAssertGreaterThan(ControlCenterChrome.tileGlassTintTopOpacity, 0.2)
        XCTAssertLessThan(ControlCenterChrome.tileGlassTintTopOpacity, 0.55)
        XCTAssertGreaterThan(ControlCenterChrome.tileGlassTintBottomOpacity, 0.15)
        XCTAssertLessThan(
            ControlCenterChrome.tileGlassTintBottomOpacity,
            ControlCenterChrome.tileGlassTintTopOpacity
        )
        // 玻璃反射：顶部亮带必须强于中段，底部内阴影轻微（禁死黑）。
        XCTAssertGreaterThan(ControlCenterChrome.tileSheenTopOpacity, 0.15)
        XCTAssertLessThan(ControlCenterChrome.tileSheenTopOpacity, 0.45)
        XCTAssertGreaterThan(ControlCenterChrome.tileSheenTopOpacity, ControlCenterChrome.tileSheenMidOpacity)
        XCTAssertGreaterThan(ControlCenterChrome.tileInnerBottomShade, 0.02)
        XCTAssertLessThan(ControlCenterChrome.tileInnerBottomShade, 0.15)
        // 内缘柔光反射：明显可见的白晕（苹果控制中心同款强反光）。
        XCTAssertGreaterThan(ControlCenterChrome.tileReflectionGlowOpacity, 0.2)
        XCTAssertLessThan(ControlCenterChrome.tileReflectionGlowOpacity, 0.8)
        XCTAssertGreaterThan(ControlCenterChrome.tileReflectionGlowWidth, 2)
        XCTAssertGreaterThan(ControlCenterChrome.tileReflectionGlowBlur, 2)
        // 面板：若隐若现的雾（无底罩、无形状、无玻璃感）；磁贴：音乐展开同款玻璃 + 淡淡黑。
        XCTAssertGreaterThan(ControlCenterChrome.panelCorner, 20)
        // 上下透明高光缘线：弧段渐隐到半圆中线；左右不加线。
        XCTAssertFalse(ControlCenterChrome.tileEdgeHairlineColorless)
        XCTAssertGreaterThan(ControlCenterChrome.tileEdgeHairlineOpacityVertical, 0.6)
        XCTAssertLessThan(ControlCenterChrome.tileEdgeHairlineOpacityVertical, 0.98)
        XCTAssertEqual(ControlCenterChrome.tileEdgeHairlineCornerCoverage, 1, accuracy: 0.001)
        XCTAssertEqual(ControlCenterChrome.tileEdgeHairlineWidth, 0.9, accuracy: 0.01)
        XCTAssertTrue(ControlCenterChrome.tileEdgeHairlineTapersOnlyOnArc)
        XCTAssertTrue(ControlCenterChrome.tileEdgeHairlineGlassLike)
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
        // 二级弹窗：无「选择时长」标题文案；自定义单位为「分钟」；不预填默认分钟。
        XCTAssertNotEqual(L10n.ControlCenter.countdownPick, "选择时长")
        XCTAssertEqual(L10n.ControlCenter.minutesUnit, "分钟")
        XCTAssertFalse(L10n.ControlCenter.customCountdownStart.isEmpty)
        XCTAssertEqual(L10n.ControlCenter.customMinutesPlaceholder, "自定义")
    }

    func test_focusTimer_defaultPresets_includeNinetyMinutes() {
        let defaults = FocusTimerPreset.defaults
        XCTAssertEqual(defaults.count, FocusTimerSettings.maxPresets)
        XCTAssertEqual(defaults.map(\.minutes), [15, 30, 60, 90])
        XCTAssertEqual(defaults.map(\.id), ["sprint", "tomato", "deep", "long"])
        XCTAssertEqual(defaults.first(where: { $0.id == "long" })?.adjustStepMinutes, 10)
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

    func test_controlCenter_deckTiles_openSecondaryPanelNotBottomSheet() {
        let deckTiles: [MenuControlCenterTileID] = [.shelf, .stocks, .volume]
        for id in deckTiles {
            XCTAssertFalse(id.opensBottomSheet, id.rawValue)
            XCTAssertTrue(id.showsNavigateChevronOnHover, id.rawValue)
            XCTAssertNotNil(MenuControlCenterSheetKind(tile: id), id.rawValue)
        }
        XCTAssertFalse(MenuControlCenterTileID.countdown.opensBottomSheet)
        XCTAssertFalse(MenuControlCenterTileID.ocrSelect.opensBottomSheet)
        XCTAssertEqual(
            Set(ControlCenterActions.BottomSheet.allCases.map(\.rawValue)),
            Set(["shelf", "stocks", "volume"])
        )
        XCTAssertGreaterThan(ControlCenterChrome.estimatedSecondaryDeckPanelHeight, 100)
    }

    @MainActor
    func test_controlCenter_bottomOnlyModules_hiddenFromLibraryAndIsland() {
        for id in WidgetLibraryLayout.bottomPresentationOnlyIDs {
            XCTAssertFalse(WidgetLibraryLayout.showsInWidgetLibrary(id), id)
            if id == ControlDeckSettings.Pane.shelf.pageID {
                ControlDeckSettings.shared.clearShelfForcedForIslandDrop(reason: "test")
            }
            XCTAssertFalse(WidgetLibraryFamily.allowsIslandContentPage(id), id)
        }
    }

    @MainActor
    func test_controlCenter_layoutStore_hideShowAndReorder() {
        let store = ControlCenterLayoutStore.shared
        store.restoreDefaults()
        XCTAssertEqual(store.visibleOrder, ControlCenterLayoutStore.defaultVisibleOrder)
        XCTAssertTrue(store.hiddenOrder.isEmpty)
        XCTAssertEqual(store.visibleRows.count, 5)
        XCTAssertTrue(store.showsPeripherals)
        XCTAssertTrue(store.showsWorldClock)
        XCTAssertFalse(store.hasHiddenItems)

        store.hide(.volume)
        XCTAssertFalse(store.visibleOrder.contains(.volume))
        XCTAssertEqual(store.hiddenOrder, [.volume])
        XCTAssertTrue(store.hasHiddenItems)

        store.show(.volume)
        XCTAssertEqual(store.visibleOrder.last, .volume)
        XCTAssertTrue(store.hiddenOrder.isEmpty)

        store.hide(.stocks)
        store.hide(.volume)
        XCTAssertTrue(store.move(dragged: .volume, onto: .stocks))
        XCTAssertEqual(store.hiddenOrder, [.volume, .stocks])

        // 拖动过程即时让位：第 5 位拖到第 3 位，中间项后移。
        store.restoreDefaults()
        let before = store.visibleOrder
        XCTAssertEqual(before.count, 9)
        let from = before[4]
        let onto = before[2]
        XCTAssertTrue(store.move(dragged: from, onto: onto, persistNow: false))
        var expected = before
        expected.remove(at: 4)
        expected.insert(from, at: 2)
        XCTAssertEqual(store.visibleOrder, expected)
        store.persistPendingLayout(reason: "testLiveReorder")

        XCTAssertEqual(store.residentOrder, ControlCenterLayoutStore.defaultResidentOrder)
        XCTAssertEqual(store.visibleResidents, [.worldClock, .peripherals])
        XCTAssertTrue(store.moveResident(dragged: .peripherals, onto: .worldClock))
        XCTAssertEqual(store.residentOrder, [.peripherals, .worldClock])
        XCTAssertEqual(store.visibleResidents, [.peripherals, .worldClock])

        store.hideResident(.peripherals)
        store.hideResident(.worldClock)
        XCTAssertFalse(store.showsPeripherals)
        XCTAssertFalse(store.showsWorldClock)
        XCTAssertTrue(store.hasHiddenItems)
        XCTAssertEqual(store.hiddenResidents, [.peripherals, .worldClock])
        XCTAssertTrue(store.moveResident(dragged: .worldClock, onto: .peripherals))
        XCTAssertEqual(store.hiddenResidents, [.worldClock, .peripherals])
        store.showResident(.worldClock)
        XCTAssertTrue(store.showsWorldClock)
        // 跨区（显示↔隐藏）须拒绝。
        XCTAssertFalse(store.moveResident(dragged: .worldClock, onto: .peripherals))

        store.restoreDefaults()
        XCTAssertTrue(store.showsPeripherals)
        XCTAssertTrue(store.showsWorldClock)
        XCTAssertEqual(store.residentOrder, ControlCenterLayoutStore.defaultResidentOrder)
        XCTAssertEqual(
            ControlCenterLayoutStore.sanitizeResidentOrder(["peripherals", "bogus", "worldClock"]),
            [.peripherals, .worldClock]
        )
        XCTAssertEqual(
            ControlCenterLayoutStore.sanitizeResidentOrder([]),
            ControlCenterLayoutStore.defaultResidentOrder
        )
        XCTAssertTrue(ControlCenterLayoutStore.chunk([], size: 2).isEmpty)
        XCTAssertEqual(
            ControlCenterLayoutStore.chunk([.ocrSelect, .colorPick, .shelf], size: 2),
            [[.ocrSelect, .colorPick], [.shelf]]
        )
    }

    func test_controlCenter_batteryRow_excludesMacBatteryCopy() {
        // 控制中心只列外设；本机电量文案不得再当底部常驻入口。
        XCTAssertFalse(L10n.ControlCenter.noPeripherals.isEmpty)
        XCTAssertEqual(
            L10n.Battery.clickActionSubtitle.contains("本机钮"),
            false,
            "设置说明勿再写控制中心本机钮"
        )
    }

    @MainActor
    func test_controlCenter_retainVisibleForCapture_apiExists() {
        // 截屏选区抢 key 时须能保留已开面板；接口可重复调用。
        ControlCenterPanelController.shared.endRetainVisibleForCapture(reason: "testCleanup")
        ControlCenterPanelController.shared.beginRetainVisibleForCapture(reason: "test")
        ControlCenterPanelController.shared.endRetainVisibleForCapture(reason: "test")
        XCTAssertFalse(ControlCenterPanelController.shared.isPresented)
    }

    /// catalog `capture-closes-popups`：四类采集（取色 / 框选 / 截屏 / 录屏）不得关弹窗。
    /// 根因：① 控制中心采集动作显式 `dismiss` 面板；② OCR 选区层用普通 panel + `NSApp.activate`，
    /// 宿主 App 失活 → 其它 App 的弹窗 / 下拉菜单随之关闭。
    func test_captureClosesPopups_captureNeverDismissesOrActivates() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        func code(_ relativePath: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(relativePath), encoding: .utf8)
                .split(separator: "\n", omittingEmptySubsequences: false)
                .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
                .joined(separator: "\n")
        }

        let actions = try code("Ridge/MenuBar/ControlCenterActions.swift")
        for name in ["beginColorPick", "beginOCR", "beginScreenshot", "beginScreenRecord"] {
            let body = Self.functionBody(named: name, in: actions)
            XCTAssertFalse(body.isEmpty, "找不到 \(name)")
            XCTAssertFalse(body.contains("dismiss"), "\(name) 不得关控制中心面板")
        }

        let ocr = try code("Ridge/Shelf/ScreenRegionOCRController.swift")
        XCTAssertFalse(
            ocr.contains("NSApp.activate"),
            "OCR 选区层禁止 NSApp.activate：会让其它 App 的弹窗随失活关闭"
        )
        XCTAssertTrue(ocr.contains(".nonactivatingPanel"), "OCR 选区层须 nonactivatingPanel")
        XCTAssertTrue(ocr.contains("acceptsFirstMouse"), "OCR 选区层须首击直达")
        XCTAssertTrue(ocr.contains("beginRetainVisibleForCapture"), "框选期间须钉住控制中心面板")

        let tools = try code("Ridge/Shelf/ShelfCaptureTools.swift")
        XCTAssertFalse(tools.contains("NSApp.activate"), "取色路径禁止 NSApp.activate")
        XCTAssertTrue(tools.contains("beginRetainVisibleForCapture"), "取色期间须钉住控制中心面板")
    }

    private static func functionBody(named name: String, in source: String) -> String {
        guard let start = source.range(of: "func \(name)(") else { return "" }
        let rest = source[start.upperBound...]
        if let end = rest.range(of: "\n    static func ") {
            return String(rest[..<end.lowerBound])
        }
        if let end = rest.range(of: "\n    }") {
            return String(rest[..<end.lowerBound])
        }
        return String(rest)
    }

    func test_controlCenter_navigateTiles_showHoverChevron() {
        let navigate: [MenuControlCenterTileID] = [
            .countdown, .shelf, .stocks, .volume
        ]
        for id in navigate {
            XCTAssertTrue(id.showsNavigateChevronOnHover, id.rawValue)
        }
        let instant: [MenuControlCenterTileID] = [
            .ocrSelect, .colorPick, .screenshot, .screenRecord, .countUp
        ]
        for id in instant {
            XCTAssertFalse(id.showsNavigateChevronOnHover, id.rawValue)
        }
        XCTAssertEqual(L10n.Battery.clickActionTitle, "点击设备按钮操作")
        XCTAssertTrue(L10n.Battery.clickActionSubtitle.contains("控制中心"))
    }
}
