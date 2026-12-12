import SwiftUI

/// 剪贴板历史二级面板（倒计时同款壳：定宽、内容垫、雾晕 bleed）。
struct ControlCenterShelfPanelView: View {
    var body: some View {
        ShelfClipboardDeckView()
            .frame(width: ControlCenterChrome.panelWidth)
            .frame(minHeight: 220, maxHeight: ControlCenterChrome.estimatedSecondaryDeckPanelHeight)
            .padding(ControlCenterChrome.panelFogBleed)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(L10n.Shelf.deckTitle)
            .onAppear {
                AppLog.debug("ControlCenter", "剪贴板二级面板出现")
            }
    }
}

/// 股票行情二级面板：自选单列纵向列表。
struct ControlCenterStocksPanelView: View {
    var body: some View {
        StockIslandView(
            session: StockSession.shared,
            settings: StockSettings.shared
        )
        .padding(ControlCenterChrome.contentInset)
        .frame(width: ControlCenterChrome.panelWidth)
        .frame(minHeight: 120, maxHeight: ControlCenterChrome.estimatedSecondaryDeckPanelHeight)
        .padding(ControlCenterChrome.panelFogBleed)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.ControlCenter.stocks)
        .onAppear {
            StockSession.shared.start()
            AppLog.debug("ControlCenter", "股票二级面板出现")
        }
    }
}

/// 输出音量二级面板：主音量 + 按 App 行（无设备切换）。
struct ControlCenterVolumePanelView: View {
    var body: some View {
        SoundMixerDeckView()
            .padding(ControlCenterChrome.contentInset)
            .frame(width: ControlCenterChrome.panelWidth)
            .frame(minHeight: 180, maxHeight: ControlCenterChrome.estimatedSecondaryDeckPanelHeight)
            .padding(ControlCenterChrome.panelFogBleed)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(L10n.Sound.mixerTitle)
            .onAppear {
                AppLog.debug("ControlCenter", "音量二级面板出现")
            }
    }
}
