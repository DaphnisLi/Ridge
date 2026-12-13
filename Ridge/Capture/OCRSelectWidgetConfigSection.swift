import SwiftUI

/// 框选文字提取设置：剪贴板等（快捷键见侧栏「快捷键」）。
struct OCRSelectWidgetConfigSection: View {
    @ObservedObject private var settings = OCRSelectSettings.shared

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
            AppLog.warn("OCRSelect", "配置页已显示", [
                "saveToHistory": settings.saveToHistory
            ])
        }
    }

    private var optionsCard: some View {
        SettingsCard {
            SettingsSwitchRow(
                title: L10n.OCRSelect.saveToHistoryTitle,
                subtitle: L10n.OCRSelect.saveToHistorySubtitle,
                isOn: $settings.saveToHistory
            )
        }
    }
}
