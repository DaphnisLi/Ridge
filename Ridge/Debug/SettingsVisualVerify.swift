#if DEBUG
import AppKit
import ScreenCaptureKit
import SwiftUI

/// 开发验收：Ridge 自窗截图 +（有录屏权限时）屏底实拍落盘。
/// 触发：`defaults write app.daphnis.Ridge ridge.debug.dumpSettingsScreenshot -bool YES`
enum SettingsVisualVerify {
    static let dumpKey = "ridge.debug.dumpSettingsScreenshot"

    /// 任意窗：读一次 flag 后延迟截图（控制中心 / 底栏）。
    @MainActor
    static func dumpWindowIfRequested(_ window: NSWindow, flagKey: String, path: String) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: flagKey) else { return }
        defaults.set(false, forKey: flagKey)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            captureVisibleContent(window, to: path, label: flagKey)
        }
    }

    /// 用 ScreenCaptureKit 实拍屏幕底部（含程序坞 + 弹层），验收相对位置。
    @MainActor
    static func captureScreenBottom(to path: String, heightPoints: CGFloat = 420) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let strip = CGRect(
            x: screen.frame.minX,
            y: screen.frame.minY,
            width: screen.frame.width,
            height: min(heightPoints, screen.frame.height)
        )
        let cgRect = ScreenshotWindowHitTest.cgRect(fromAppKit: strip).integral
        Task { @MainActor in
            do {
                let image = try await SCScreenshotManager.captureImage(in: cgRect)
                let rep = NSBitmapImageRep(cgImage: image)
                guard let png = rep.representation(using: .png, properties: [:]) else { return }
                try png.write(to: URL(fileURLWithPath: path), options: .atomic)
                AppLog.warn("Settings", "屏底实拍已写", [
                    "path": path,
                    "w": image.width,
                    "h": image.height,
                    "cgY": Int(cgRect.minY),
                    "cgH": Int(cgRect.height)
                ])
            } catch {
                AppLog.warn("Settings", "屏底实拍失败", ["error": "\(error)"])
            }
        }
    }
    static let pngTopPath = "/tmp/ridge-widgets-library-top.png"
    static let pngBottomPath = "/tmp/ridge-widgets-library-bottom.png"
    static let jsonPath = "/tmp/ridge-widgets-library-verify.json"

    @MainActor
    static func runIfRequested(window: NSWindow?) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: dumpKey) else { return }
        defaults.set(false, forKey: dumpKey)
        AppLog.warn("Settings", "开始视觉验收落盘", [
            "section": SettingsNavigator.shared.section.rawValue
        ])
        let label = UserDefaults.standard.string(forKey: "ridge.debug.shotLabel")
            ?? SettingsNavigator.shared.section.rawValue
        let shotPath = "/tmp/ridge-shot-\(label).png"
        // 等 SwiftUI 首帧、侧栏与预览 push 稳定。
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            writeLibraryInventory()
            guard let window else {
                AppLog.warn("Settings", "视觉验收：无设置窗")
                return
            }
            captureVisibleContent(window, to: shotPath, label: label)
            captureVisibleContent(window, to: pngTopPath, label: "top")
            scrollSettingsContent(window, toBottom: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                captureVisibleContent(window, to: pngBottomPath, label: "bottom")
                AppLog.warn("Settings", "视觉验收落盘完成", [
                    "top": pngTopPath,
                    "bottom": pngBottomPath,
                    "json": jsonPath
                ])
            }
        }
    }

    @MainActor
    private static func writeLibraryInventory() {
        let settings = WidgetSettings.shared
        let registry = WidgetRegistry.shared
        settings.reconcile(with: registry)
        let contentIDs = settings.order.filter {
            registry.manifest(for: $0)?.showsInLibrary == true
                && WidgetLibraryLayout.showsInWidgetLibrary($0)
        }
        let deckIDs = ControlDeckSettings.shared.plannedModules
            .filter(\.isLive)
            .map { ControlDeckSettings.pageIDPrefix + "." + $0.id }
            .filter { WidgetLibraryLayout.showsInWidgetLibrary($0) }

        let all = contentIDs + deckIDs
        func rows(_ ids: [WidgetID]) -> [[String: Any]] {
            ids.map { id in
                [
                    "id": id,
                    "title": registry.manifest(for: id)?.displayName
                        ?? ControlDeckSettings.shared.plannedModules
                        .first(where: { ControlDeckSettings.pageIDPrefix + "." + $0.id == id })?
                        .title
                        ?? id,
                    "masterSwitch": WidgetLibraryLayout.showsLibraryMasterSwitch(id),
                    "activeTool": WidgetLibraryLayout.isActiveTool(id),
                    "developer": WidgetLibraryLayout.isDeveloperWidget(id),
                ]
            }
        }

        let passive = all.filter {
            !WidgetLibraryLayout.isDeveloperWidget($0) && !WidgetLibraryLayout.isActiveTool($0)
        }
        let developers = all.filter { WidgetLibraryLayout.isDeveloperWidget($0) }
        let active = WidgetLibraryLayout.defaultFlatDisplayOrder.filter {
            WidgetLibraryLayout.isActiveTool($0) && all.contains($0)
        }

        let payload: [String: Any] = [
            "passiveSection": L10n.Widgets.passiveSectionTitle,
            "activeSection": L10n.Widgets.activeSectionTitle,
            "passive": rows(passive),
            "developer": rows(developers),
            "active": rows(active),
            "activeAllWithoutSwitch": active.allSatisfy { !WidgetLibraryLayout.showsLibraryMasterSwitch($0) },
            "passiveAllWithSwitch": passive.allSatisfy { WidgetLibraryLayout.showsLibraryMasterSwitch($0) },
        ]
        do {
            let data = try JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: URL(fileURLWithPath: jsonPath), options: .atomic)
        } catch {
            AppLog.warn("Settings", "视觉验收 JSON 失败", ["error": "\(error)"])
        }
    }

    /// 控制中心 / 底栏弹层等非设置窗也可落盘。
    @MainActor
    static func captureVisibleContent(_ window: NSWindow, to path: String, label: String) {
        guard let view = window.contentView else { return }
        window.layoutIfNeeded()
        view.layoutSubtreeIfNeeded()
        let bounds = view.bounds
        guard bounds.width > 1, bounds.height > 1,
              let rep = view.bitmapImageRepForCachingDisplay(in: bounds)
        else {
            AppLog.warn("Settings", "视觉验收截图失败", ["label": label])
            return
        }
        view.cacheDisplay(in: bounds, to: rep)
        let image = NSImage(size: bounds.size)
        image.addRepresentation(rep)
        guard let tiff = image.tiffRepresentation,
              let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:])
        else {
            AppLog.warn("Settings", "视觉验收 PNG 编码失败", ["label": label])
            return
        }
        do {
            try png.write(to: URL(fileURLWithPath: path), options: .atomic)
            AppLog.info("Settings", "视觉验收截图已写", [
                "label": label,
                "path": path,
                "w": Int(bounds.width),
                "h": Int(bounds.height)
            ])
        } catch {
            AppLog.warn("Settings", "视觉验收写文件失败", ["error": "\(error)"])
        }
    }

    @MainActor
    private static func scrollSettingsContent(_ window: NSWindow, toBottom: Bool) {
        guard let root = window.contentView else { return }
        let scrolls = collectScrollViews(in: root)
        // 取内容区最大的那个（侧栏外的主栏）。
        guard let scroll = scrolls.max(by: {
            $0.documentVisibleRect.width * $0.documentVisibleRect.height
                < $1.documentVisibleRect.width * $1.documentVisibleRect.height
        }) else {
            AppLog.debug("Settings", "视觉验收：未找到 NSScrollView")
            return
        }
        let doc = scroll.documentView
        let visible = scroll.documentVisibleRect
        let maxY: CGFloat
        if let doc {
            maxY = max(0, doc.bounds.height - visible.height)
        } else {
            maxY = 0
        }
        let target = NSPoint(x: visible.origin.x, y: toBottom ? maxY : 0)
        scroll.contentView.scroll(to: target)
        scroll.reflectScrolledClipView(scroll.contentView)
        AppLog.debug("Settings", "视觉验收已滚动", [
            "toBottom": toBottom,
            "y": Int(target.y),
            "scrollCount": scrolls.count
        ])
    }

    private static func collectScrollViews(in view: NSView) -> [NSScrollView] {
        var result: [NSScrollView] = []
        if let scroll = view as? NSScrollView {
            result.append(scroll)
        }
        for child in view.subviews {
            result.append(contentsOf: collectScrollViews(in: child))
        }
        return result
    }
}
#endif
