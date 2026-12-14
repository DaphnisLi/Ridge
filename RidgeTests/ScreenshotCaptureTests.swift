import Carbon.HIToolbox
import CoreGraphics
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
        // 双 pill + Tab 键帽令牌（PRODUCT §5.5.1）。
        XCTAssertEqual(ScreenCaptureTipMetrics.pillActiveFill, 0.18, accuracy: 0.001)
        XCTAssertEqual(ScreenCaptureTipMetrics.tabKeycapForeground, 0.45, accuracy: 0.001)
        XCTAssertEqual(ScreenCaptureTipMetrics.tabKeycapFill, 0.06, accuracy: 0.001)
        XCTAssertEqual(ScreenCaptureTipMetrics.tabKeycapStroke, 0.12, accuracy: 0.001)
        XCTAssertEqual(ScreenCaptureTipMetrics.tabKeycapRadius, 4, accuracy: 0.001)
        // 录屏 tip 翼宽按内容收窄（只有红点+时长 | 结束），禁照搬截屏双 pill 宽。
        XCTAssertEqual(ScreenCaptureTipMetrics.screenRecordWingWidth, 78, accuracy: 0.1)
    }

    @MainActor
    func test_screenRecord_selectionOptionsDisableTab() {
        XCTAssertTrue(ScreenshotSelectionController.Options.screenshot.handlesModeToggle)
        XCTAssertFalse(ScreenshotSelectionController.Options.screenRecord.handlesModeToggle)
        XCTAssertEqual(IslandNoticePayload.screenRecordTipID, "capture.screenRecordTip")
        XCTAssertEqual(L10n.ControlCenter.screenRecordSaved, "录屏已保存到下载")
        XCTAssertEqual(ScreenCaptureSession.formatRecordingElapsed(0), "0:00")
        XCTAssertEqual(ScreenCaptureSession.formatRecordingElapsed(65), "1:05")
        XCTAssertEqual(ScreenCaptureSession.formatRecordingElapsed(3723), "1:02:03")
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        if let downloads {
            XCTAssertEqual(
                ScreenRegionRecorder.recordingsDirectory.path,
                downloads.path,
                "成片须直接进下载根目录，禁止再套 Ridge 子文件夹"
            )
        }
        XCTAssertNotEqual(
            ScreenRegionRecorder.recordingsDirectory.lastPathComponent,
            "Ridge"
        )
    }

    @MainActor
    func test_captureHotKeys_defaultsAndOwnersDistinct() {
        XCTAssertEqual(HotKeyChord.screenshotShortDefault.displayString, "⌥⌘S")
        XCTAssertEqual(HotKeyChord.screenshotLongDefault.displayString, "⌥⌘L")
        XCTAssertEqual(HotKeyChord.screenRecordDefault.displayString, "⌥⌘R")
        // ⌃⌘D 系统查词保留；⌃⌘S 可录（与用户反馈一致）。
        let controlCommandD = HotKeyChord(
            keyCode: UInt32(kVK_ANSI_D),
            carbonModifiers: UInt32(controlKey | cmdKey)
        )
        let controlCommandS = HotKeyChord(
            keyCode: UInt32(kVK_ANSI_S),
            carbonModifiers: UInt32(controlKey | cmdKey)
        )
        XCTAssertEqual(controlCommandD.displayString, "⌃⌘D")
        XCTAssertEqual(controlCommandS.displayString, "⌃⌘S")
        XCTAssertTrue(HotKeySystemReserved.isReserved(controlCommandD))
        XCTAssertFalse(HotKeySystemReserved.isReserved(controlCommandS))
        XCTAssertEqual(HotKeyOwnerID.screenshot.rawValue, CaptureHotKeyCoordinator.screenshotHotKeyID)
        XCTAssertEqual(HotKeyOwnerID.screenshotLong.rawValue, CaptureHotKeyCoordinator.screenshotLongHotKeyID)
        XCTAssertEqual(HotKeyOwnerID.screenRecord.rawValue, CaptureHotKeyCoordinator.screenRecordHotKeyID)
        XCTAssertEqual(CaptureHotKeyCoordinator.screenshotWidgetID, "builtin.screenshot")
        XCTAssertEqual(CaptureHotKeyCoordinator.screenRecordWidgetID, "builtin.screenRecord")
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.screenshot"), .tip)
        XCTAssertEqual(WidgetLibraryFamily.family(for: "builtin.screenRecord"), .tip)
        XCTAssertEqual(L10n.Screenshot.widgetName, "截屏")
        XCTAssertEqual(L10n.ScreenRecord.widgetName, "录屏")

        let factoryDefaults: [HotKeyChord] = [
            .colorPickDefault,
            .ocrSelectDefault,
            .downloadCompleteDefault,
            .screenshotShortDefault,
            .screenshotLongDefault,
            .screenRecordDefault
        ]
        XCTAssertEqual(
            Set(factoryDefaults).count,
            factoryDefaults.count,
            "出厂默认快捷键须两两不同"
        )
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

    /// 长截屏须滚到选区内容不再变化为止（2026-12-12 修「只滚一小段就停」）。
    func test_longCapture_scrollToBottomPolicy() {
        XCTAssertGreaterThanOrEqual(ScreenshotScrollStitcher.maxFrames, 48, "帧数上限须够长页滚到底")
        XCTAssertGreaterThanOrEqual(ScreenshotScrollStitcher.scrollStepRatio, 0.4, "步长过小永远滚不到底")
        XCTAssertLessThanOrEqual(ScreenshotScrollStitcher.scrollStepRatio, 0.75, "步长过大可缝合重合不足")
        XCTAssertEqual(ScreenshotScrollStitcher.noProgressLimit, 2, "连续两次没动才停，防惯性/丢事件误停")
        XCTAssertGreaterThanOrEqual(ScreenshotScrollStitcher.settleMs, 180, "单步落定过短会拼进滚动动画中间帧")
        XCTAssertEqual(ScreenshotScrollStitcher.minNewContentPx, 6)
        XCTAssertEqual(ScreenshotScrollStitcher.maxHeightPx, 16_000)
    }

    /// 大步长滚动的两帧重合远超旧 180px 搜索窗，仍须准确还原；同帧须判成满重合。
    func test_longCapture_overlapFindsLargeOverlap() throws {
        let page = try XCTUnwrap(makeRowCodedImage(height: 1200, width: 40))
        let previous = try XCTUnwrap(page.cropping(to: CGRect(x: 0, y: 0, width: 40, height: 900)))
        let current = try XCTUnwrap(page.cropping(to: CGRect(x: 0, y: 260, width: 40, height: 900)))

        let analysis = ScreenshotScrollStitcher.analyzeOverlap(previous: previous, current: current)
        XCTAssertEqual(analysis.overlap, 640, accuracy: 1, "向下滚 260 行后重合应为 640 行")
        XCTAssertGreaterThan(analysis.frameDiff, ScreenshotScrollStitcher.stationaryFrameDiff)

        let still = ScreenshotScrollStitcher.analyzeOverlap(previous: previous, current: previous)
        XCTAssertGreaterThanOrEqual(still.overlap, 899, "同帧须判成满重合（到底）")
        XCTAssertLessThan(still.frameDiff, ScreenshotScrollStitcher.stationaryFrameDiff)
    }

    /// 选区确认后（长截屏滚动拼接中）禁止再切短/长模式。
    func test_screenshotModeLockedAfterCaptureStarts() {
        XCTAssertTrue(
            ScreenCaptureSession.canSwitchMode(isBusy: true, isCapturing: true, isCommitted: false),
            "选区未确认前仍可切模式"
        )
        XCTAssertFalse(
            ScreenCaptureSession.canSwitchMode(isBusy: true, isCapturing: true, isCommitted: true),
            "已开始出图后必须锁模式"
        )
        XCTAssertFalse(
            ScreenCaptureSession.canSwitchMode(isBusy: false, isCapturing: true, isCommitted: false),
            "会话结束时不得再切"
        )
    }

    /// 选区层「不抢前台」契约（catalog `screenshot-settings-window-steals-front`，occurrences=3）。
    /// 根因：普通 NSPanel 必须 `NSApp.activate` 才能收事件 → Ridge 变 frontmost →
    /// regular 级设置窗被系统顶到用户正在用的 App 之上；且 `makeKey` 早于 `activate`
    /// 时选区层拿不到 key，点击无响应。必须用 `nonactivatingPanel` + 首击直达。
    @MainActor
    func test_screenshotSettingsWindowStealsFront_selectionNeverActivatesApp() {
        let policy = ScreenshotSelectionController.FrontPolicy.self
        XCTAssertTrue(
            policy.requiresNonactivatingPanel,
            "选区层必须 nonactivatingPanel：普通 panel 需 NSApp.activate 才能收事件，会让设置窗抢前台"
        )
        XCTAssertTrue(policy.mustNotActivateApp, "采集全程禁止 NSApp.activate")
        XCTAssertTrue(
            policy.acceptsFirstMouse,
            "App 非 active 时首击必须直达，否则表现为「点了不截屏」"
        )
        XCTAssertTrue(
            policy.settingsWindowStaysVisible,
            "设置窗采集全程保持可见：禁止 orderOut（= 设置页自己关掉）与 orderBack"
        )
    }

    /// 源码钉死：`begin` / `teardownUI` 路径不得再出现 `NSApp.activate`，
    /// 也不得再出现隐藏设置窗的 `orderOut`（曾导致「设置页自己关掉」）。
    func test_screenshotSettingsWindowStealsFront_sourceHasNoActivateOrSettingsOrderOut() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let controller = try String(
            contentsOf: root.appendingPathComponent("Ridge/Capture/ScreenshotSelectionController.swift"),
            encoding: .utf8
        )
        let codeOnly = controller
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
        XCTAssertFalse(
            codeOnly.contains("NSApp.activate"),
            "选区层禁止 NSApp.activate：activate 会让 regular 级设置窗抢前台"
        )
        XCTAssertTrue(
            codeOnly.contains(".nonactivatingPanel"),
            "选区层 styleMask 必须含 .nonactivatingPanel"
        )
        XCTAssertTrue(
            codeOnly.contains("acceptsFirstMouse"),
            "选区层必须覆写 acceptsFirstMouse：非 active 时首击直达"
        )

        let menuBar = try String(
            contentsOf: root.appendingPathComponent("Ridge/MenuBar/MenuBarController.swift"),
            encoding: .utf8
        )
        XCTAssertFalse(
            menuBar.contains("hideSettingsBeforeTeardown"),
            "撤层前 orderOut 设置窗的钩子必须删除：那会让设置页自己关掉"
        )
    }

    /// 顶部固定带（工具栏/粘性头及其投影）不算滚动内容：须量出来并在拼接时裁掉。
    func test_longCapture_fixedTopBandIgnoredAsContent() throws {
        let header = 120
        let previous = try XCTUnwrap(makeFrame(originY: 0, height: 800, width: 40, header: header))
        let current = try XCTUnwrap(makeFrame(originY: 200, height: 800, width: 40, header: header))

        let analysis = ScreenshotScrollStitcher.analyzeOverlap(previous: previous, current: current)
        XCTAssertEqual(analysis.fixedTopBand, header, "两帧同屏位一致的顶栏须整段识别")
        XCTAssertEqual(analysis.overlap, 600, "顶栏下方内容仍须按真实重合 600 行还原")

        // 重合搜到固定 UI 时（464 < 564）：裁切须推进到固定带末尾+2，接缝才不留横线。
        XCTAssertEqual(
            ScreenshotScrollStitcher.trimRows(overlap: 464, fixedTopBand: 564, frameHeight: 1030),
            566
        )
        // 正常情形裁切量不变，且始终给内容留出最小新内容。
        XCTAssertEqual(
            ScreenshotScrollStitcher.trimRows(overlap: 600, fixedTopBand: 120, frameHeight: 900),
            600
        )
        XCTAssertEqual(
            ScreenshotScrollStitcher.trimRows(overlap: 985, fixedTopBand: 0, frameHeight: 990),
            984
        )
    }

    /// 帧内容 = 行编码页面从 `originY` 起；顶部 `header` 行覆盖成两帧一致的渐变顶栏。
    private func makeFrame(originY: Int, height: Int, width: Int, header: Int) -> CGImage? {
        let bytesPerRow = width * 4
        var buffer = [UInt8](repeating: 0, count: bytesPerRow * height)
        for y in 0..<height {
            let r: UInt8
            let g: UInt8
            let b: UInt8
            if y < header {
                let v = UInt8(250 - (y % 5))
                r = v; g = v; b = v
            } else {
                let hash = UInt32(truncatingIfNeeded: originY + y) &* 2_654_435_761
                r = UInt8(truncatingIfNeeded: hash & 0xFF)
                g = UInt8(truncatingIfNeeded: (hash >> 8) & 0xFF)
                b = UInt8(truncatingIfNeeded: (hash >> 16) & 0xFF)
            }
            for x in 0..<width {
                let i = y * bytesPerRow + x * 4
                buffer[i] = r
                buffer[i + 1] = g
                buffer[i + 2] = b
                buffer[i + 3] = 255
            }
        }
        guard let provider = CGDataProvider(data: Data(buffer) as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }

    /// 每行用哈希编码成互不相同的行图，保证纵向平移可唯一还原（避免周期性纹理制造别名）。
    private func makeRowCodedImage(height: Int, width: Int) -> CGImage? {
        let bytesPerRow = width * 4
        var buffer = [UInt8](repeating: 0, count: bytesPerRow * height)
        for y in 0..<height {
            let hash = UInt32(truncatingIfNeeded: y) &* 2_654_435_761
            let r = UInt8(truncatingIfNeeded: hash & 0xFF)
            let g = UInt8(truncatingIfNeeded: (hash >> 8) & 0xFF)
            let b = UInt8(truncatingIfNeeded: (hash >> 16) & 0xFF)
            for x in 0..<width {
                let i = y * bytesPerRow + x * 4
                buffer[i] = r
                buffer[i + 1] = g
                buffer[i + 2] = b
                buffer[i + 3] = 255
            }
        }
        let data = Data(buffer)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}
