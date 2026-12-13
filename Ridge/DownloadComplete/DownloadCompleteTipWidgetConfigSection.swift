import SwiftUI

/// 浏览器下载设置：完成后快速动作。
struct DownloadCompleteTipWidgetConfigSection: View {
    @ObservedObject private var settings = DownloadCompleteSettings.shared
    @ObservedObject private var session = DownloadCompleteSession.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    quickActionsCard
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
            DownloadCompleteSession.shared.start()
            AppLog.info("Download", "配置页已显示", [
                "action": settings.clickAction.rawValue,
                "pending": session.pending?.fileName ?? ""
            ])
        }
    }

    private var quickActionsCard: some View {
        SettingsBentoCard {
            SettingsBentoCardTitle(
                symbol: "bolt.fill",
                tint: SettingsChrome.primary,
                title: L10n.DownloadComplete.quickActionsTitle
            )

            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.DownloadComplete.clickActionTitle)
                        .font(SettingsChrome.Font.rowTitle)
                        .foregroundStyle(SettingsChrome.onSurface)
                    Text(L10n.DownloadComplete.clickActionSubtitle)
                        .font(SettingsChrome.Font.caption)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                SettingsSegmentedControl(
                    items: [
                        SettingsSegmentedControl.Item(
                            id: DownloadCompleteClickAction.openWithDefaultApp.rawValue,
                            title: L10n.DownloadComplete.openDefaultApp,
                            selected: settings.clickAction == .openWithDefaultApp,
                            leadingSymbol: "arrow.up.right.square"
                        ) {
                            settings.clickAction = .openWithDefaultApp
                        },
                        SettingsSegmentedControl.Item(
                            id: DownloadCompleteClickAction.revealInFinder.rawValue,
                            title: L10n.DownloadComplete.revealInFinder,
                            selected: settings.clickAction == .revealInFinder,
                            leadingSymbol: "folder"
                        ) {
                            settings.clickAction = .revealInFinder
                        },
                    ]
                )
                .frame(maxWidth: 320)
            }

        }
    }
}
