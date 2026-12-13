import SwiftUI

/// 录屏设置简介（快捷键见侧栏「快捷键」）。
struct ScreenRecordWidgetConfigSection: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                SettingsCard {
                    Text(L10n.ScreenRecord.widgetSummary)
                        .font(SettingsChrome.Font.body)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(SettingsChrome.Spacing.cardPadding)
                }
            }
            .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
            .padding(.top, 16)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SettingsChrome.pageBackground)
        .onAppear {
            AppLog.warn("ScreenCapture", "录屏配置页已显示")
        }
    }
}
