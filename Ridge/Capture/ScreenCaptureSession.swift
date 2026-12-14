import AppKit
import ApplicationServices
import Combine
import Foundation
import ScreenCaptureKit

/// Ridge 本机截屏 / 录屏（PRODUCT §5.5.1，**A**）。
/// 截屏：自研选区（悬停吸窗 / 拖拽框选）；短=单帧，长=自动滚动拼接。
/// 录屏：同款选区开录（禁 Screenshot.app）；成片写入「下载」根目录。
@MainActor
final class ScreenCaptureSession: ObservableObject {
    static let shared = ScreenCaptureSession()

    @Published private(set) var mode: ScreenshotMode = .default
    @Published private(set) var isCapturing = false
    /// 选区已确认、正在滚动拼接 / 出图：此时禁止再切短/长模式（PRODUCT §5.5.1）。
    @Published private(set) var isCaptureCommitted = false
    /// 区域流已在写盘（选区结束后）。
    @Published private(set) var isRecording = false
    /// 已录时长（秒）；岛上红点旁显示。
    @Published private(set) var recordingElapsedSeconds: Int = 0

    private var isBusy = false
    private var captureGeneration = 0
    private var recordGeneration = 0
    /// 长截屏滚动中按了回车 / 点了岛上「⏎ 结束」：只停滚、照常拼接出图（Esc 才是丢弃）。
    private var longCaptureStopRequested = false
    private var sessionKeyLocalMonitor: Any?
    private var sessionKeyGlobalMonitor: Any?
    private var recordKeyLocalMonitor: Any?
    private var recordKeyGlobalMonitor: Any?
    private var recordingStartedAt: Date?
    private var recordingTick: AnyCancellable?
    private let regionRecorder = ScreenRegionRecorder()

    private init() {}

    /// 岛上 / 样张：`0:05` / `1:02:03`。
    static func formatRecordingElapsed(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, sec)
        }
        return String(format: "%d:%02d", m, sec)
    }

    // MARK: - Screenshot

    func beginScreenshot(initialMode: ScreenshotMode = .default) {
        guard !isBusy else {
            AppLog.warn("ScreenCapture", "截屏忽略：仍忙碌")
            return
        }

        if !ensureScreenCapturePermission(reason: "screenshotBegin") {
            return
        }
        if initialMode == .long {
            guard ensureAccessibilityForLongCapture(reason: "screenshotBeginLong") else {
                return
            }
        }

        isBusy = true
        isCapturing = true
        mode = initialMode
        longCaptureStopRequested = false
        captureGeneration += 1
        let generation = captureGeneration
        installSessionKeyMonitors()

        IslandController.shared?.beginExternalPointerTool(reason: "screenshot")
        IslandNoticeCenter.shared.present(.screenCaptureTip)
        // 选区层抢 key 前先钉住控制中心，避免 .transient 被系统收起。
        ControlCenterPanelController.shared.beginRetainVisibleForCapture(reason: "screenshotBegin")
        AppLog.warn("ScreenCapture", "开始交互截屏", [
            "mode": mode.rawValue,
            "via": initialMode == .default ? "default" : initialMode.rawValue
        ])

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, self.isBusy, self.captureGeneration == generation else { return }
            ScreenshotSelectionController.shared.begin(options: .screenshot) { [weak self] outcome in
                Task { @MainActor in
                    self?.handleSelection(outcome, generation: generation)
                }
            }
            // 必须 begin 之后设：begin 开头会清钩子（防上一轮残留窗口误触发）。
            // 两阶段：撤层前先隐藏设置窗（防闪帧），撤层完成后再 orderBack 压后台 + 归还前台。
            // 选区层还是 key window 时 `NSApp.deactivate()` 会被系统忽略，
            // Ridge 仍 active → 设置窗 normal 级就盖在其他 App 之上。
            ScreenshotSelectionController.shared.onWillTeardown = {
                MenuBarController.shared?.hideSettingsBeforeTeardown()
            }
            ScreenshotSelectionController.shared.onDidTeardown = {
                MenuBarController.shared?.resumeSettingsAfterOverlay()
            }
        }
    }

    /// 是否允许切短/长模式：选区确认后（滚动拼接中）一律锁定。
    nonisolated static func canSwitchMode(isBusy: Bool, isCapturing: Bool, isCommitted: Bool) -> Bool {
        isBusy && isCapturing && !isCommitted
    }

    func setScreenshotMode(_ next: ScreenshotMode) {
        guard Self.canSwitchMode(
            isBusy: isBusy,
            isCapturing: isCapturing,
            isCommitted: isCaptureCommitted
        ) else {
            // 已经开始出图（长截屏滚动拼接中）：模式锁定，切换无效。
            if isCaptureCommitted {
                AppLog.warn("ScreenCapture", "截屏已开始，忽略模式切换", [
                    "next": next.rawValue,
                    "mode": mode.rawValue
                ])
            }
            return
        }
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
        guard !isCaptureCommitted else {
            AppLog.warn("ScreenCapture", "截屏已开始，忽略 Tab 切换", ["reason": reason])
            return
        }
        let next = mode.toggled()
        AppLog.info("ScreenCapture", "截屏模式快捷键切换", [
            "reason": reason,
            "from": mode.rawValue,
            "to": next.rawValue
        ])
        setScreenshotMode(next)
    }

    /// 长截屏已锁模式时请求结束（回车 / 点岛上「⏎ 结束」）：只停滚，
    /// 仍把已经拍到的帧拼成图；与 Esc 的「丢弃」区分开。
    func requestLongCaptureStop(reason: String) {
        guard isBusy, isCapturing, isCaptureCommitted, mode == .long, !longCaptureStopRequested else {
            return
        }
        longCaptureStopRequested = true
        AppLog.warn("ScreenCapture", "长截屏请求结束（保留已拍内容）", ["reason": reason])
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
        // 选区一旦确认就锁模式：长截屏滚动中不允许再切回短截屏。
        isCaptureCommitted = true

        try? await Task.sleep(nanoseconds: 60_000_000)
        guard isBusy, captureGeneration == generation else { return }

        do {
            let image: CGImage
            if mode == .long {
                guard ensureAccessibilityForLongCapture(reason: "longCapture") else {
                    finishScreenshot(reason: "accessibilityDenied", image: nil)
                    return
                }
                // 滚动期间保留选区遮罩：外部压暗、选区内透亮，观感与选区态一致。
                ScreenshotDimOverlayController.shared.show(holeAppKitRect: appKitRect)
                image = try await ScreenshotScrollStitcher.captureScrollingRegion(
                    appKitRect: appKitRect,
                    shouldContinue: { [weak self] in
                        guard let self else { return false }
                        return self.isBusy
                            && self.captureGeneration == generation
                            && !self.longCaptureStopRequested
                    },
                    isCancelled: { [weak self] in
                        guard let self else { return true }
                        return !self.isBusy || self.captureGeneration != generation
                    }
                )
            } else {
                let cgRect = ScreenshotWindowHitTest.cgRect(fromAppKit: appKitRect).integral
                image = try await SCScreenshotManager.captureImage(in: cgRect)
            }
            finishScreenshot(reason: "done", image: image)
        } catch ScreenshotScrollStitcher.StitchError.cancelled {
            // Esc 取消路径已自行收尾，这里不再二次 finish。
            AppLog.info("ScreenCapture", "长截屏已取消，放弃拼接")
        } catch {
            AppLog.warn("ScreenCapture", "截屏失败", ["error": "\(error)"])
            finishScreenshot(reason: "captureFailed", image: nil)
        }
    }

    private func finishScreenshot(reason: String, image: CGImage?) {
        ControlCenterPanelController.shared.endRetainVisibleForCapture(reason: "screenshot:\(reason)")
        guard isBusy || isCapturing else {
            clearScreenshotIsland(reason: "idempotent:\(reason)")
            return
        }
        captureGeneration += 1
        isBusy = false
        isCapturing = false
        isCaptureCommitted = false
        longCaptureStopRequested = false
        ScreenshotDimOverlayController.shared.hide()
        mode = .default
        removeSessionKeyMonitors()
        ScreenshotSelectionController.shared.abortSilently()

        // A 独占 tip 会挡住「已复制」D；必须先撤引导再投复制 / 收岛。
        forceDismissScreenshotGuide(reason: reason)

        if let image {
            let copyBegan = DispatchTime.now().uptimeNanoseconds
            copyImageToPasteboard(image)
            AppLog.warn("ScreenCapture", "截屏完成并写入剪贴板", [
                "reason": reason,
                "w": image.width,
                "h": image.height,
                "copyMs": Int((DispatchTime.now().uptimeNanoseconds - copyBegan) / 1_000_000)
            ])
            // 关键：SelectionController.finish 里 teardownUI（撤选区层）先于 completion cb 同步执行，
            // 所以到 handleSelection 时选区层已经没了 → 设置窗正在露出来。必须立刻 endExternalPointerTool
            // 让 resume（orderBack/orderOut 设置窗 + deactivate + 降 accessory）在这里同步完成，
            // 否则设置窗会在 0.04s gap 里抢前台。
            IslandController.shared?.endExternalPointerTool(reason: "screenshotDone:\(reason)")
            // 投 copy tip 保持延迟：等选区层完全撤完再投，避免 tip 和残留遮罩叠。
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) { [weak self] in
                guard let self else { return }
                self.forceDismissScreenshotGuide(reason: "preCopy:\(reason)")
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
        ControlCenterPanelController.shared.endRetainVisibleForCapture(reason: "clear:\(reason)")
        isCaptureCommitted = false
        longCaptureStopRequested = false
        ScreenshotDimOverlayController.shared.hide()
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
        // 长截屏滚动拼接中：回车 = 结束并出图（岛上键帽同步显示 ⏎）。
        if event.keyCode == 36, isCaptureCommitted, mode == .long {
            requestLongCaptureStop(reason: "return:\(source)")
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
        if !ensureScreenCapturePermission(reason: "recordBegin") {
            return
        }

        isBusy = true
        isRecording = false
        recordGeneration += 1
        let generation = recordGeneration

        IslandController.shared?.beginExternalPointerTool(reason: "screenRecord")
        IslandNoticeCenter.shared.present(.screenRecordTip)
        ControlCenterPanelController.shared.beginRetainVisibleForCapture(reason: "recordBegin")
        AppLog.warn("ScreenCapture", "开始交互录屏选区")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, self.isBusy, self.recordGeneration == generation, !self.isRecording else { return }
            ScreenshotSelectionController.shared.begin(options: .screenRecord) { [weak self] outcome in
                Task { @MainActor in
                    self?.handleRecordSelection(outcome, generation: generation)
                }
            }
        }
    }

    private func handleRecordSelection(
        _ outcome: ScreenshotSelectionController.Outcome,
        generation: Int
    ) {
        guard isBusy, recordGeneration == generation, !isRecording else {
            AppLog.debug("ScreenCapture", "录屏选区忽略：代数不匹配", [
                "busy": isBusy,
                "recording": isRecording,
                "gen": generation,
                "now": recordGeneration
            ])
            return
        }

        switch outcome {
        case .cancelled:
            finishRecordingSession(reason: "cancelled", savedURL: nil)
        case .window(let target):
            let appKit = ScreenshotWindowHitTest.appKitRect(fromCG: target.boundsCG)
            AppLog.info("ScreenCapture", "录屏窗口选区", ["owner": target.ownerName])
            Task { @MainActor in
                await startRegionRecording(appKit, generation: generation)
            }
        case .region(let appKitRect):
            AppLog.info("ScreenCapture", "录屏框选/全屏", [
                "w": Int(appKitRect.width),
                "h": Int(appKitRect.height)
            ])
            Task { @MainActor in
                await startRegionRecording(appKitRect, generation: generation)
            }
        }
    }

    private func startRegionRecording(_ appKitRect: CGRect, generation: Int) async {
        guard isBusy, recordGeneration == generation, !isRecording else { return }
        // 拆掉选区遮罩后再开流，避免把半透明蒙层录进去。
        try? await Task.sleep(nanoseconds: 80_000_000)
        guard isBusy, recordGeneration == generation else { return }

        do {
            try await regionRecorder.start(appKitRect: appKitRect)
            guard isBusy, recordGeneration == generation else {
                await regionRecorder.cancel()
                return
            }
            isRecording = true
            beginRecordingElapsedClock()
            installRecordKeyMonitors()
            // 选区结束穿透可关；录屏中仍要能点岛上「结束」。
            IslandController.shared?.endExternalPointerTool(reason: "screenRecordSelectingDone")
            AppLog.warn("ScreenCapture", "区域录屏进行中", [
                "w": Int(appKitRect.width),
                "h": Int(appKitRect.height)
            ])
        } catch {
            AppLog.error("ScreenCapture", "区域录屏启动失败", ["error": "\(error)"])
            finishRecordingSession(reason: "startFailed", savedURL: nil)
        }
    }

    private func beginRecordingElapsedClock() {
        recordingTick?.cancel()
        recordingStartedAt = Date()
        recordingElapsedSeconds = 0
        recordingTick = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in
                guard let self, let start = self.recordingStartedAt else { return }
                self.recordingElapsedSeconds = max(0, Int(now.timeIntervalSince(start)))
            }
    }

    private func endRecordingElapsedClock() {
        recordingTick?.cancel()
        recordingTick = nil
        recordingStartedAt = nil
        recordingElapsedSeconds = 0
    }

    func stopRecordingFromIsland() {
        guard isBusy else { return }
        if isRecording {
            Task { @MainActor in
                await stopActiveRecording(reason: "islandStop")
            }
        } else {
            // 仍在选区：等同取消。
            ScreenshotSelectionController.shared.abortSilently()
            finishRecordingSession(reason: "islandStopSelecting", savedURL: nil)
        }
    }

    func cancelRecording(reason: String) {
        guard isBusy else { return }
        if isRecording {
            Task { @MainActor in
                await regionRecorder.cancel()
                finishRecordingSession(reason: reason, savedURL: nil)
            }
        } else {
            ScreenshotSelectionController.shared.abortSilently()
            finishRecordingSession(reason: reason, savedURL: nil)
        }
    }

    private func stopActiveRecording(reason: String) async {
        guard isBusy, isRecording else {
            finishRecordingSession(reason: reason, savedURL: nil)
            return
        }
        do {
            let url = try await regionRecorder.stop()
            finishRecordingSession(reason: reason, savedURL: url)
        } catch {
            AppLog.error("ScreenCapture", "停止录屏失败", ["error": "\(error)", "reason": reason])
            await regionRecorder.cancel()
            finishRecordingSession(reason: "stopFailed:\(reason)", savedURL: nil)
        }
    }

    private func finishRecordingSession(reason: String, savedURL: URL?) {
        ControlCenterPanelController.shared.endRetainVisibleForCapture(reason: "record:\(reason)")
        removeRecordKeyMonitors()
        endRecordingElapsedClock()
        recordGeneration += 1
        isBusy = false
        isRecording = false
        forceDismissRecordGuide(reason: reason)
        IslandController.shared?.endExternalPointerTool(reason: "screenRecord:\(reason)")

        if let savedURL {
            NSWorkspace.shared.activateFileViewerSelecting([savedURL])
            // 录屏完成不再上岛提示：撤引导后直接收岛（悬停中则等指针离开自然收）。
            if IslandController.shared?.isHoveringIsland != true {
                IslandController.shared?.collapse(reason: "screenRecord:\(reason)")
            }
            AppLog.warn("ScreenCapture", "录屏完成已保存", [
                "reason": reason,
                "path": savedURL.path
            ])
        } else {
            if IslandController.shared?.isHoveringIsland != true {
                IslandController.shared?.collapse(reason: "screenRecord:\(reason)")
            }
            AppLog.warn("ScreenCapture", "录屏结束（无成片）", ["reason": reason])
        }
    }

    private func forceDismissRecordGuide(reason: String) {
        let tipID = IslandNoticePayload.screenRecordTipID
        IslandNoticeCenter.shared.dismiss(id: tipID)
        if IslandNoticeCenter.shared.slots.contains(id: tipID)
            || IslandNoticeCenter.shared.current?.id == tipID
        {
            IslandNoticeCenter.shared.dismiss(id: tipID)
        }
        AppLog.warn("ScreenCapture", "录屏引导 dismiss", [
            "reason": reason,
            "tipGone": !IslandNoticeCenter.shared.slots.contains(id: tipID)
        ])
    }

    private func installRecordKeyMonitors() {
        removeRecordKeyMonitors()
        recordKeyLocalMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53 else { return event }
            AppLog.info("ScreenCapture", "录屏 Esc 停止", ["source": "local"])
            DispatchQueue.main.async {
                self?.stopRecordingFromIsland()
            }
            return nil
        }
        recordKeyGlobalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53 else { return }
            AppLog.info("ScreenCapture", "录屏 Esc 停止", ["source": "global"])
            DispatchQueue.main.async {
                self?.stopRecordingFromIsland()
            }
        }
    }

    private func removeRecordKeyMonitors() {
        if let recordKeyLocalMonitor {
            NSEvent.removeMonitor(recordKeyLocalMonitor)
            self.recordKeyLocalMonitor = nil
        }
        if let recordKeyGlobalMonitor {
            NSEvent.removeMonitor(recordKeyGlobalMonitor)
            self.recordKeyGlobalMonitor = nil
        }
    }
}
