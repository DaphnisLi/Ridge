import Foundation
import SwiftUI

/// 截屏 / 长截屏：库内开关 + 快捷键唤醒；岛上**不常驻**，引导走 `system.islandNotice`。
@MainActor
final class ScreenshotWidget: IslandWidget {
    static let manifest = WidgetManifest(
        id: "builtin.screenshot",
        displayName: L10n.Screenshot.widgetName,
        summary: L10n.Screenshot.widgetSummary,
        source: .builtin,
        kind: .content,
        supportsPinning: false,
        defaultGridSize: .twoByOne
    )

    private let context: WidgetContext

    var priority: Int = 0
    private(set) var wantsDisplay = false
    private(set) var requestedAt = Date.distantPast
    var title: String { "" }

    init(context: WidgetContext) {
        self.context = context
        context.log("截屏小组件已创建（快捷键模式）")
    }

    func makeView() -> AnyView {
        AnyView(Color.clear.frame(width: 1, height: 1))
    }

    func onAppear() {
        context.log("截屏 onAppear（不应上岛常驻）")
    }

    func onDisappear() {
        context.log("截屏 onDisappear")
    }

    func refresh() {
        CaptureHotKeyCoordinator.shared.sync(reason: "screenshotRefresh")
    }
}
