import Combine
import Foundation
import SwiftUI

/// 股票行情：自选不设上限；屏底玻璃卡展示现价 / 涨跌 / 分时（多只横滑）。
@MainActor
final class StockWidget: IslandWidget {
    static let manifest = WidgetManifest(
        id: "builtin.stocks",
        displayName: L10n.Stocks.widgetName,
        summary: L10n.Stocks.widgetSummary,
        source: .builtin,
        kind: .content,
        defaultGridSize: .twoByOne
    )

    private let context: WidgetContext
    private let session = StockSession.shared
    private let widgetSettings = WidgetSettings.shared

    var priority: Int = 0
    private(set) var wantsDisplay = false
    private(set) var requestedAt = Date.distantPast
    var title: String { "" }

    private var observers: Set<AnyCancellable> = []

    init(context: WidgetContext) {
        self.context = context
        widgetSettings.$disabledIDs
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.syncEnabled(reason: "settings")
            }
            .store(in: &observers)
        session.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.syncDemand(reason: "session")
            }
            .store(in: &observers)
        syncEnabled(reason: "init")
    }

    func makeView() -> AnyView {
        AnyView(
            StockIslandView(
                session: session,
                settings: StockSettings.shared
            )
        )
    }

    func onAppear() {
        context.log("股票 onAppear")
        syncEnabled(reason: "appear")
    }

    func onDisappear() {
        context.log("股票 onDisappear")
    }

    func refresh() {
        syncEnabled(reason: "refresh")
    }

    private func syncEnabled(reason: String) {
        let enabled = widgetSettings.isEnabled(Self.manifest.id)
        session.setWidgetEnabled(enabled)
        syncDemand(reason: reason)
    }

    private func syncDemand(reason: String) {
        // PRODUCT §5.4：股票只走控制中心底栏，禁止占岛分页。
        if wantsDisplay {
            wantsDisplay = false
            AppLog.info("Stocks", "撤回展示（底栏专属不上岛）", ["reason": reason])
            context.withdrawDisplay()
        }
    }
}
