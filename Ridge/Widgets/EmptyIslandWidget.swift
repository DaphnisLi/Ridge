import AppKit
import Foundation
import SwiftUI

/// 系统空态岛：尚无用户小组件争夺时占页位。不进设置排序；**不画引导文案**（展开/收起过渡也不得闪「去添加」）。
@MainActor
final class EmptyIslandWidget: IslandWidget {
    static let manifest = WidgetManifest(
        id: SystemWidgetID.empty,
        displayName: "Ridge",
        summary: L10n.Widgets.emptySummary,
        version: "1.0.0",
        source: .builtin,
        kind: .systemEmpty,
        supportsPinning: false,
        defaultGridSize: .twoByOne
    )

    private let context: WidgetContext
    var priority: Int = 0
    private(set) var wantsDisplay = false
    private(set) var requestedAt = Date.distantPast

    init(context: WidgetContext) {
        self.context = context
    }

    func makeView() -> AnyView {
        // 空白占位：禁止再画「尚未添加 / 去添加小组件」。
        AnyView(
            Color.clear
                .frame(width: 1, height: 1)
                .accessibilityHidden(true)
        )
    }

    func onAppear() {
        context.log("空态岛出现（空白占位）")
    }

    func onDisappear() {
        context.log("空态岛收起")
    }

    func refresh() {}
}
