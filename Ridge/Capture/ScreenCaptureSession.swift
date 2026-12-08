import AppKit
import Foundation

/// Ridge 本机截屏 / 录屏（PRODUCT §5.5.1，**A**）。
/// 截屏：系统交互式框选写入剪贴板；录屏：唤起系统截屏工具的录制流（本阶段不做监听其它 App 录屏）。
@MainActor
final class ScreenCaptureSession {
    static let shared = ScreenCaptureSession()

    private var runningTask: Process?
    private var isBusy = false

    private init() {}

    func beginScreenshot() {
        guard !isBusy else {
            AppLog.warn("ScreenCapture", "截屏忽略：仍忙碌")
            return
        }
        isBusy = true
        IslandController.shared?.beginExternalPointerTool(reason: "screenshot")
        IslandNoticeCenter.shared.present(.screenCaptureTip)
        AppLog.warn("ScreenCapture", "开始交互截屏")

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        // -i 交互框选；-c 写入剪贴板；-x 静音。
        process.arguments = ["-i", "-c", "-x"]
        process.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async {
                self?.finishScreenshot(status: proc.terminationStatus)
            }
        }
        do {
            try process.run()
            runningTask = process
        } catch {
            AppLog.error("ScreenCapture", "截屏进程启动失败", ["error": "\(error)"])
            finishScreenshot(status: -1)
        }
    }

    private func finishScreenshot(status: Int32) {
        runningTask = nil
        isBusy = false
        IslandNoticeCenter.shared.dismiss(id: IslandNoticePayload.screenCaptureTipID)
        IslandController.shared?.endExternalPointerTool(reason: "screenshotDone")
        AppLog.warn("ScreenCapture", "截屏结束", ["status": Int(status)])
    }

    func beginRecording() {
        guard !isBusy else {
            AppLog.warn("ScreenCapture", "录屏忽略：仍忙碌")
            return
        }
        isBusy = true
        IslandController.shared?.beginExternalPointerTool(reason: "screenRecord")
        IslandNoticeCenter.shared.present(.screenRecordTip)
        AppLog.warn("ScreenCapture", "唤起系统截屏工具（录屏）")

        // 系统 Screenshot.app：用户可在工具条选「录制」。本阶段不做自研 SCStream 全会话。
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
                // 给用户操作窗口；点岛上「结束」或超时后撤 tip。
                DispatchQueue.main.asyncAfter(deadline: .now() + 120) {
                    guard self?.isBusy == true else { return }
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
