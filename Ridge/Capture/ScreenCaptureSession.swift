import AppKit
import ApplicationServices
import Combine
import Foundation
import ScreenCaptureKit

/// Ridge 本机截屏 / 录屏（PRODUCT §5.5.1，**A**）。
/// 截屏：自研选区（悬停吸窗 / 拖拽框选）；短=单帧，长=自动滚动拼接。
@MainActor
final class ScreenCaptureSession: ObservableObject {
    static let shared = ScreenCaptureSession()

    @Published private(set) var mode: ScreenshotMode = .default
    @Published private(set) var isCapturing = false

    private var isBusy = false
    private var captureGeneration = 0

    private init() {}

    // MARK: - Screenshot

    func beginScreenshot() {
        guard !isBusy else {
            AppLog.warn("ScreenCapture", "截屏忽略：仍忙碌")
            return
        }

        if !ensureScreenCapturePermission(reason: "screenshotBegin") {
            return
        }

        isBusy = true
        isCapturing = true
        mode = .default
        captureGeneration += 1
        let generation = captureGeneration

        IslandController.shared?.beginExternalPointerTool(reason: "screenshot")
        IslandNoticeCenter.shared.present(.screenCaptureTip)
        AppLog.warn("ScreenCapture", "开始交互截屏", ["mode": mode.rawValue])

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, self.isBusy, self.captureGeneration == generation else { return }
            ScreenshotSelectionController.shared.begin { [weak self] outcome in
                Task { @MainActor in
                    self?.handleSelection(outcome, generation: generation)
                }
            }
        }
    }

    func setScreenshotMode(_ next: ScreenshotMode) {
        guard isBusy, isCapturing else { return }
        if next == .long {
            guard ensureAccessibilityForLongCapture(reason: "modeSwitch") else {
                AppLog.warn("ScreenCapture", "长截屏模式切换失败：无辅助功能")
                return
            }
        }
        guard mode != next else { return }
        mode = next
        AppLog.info("ScreenCapture", "截屏模式切换", ["mode": next.rawValue])
    }

    /// Tab 等快捷键：在截屏 / 长截屏间切换。
    func toggleScreenshotMode(reason: String = "hotkey") {
        let next = mode.toggled()
        AppLog.info("ScreenCapture", "截屏模式快捷键切换", [
            "reason": reason,
            "from": mode.rawValue,
            "to": next.rawValue
        ])
        setScreenshotMode(next)
    }

    func cancelScreenshot(reason: String) {
        guard isBusy, isCapturing else { return }
        ScreenshotSelectionController.shared.cancel()
        finishScreenshot(reason: reason, image: nil)
    }

    private func handleSelection(
        _ outcome: ScreenshotSelectionController.Outcome,
        generation: Int
    ) {
        guard isBusy, captureGeneration == generation else { return }

        switch outcome {
        case .cancelled:
            finishScreenshot(reason: "cancelled", image: nil)
        case .window(let target):
            AppLog.info("ScreenCapture", "截取窗口", [
                "owner": target.ownerName,
                "mode": mode.rawValue
            ])
            let appKit = ScreenshotWindowHitTest.appKitRect(fromCG: target.boundsCG)
            Task { @MainActor in
                await captureCommittedRegion(appKit, generation: generation)
            }
        case .region(let appKitRect):
            AppLog.info("ScreenCapture", "截取框选", [
                "w": Int(appKitRect.width),
                "h": Int(appKitRect.height),
                "mode": mode.rawValue
            ])
            Task { @MainActor in
                await captureCommittedRegion(appKitRect, generation: generation)
            }
        }
    }

    private func captureCommittedRegion(_ appKitRect: CGRect, generation: Int) async {
        guard isBusy, captureGeneration == generation else { return }

        try? await Task.sleep(nanoseconds: 60_000_000)
        guard isBusy, captureGeneration == generation else { return }

        do {
            let image: CGImage
            if mode == .long {
                guard ensureAccessibilityForLongCapture(reason: "longCapture") else {
                    finishScreenshot(reason: "accessibilityDenied", image: nil)
                    return
                }
                image = try await ScreenshotScrollStitcher.captureScrollingRegion(
                    appKitRect: appKitRect,
                    shouldContinue: { [weak self] in
                        guard let self else { return false }
                        return self.isBusy && self.captureGeneration == generation
                    }
                )
            } else {
                let cgRect = ScreenshotWindowHitTest.cgRect(fromAppKit: appKitRect).integral
                image = try await SCScreenshotManager.captureImage(in: cgRect)
            }
            finishScreenshot(reason: "done", image: image)
        } catch {
            AppLog.warn("ScreenCapture", "截屏失败", ["error": "\(error)"])
            finishScreenshot(reason: "captureFailed", image: nil)
        }
    }

    private func finishScreenshot(reason: String, image: CGImage?) {
        captureGeneration += 1
        isBusy = false
        isCapturing = false
        mode = .default
        IslandNoticeCenter.shared.dismiss(id: IslandNoticePayload.screenCaptureTipID)
        IslandController.shared?.endExternalPointerTool(reason: "screenshot:\(reason)")

        if let image {
            copyImageToPasteboard(image)
            presentCopiedTip()
            AppLog.warn("ScreenCapture", "截屏完成并写入剪贴板", [
                "reason": reason,
                "w": image.width,
                "h": image.height
            ])
        } else {
            if IslandController.shared?.isHoveringIsland != true {
                IslandController.shared?.collapse(reason: "screenshot:\(reason)")
            }
            AppLog.warn("ScreenCapture", "截屏结束", ["reason": reason])
        }
    }

    private func copyImageToPasteboard(_ image: CGImage) {
        let nsImage = NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
        let board = NSPasteboard.general
        board.clearContents()
        if let tiff = nsImage.tiffRepresentation {
            board.setData(tiff, forType: .tiff)
        } else {
            board.writeObjects([nsImage])
        }
    }

    private func presentCopiedTip() {
        IslandNoticeCenter.shared.present(
            .clipboardCaptureHint(
                id: "screenshot.copied",
                text: L10n.ControlCenter.screenshotCopied,
                symbol: "camera.viewfinder"
            )
        )
    }

    private func ensureScreenCapturePermission(reason: String) -> Bool {
        if CGPreflightScreenCaptureAccess() { return true }
        AppLog.warn("ScreenCapture", "申请屏幕录制", ["reason": reason])
        let granted = CGRequestScreenCaptureAccess()
        if granted || CGPreflightScreenCaptureAccess() { return true }
        SystemPrivacyOpener.open(anchor: "Privacy_ScreenCapture")
        IslandNoticeCenter.shared.present(
            .clipboardCaptureHint(
                id: "screenshot.permission.screen",
                text: L10n.ControlCenter.screenshotNeedScreenCapture,
                symbol: "camera.viewfinder"
            )
        )
        AppLog.warn("ScreenCapture", "屏幕录制未授权，已打开系统设置", ["reason": reason])
        return false
    }

    @discardableResult
    private func ensureAccessibilityForLongCapture(reason: String) -> Bool {
        if AXIsProcessTrusted() { return true }
        let prompted = AXIsProcessTrustedWithOptions(
            [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        )
        if prompted || AXIsProcessTrusted() { return true }
        SystemPrivacyOpener.open(anchor: "Privacy_Accessibility")
        IslandNoticeCenter.shared.present(
            .clipboardCaptureHint(
                id: "screenshot.permission.ax",
                text: L10n.ControlCenter.screenshotNeedAccessibility,
                symbol: "hand.raised"
            )
        )
        AppLog.warn("ScreenCapture", "辅助功能未授权，已打开系统设置", ["reason": reason])
        return false
    }

    // MARK: - Recording

    func beginRecording() {
        guard !isBusy else {
            AppLog.warn("ScreenCapture", "录屏忽略：仍忙碌")
            return
        }
        isBusy = true
        IslandController.shared?.beginExternalPointerTool(reason: "screenRecord")
        IslandNoticeCenter.shared.present(.screenRecordTip)
        AppLog.warn("ScreenCapture", "唤起系统截屏工具（录屏）")

        let url = URL(fileURLWithPath: "/System/Applications/Utilities/Screenshot.app")
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: config) { [weak self] _, error in
            DispatchQueue.main.async {
                if let error {
                    AppLog.error("ScreenCapture", "打开 Screenshot.app 失败", ["error": "\(error)"])
                    self?.cancelRecording(reason: "openFailed")
                    return
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 120) {
                    guard self?.isBusy == true, self?.isCapturing == false else { return }
                    self?.cancelRecording(reason: "timeout")
                }
            }
        }
    }

    func cancelRecording(reason: String) {
        guard isBusy else { return }
        isBusy = false
        IslandNoticeCenter.shared.dismiss(id: IslandNoticePayload.screenRecordTipID)
        IslandController.shared?.endExternalPointerTool(reason: "screenRecord:\(reason)")
        AppLog.warn("ScreenCapture", "录屏引导结束", ["reason": reason])
    }

    func stopRecordingFromIsland() {
        cancelRecording(reason: "islandStop")
    }
}
