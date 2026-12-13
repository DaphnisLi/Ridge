import SwiftUI

/// 取色设置：自动复制十六进制（快捷键见侧栏「快捷键」）。
struct ColorPickWidgetConfigSection: View {
    @ObservedObject private var settings = ColorPickSettings.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    optionsCard
                }
                .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
                .padding(.top, 16)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)

            SettingsRestoreDefaultsFooter {
                settings.restoreDefaults()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SettingsChrome.pageBackground)
        .onAppear {
            AppLog.warn("ColorPick", "配置页已显示", [
                "saveToHistory": settings.saveToHistory
            ])
        }
    }

    private var optionsCard: some View {
        SettingsCard {
            SettingsSwitchRow(
                title: L10n.ColorPick.saveToHistoryTitle,
                subtitle: L10n.ColorPick.saveToHistorySubtitle,
                isOn: $settings.saveToHistory
            )
        }
    }
}
