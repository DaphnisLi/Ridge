import Carbon.HIToolbox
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
}
