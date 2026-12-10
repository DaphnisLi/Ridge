import SwiftUI

/// 框选文字提取设置：样张预览 + 剪贴板等（快捷键见侧栏「快捷键」）。
struct OCRSelectWidgetConfigSection: View {
    @ObservedObject private var settings = OCRSelectSettings.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    previewStage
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

    private var previewStage: some View {
        SettingsIslandStage(
            title: nil,
            options: [
                SettingsIslandStageOption(
                    id: "guide",
                    title: L10n.OCRSelect.previewStageTitle,
                    badge: L10n.OCRSelect.previewStageBadge,
                    symbol: "text.viewfinder",
                    tint: SettingsChrome.primary,
                    maxIslandWidth: SettingsIslandPreviewWidth.tip,
                    hugsContent: WidgetSamplePreview.tipPreviewHugsContent,
                    outlineStyle: .capsule,
                    minStageHeight: SettingsIslandPreviewWidth.tipStageMinHeight,
                    compactShell: true
                )
            ],
            selection: .constant("guide")
        ) { _ in
            OCRSelectTipIslandView(compact: true)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: 34)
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
