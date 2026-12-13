import SwiftUI

/// 外设提示设置：低电 / 满电 / 接入三档。
struct PeripheralTipWidgetConfigSection: View {
    @ObservedObject private var settings = BatterySettings.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    BatteryAlertOptionsCard()
                }
                .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
                .padding(.top, 16)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)

            SettingsRestoreDefaultsFooter {
                settings.restoreTipDefaults()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SettingsChrome.pageBackground)
        .onAppear {
            BatterySession.shared.start()
            AppLog.info("PeripheralTip", "配置页已显示", [
                "low": settings.lowAlertEnabled,
                "full": settings.fullChargeAlertEnabled,
                "connect": settings.connectAlertEnabled,
                "threshold": settings.lowThresholdPercent
            ])
        }
    }
}
