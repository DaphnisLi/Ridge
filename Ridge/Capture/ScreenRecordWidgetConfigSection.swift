import SwiftUI

/// 录屏设置：样张预览（快捷键见侧栏「快捷键」）。
struct ScreenRecordWidgetConfigSection: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                previewStage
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

    private var previewStage: some View {
        SettingsIslandStage(
            title: nil,
            options: [
                SettingsIslandStageOption(
                    id: "guide",
                    title: L10n.ScreenRecord.previewStageTitle,
                    badge: L10n.ScreenRecord.previewStageBadge,
                    symbol: "record.circle",
                    tint: SettingsChrome.error,
                    maxIslandWidth: SettingsIslandPreviewWidth.tip,
                    hugsContent: WidgetSamplePreview.tipPreviewHugsContent,
                    outlineStyle: .capsule,
                    minStageHeight: SettingsIslandPreviewWidth.tipStageMinHeight,
                    compactShell: true
                )
            ],
            selection: .constant("guide")
        ) { _ in
            ScreenCaptureTipIslandView(kind: .screenRecord, compact: true)
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
                .frame(minHeight: 34)
        }
    }
}
