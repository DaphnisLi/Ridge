import AppKit
import CoreGraphics
import Foundation

/// 监测前台原生全屏，以及系统 Apps / Siri 启动台遮罩（不依赖辅助功能权限）。
@MainActor
final class FullscreenMonitor {
    /// `fullscreenDisplayIDs`：前台 App 窗铺满的屏；`systemOverlay`：Apps / Siri 等（岛必须让路）。
    var onChange: ((_ fullscreenDisplayIDs: Set<CGDirectDisplayID>, _ systemOverlay: Bool) -> Void)?

    private(set) var fullscreenDisplayIDs: Set<CGDirectDisplayID> = []
    private(set) var isSystemOverlayActive = false
    /// 兼容旧读法：任一块屏被铺满。
    var isFullscreenActive: Bool { !fullscreenDisplayIDs.isEmpty }

    private var observers: [NSObjectProtocol] = []
    private var timer: Timer?
    private var debounceWork: DispatchWorkItem?

    static let systemOverlayBundleIDs: Set<String> = [
        "com.apple.apps.launcher",
        "com.apple.Siri",
        "com.apple.launchpad.launcher",
    ]

    func start() {
        stop()
        let nc = NSWorkspace.shared.notificationCenter
        let space = nc.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.scheduleEvaluate(reason: "space", delay: 0.12) }
        }
        let activate = nc.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            Task { @MainActor in
                // Dock「App」一点就激活：立刻重算，避免岛窗再挡一帧。
                let id = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?
                    .bundleIdentifier
                let delay: TimeInterval = (id.map { Self.systemOverlayBundleIDs.contains($0) } ?? false)
                    ? 0
                    : 0.08
                self?.scheduleEvaluate(reason: "activate", delay: delay)
            }
        }
        observers = [space, activate]

        // 全屏 / Apps 进出有时不发 Space 通知，轮询兜底。
        timer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.evaluate(reason: "poll") }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
        evaluate(reason: "start")
        AppLog.info("Overlay", "全屏/系统遮罩监测已启动")
    }

    func stop() {
        let nc = NSWorkspace.shared.notificationCenter
        observers.forEach { nc.removeObserver($0) }
        observers.removeAll()
        timer?.invalidate()
        timer = nil
        debounceWork?.cancel()
        debounceWork = nil
    }

    /// 立即按当前前台状态重算（设置开关变化时调用）。
    func refresh(reason: String) {
        evaluate(reason: reason)
    }

    private func scheduleEvaluate(reason: String, delay: TimeInterval) {
        debounceWork?.cancel()
        if delay <= 0 {
            evaluate(reason: reason)
            return
        }
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in self?.evaluate(reason: reason) }
        }
        debounceWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func evaluate(reason: String) {
        let covered = Self.detectFrontmostFullscreenDisplayIDs()
        let overlay = Self.detectSystemOverlay()
        guard covered != fullscreenDisplayIDs || overlay != isSystemOverlayActive else { return }
        fullscreenDisplayIDs = covered
        isSystemOverlayActive = overlay
        let frontName = NSWorkspace.shared.frontmostApplication?.localizedName ?? "?"
        let frontID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "?"
        AppLog.warn("Overlay", "桌面遮罩状态变化", [
            "fullscreen": !covered.isEmpty,
            "displays": covered.map { Int($0) },
            "systemOverlay": overlay,
            "reason": reason,
            "app": frontName,
            "bundle": frontID,
            "cover": Self.debugFrontmostCoverSummary()
        ])
        onChange?(covered, overlay)
    }

    /// 前台 App 铺满了哪些物理屏（窗矩形与 `CGDisplayBounds` 相交且几乎盖满）。
    /// 禁止只比宽高：大窗在笔记本上会被误判成也盖住较小的外接屏。
    private static func detectFrontmostFullscreenDisplayIDs() -> Set<CGDirectDisplayID> {
        guard let front = NSWorkspace.shared.frontmostApplication else { return [] }
        let frontPID = front.processIdentifier

        if front.bundleIdentifier == Bundle.main.bundleIdentifier {
            return []
        }

        guard let infoList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return []
        }

        var covered = Set<CGDirectDisplayID>()
        let screens = NSScreen.screens
        for screen in screens {
            let displayID = screen.displayID
            let displayBounds = CGDisplayBounds(displayID)
            guard displayBounds.width > 0, displayBounds.height > 0 else { continue }

            for info in infoList {
                guard let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t,
                      ownerPID == frontPID
                else { continue }

                let layer = info[kCGWindowLayer as String] as? Int ?? 0
                // 普通窗与全屏内容层一般为 0。
                guard layer == 0 else { continue }

                let alpha = info[kCGWindowAlpha as String] as? CGFloat ?? 1
                guard alpha > 0.05 else { continue }

                guard let boundsDict = info[kCGWindowBounds as String] as? [String: CGFloat]
                else { continue }

                let winRect = CGRect(
                    x: boundsDict["X"] ?? 0,
                    y: boundsDict["Y"] ?? 0,
                    width: boundsDict["Width"] ?? 0,
                    height: boundsDict["Height"] ?? 0
                )
                if IslandFullscreenHidePolicy.windowCoversDisplay(
                    windowBounds: winRect,
                    displayBounds: displayBounds
                ) {
                    covered.insert(displayID)
                    break
                }
            }
        }
        return covered
    }

    /// 调试：前台最大窗相对主屏的盖屏余量（排查「全屏时禁用」漏判）。
    static func debugFrontmostCoverSummary() -> String {
        guard let front = NSWorkspace.shared.frontmostApplication else { return "no-front" }
        let pid = front.processIdentifier
        guard let infoList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return "no-list"
        }
        var best: (CGRect, CGFloat) = (.zero, 0)
        for info in infoList {
            guard let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t, ownerPID == pid else { continue }
            let layer = info[kCGWindowLayer as String] as? Int ?? 0
            guard layer == 0 else { continue }
            let alpha = info[kCGWindowAlpha as String] as? CGFloat ?? 1
            guard alpha > 0.05 else { continue }
            guard let boundsDict = info[kCGWindowBounds as String] as? [String: CGFloat] else { continue }
            let rect = CGRect(
                x: boundsDict["X"] ?? 0,
                y: boundsDict["Y"] ?? 0,
                width: boundsDict["Width"] ?? 0,
                height: boundsDict["Height"] ?? 0
            )
            let area = rect.width * rect.height
            if area > best.1 { best = (rect, area) }
        }
        let displayID = CGMainDisplayID()
        let displayBounds = CGDisplayBounds(displayID)
        let covers = IslandFullscreenHidePolicy.windowCoversDisplay(
            windowBounds: best.0,
            displayBounds: displayBounds
        )
        return String(
            format: "win=%.0fx%.0f@%.0f,%.0f disp=%.0fx%.0f cover=%d yGap=%.0f hGap=%.0f",
            best.0.width, best.0.height, best.0.origin.x, best.0.origin.y,
            displayBounds.width, displayBounds.height,
            covers ? 1 : 0,
            best.0.minY,
            displayBounds.height - best.0.height
        )
    }

    /// Dock「App」启动台：经 Siri / Apps.launcher 铺大遮罩；Ridge 层级更高时会盖住导致「打不开」。
    private static func detectSystemOverlay() -> Bool {
        if let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
           systemOverlayBundleIDs.contains(id) {
            return true
        }

        // 启动台进程在跑且仍有可见大窗（前台有时仍报上一个 App）。
        let overlayPIDs = Set(
            NSWorkspace.shared.runningApplications
                .compactMap { app -> pid_t? in
                    guard let id = app.bundleIdentifier,
                          systemOverlayBundleIDs.contains(id)
                    else { return nil }
                    return app.processIdentifier
                }
        )
        guard !overlayPIDs.isEmpty else { return false }

        guard let infoList = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return false
        }

        for screen in NSScreen.screens {
            let displayID = screen.displayID
            let displayBounds = CGDisplayBounds(displayID)
            guard displayBounds.width > 0, displayBounds.height > 0 else { continue }

            for info in infoList {
                guard let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t,
                      overlayPIDs.contains(ownerPID)
                else { continue }

                let layer = info[kCGWindowLayer as String] as? Int ?? 0
                // Apps 走 Siri 时 layer≈23；须高于普通窗。
                guard layer >= 20 else { continue }

                let alpha = info[kCGWindowAlpha as String] as? CGFloat ?? 1
                guard alpha > 0.05 else { continue }

                guard let boundsDict = info[kCGWindowBounds as String] as? [String: CGFloat]
                else { continue }
                let winRect = CGRect(
                    x: boundsDict["X"] ?? 0,
                    y: boundsDict["Y"] ?? 0,
                    width: boundsDict["Width"] ?? 0,
                    height: boundsDict["Height"] ?? 0
                )
                let overlap = winRect.intersection(displayBounds)
                guard !overlap.isNull else { continue }
                // 启动台首帧接近全屏，随后可能收到中间态大面板。
                let coversMost =
                    overlap.width >= displayBounds.width * 0.55
                    && overlap.height >= displayBounds.height * 0.55
                if coversMost {
                    return true
                }
            }
        }
        return false
    }
}
