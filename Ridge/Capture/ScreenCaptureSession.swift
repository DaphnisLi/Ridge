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
    private var sessionKeyLocalMonitor: Any?
    private var sessionKeyGlobalMonitor: Any?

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
        installSessionKeyMonitors()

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
        AppLog.warn("ScreenCapture", "取消截屏", ["reason": reason, "busy": isBusy, "capturing": isCapturing])
        // 静默拆选区，禁止再走 completion 双收；统一 finish 撤 tip。
        ScreenshotSelectionController.shared.abortSilently()
        if isBusy || isCapturing {
            finishScreenshot(reason: reason, image: nil)
            return
        }
        clearScreenshotIsland(reason: "forceCancel:\(reason)")
    }

    private func handleSelection(
        _ outcome: ScreenshotSelectionController.Outcome,
        generation: Int
    ) {
        guard isBusy, captureGeneration == generation else {
            AppLog.debug("ScreenCapture", "选区结果忽略：代数不匹配", [
                "busy": isBusy,
                "gen": generation,
                "now": captureGeneration
            ])
            return
        }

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
        guard isBusy || isCapturing else {
            clearScreenshotIsland(reason: "idempotent:\(reason)")
            return
        }
        captureGeneration += 1
        isBusy = false
        isCapturing = false
        mode = .default
        removeSessionKeyMonitors()
        ScreenshotSelectionController.shared.abortSilently()

        // A 独占 tip 会挡住「已复制」D；必须先撤引导再投复制 / 收岛。
        forceDismissScreenshotGuide(reason: reason)

        if let image {
            copyImageToPasteboard(image)
            AppLog.warn("ScreenCapture", "截屏完成并写入剪贴板", [
                "reason": reason,
                "w": image.width,
                "h": image.height
            ])
            // 对齐 OCR：先 end 穿透，再投 copy tip（此时独占槽已空）。
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                guard let self else { return }
                self.forceDismissScreenshotGuide(reason: "preCopy:\(reason)")
                IslandController.shared?.endExternalPointerTool(reason: "screenshotDone:\(reason)")
                self.presentCopiedTip()
            }
        } else {
            IslandController.shared?.endExternalPointerTool(reason: "screenshotCancel:\(reason)")
            // 取消：无论指针是否在岛上，都收掉截屏引导岛，禁止残留翼 tip。
            IslandController.shared?.collapse(reason: "screenshot:\(reason)")
            AppLog.warn("ScreenCapture", "截屏取消/失败，已撤引导并收岛", ["reason": reason])
        }
    }

    /// 强制撤截屏引导 tip（可重复调用）。
    private func forceDismissScreenshotGuide(reason: String) {
        let tipID = IslandNoticePayload.screenCaptureTipID
        IslandNoticeCenter.shared.dismiss(id: tipID)
        if IslandNoticeCenter.shared.slots.contains(id: tipID)
            || IslandNoticeCenter.shared.current?.id == tipID
        {
            AppLog.warn("ScreenCapture", "截屏 tip 仍在，再次 dismiss", ["reason": reason])
            IslandNoticeCenter.shared.dismiss(id: tipID)
        }
        AppLog.warn("ScreenCapture", "截屏引导 dismiss", [
            "reason": reason,
            "tipGone": !IslandNoticeCenter.shared.slots.contains(id: tipID),
            "primary": IslandNoticeCenter.shared.slots.primary?.id ?? "",
            "current": IslandNoticeCenter.shared.current?.id ?? ""
        ])
    }

    /// 强制清截屏 tip + 收岛（忙碌态异常时兜底）。
    private func clearScreenshotIsland(reason: String) {
        removeSessionKeyMonitors()
        ScreenshotSelectionController.shared.abortSilently()
        forceDismissScreenshotGuide(reason: "clear:\(reason)")
        IslandController.shared?.endExternalPointerTool(reason: "screenshotClear:\(reason)")
        IslandController.shared?.collapse(reason: "screenshotClear:\(reason)")
        AppLog.warn("ScreenCapture", "强制清除截屏岛", [
            "reason": reason,
            "tipGone": !IslandNoticeCenter.shared.slots.contains(
                id: IslandNoticePayload.screenCaptureTipID
            )
        ])
    }

    private func installSessionKeyMonitors() {
        removeSessionKeyMonitors()
        sessionKeyLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleSessionKey(event, source: "sessionLocal") ?? event
        }
        sessionKeyGlobalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            Task { @MainActor in
                _ = self?.handleSessionKey(event, source: "sessionGlobal")
            }
        }
    }

    private func removeSessionKeyMonitors() {
        if let sessionKeyLocalMonitor {
            NSEvent.removeMonitor(sessionKeyLocalMonitor)
            self.sessionKeyLocalMonitor = nil
        }
        if let sessionKeyGlobalMonitor {
            NSEvent.removeMonitor(sessionKeyGlobalMonitor)
            self.sessionKeyGlobalMonitor = nil
        }
    }

    @discardableResult
    private func handleSessionKey(_ event: NSEvent, source: String) -> NSEvent? {
        guard isBusy, isCapturing else { return event }
        if event.keyCode == 53 {
            AppLog.info("ScreenCapture", "会话 Esc 取消", ["source": source])
            cancelScreenshot(reason: "esc:\(source)")
            return source.hasPrefix("sessionLocal") ? nil : event
        }
        if event.keyCode == ScreenshotMode.toggleKeyCode {
            toggleScreenshotMode(reason: "tab:\(source)")
            return source.hasPrefix("sessionLocal") ? nil : event
        }
        return event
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
        // 压制剪贴板监听再冒一条「已复制」，只保留本会话投递的圆岛。
        ClipboardHistoryStore.shared.suppressHistory(
            forChangeCount: board.changeCount,
            reason: "screenshotCapture"
        )
    }

    private func presentCopiedTip() {
        let guideID = IslandNoticePayload.screenCaptureTipID
        // 独占未清干净时 D 会被挡住 → 再撤一次。
        if IslandNoticeCenter.shared.slots.contains(id: guideID) {
            AppLog.warn("ScreenCapture", "投递已复制前仍有截屏引导，先撤")
            IslandNoticeCenter.shared.dismiss(id: guideID)
        }
        // id 须 `copy.` 前缀，才能走「已复制」圆岛动效与时长。
        let tipID = "copy.screenshot.\(UUID().uuidString)"
        IslandNoticeCenter.shared.present(
            .clipboardCaptureHint(
                id: tipID,
                text: L10n.ControlCenter.screenshotCopied,
                symbol: "camera.viewfinder"
            )
        )
        AppLog.warn("ScreenCapture", "已投递截图复制提示", [
            "tip": tipID,
            "guideGone": !IslandNoticeCenter.shared.slots.contains(id: guideID),
            "primary": IslandNoticeCenter.shared.slots.primary?.id ?? "",
            "secondary": IslandNoticeCenter.shared.slots.secondary?.id ?? ""
        ])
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
