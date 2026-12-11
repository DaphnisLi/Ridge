import SwiftUI

/// 侧栏贴底「快捷键」（通用下方）：全局热键统一录制（PRODUCT §7）。
struct HotkeysSettingsPane: View {
    @ObservedObject private var colorPick = ColorPickSettings.shared
    @ObservedObject private var ocrSelect = OCRSelectSettings.shared
    @ObservedObject private var screenCapture = ScreenCaptureSettings.shared
    @ObservedObject private var downloadComplete = DownloadCompleteSettings.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    Text(L10n.Settings.hotkeysPageSubtitle)
                        .font(SettingsChrome.Font.body)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)

                    hotkeysCard
                }
                .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
                .padding(.top, SettingsChrome.Spacing.pageHorizontal)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)

            SettingsRestoreDefaultsFooter {
                restoreAllDefaults()
            }
        }
        .background(SettingsChrome.pageBackground)
        .onAppear {
            CaptureHotKeyCoordinator.shared.start()
            // 页内已无「快捷键直达」开关：保证完成态热键可用。
            if !downloadComplete.keyboardShortcutEnabled {
                downloadComplete.keyboardShortcutEnabled = true
            }
            AppLog.info("Settings", "快捷键页已显示", [
                "color": colorPick.hotKey.displayString,
                "ocr": ocrSelect.hotKey.displayString,
                "shot": screenCapture.screenshotHotKey.displayString,
                "long": screenCapture.longScreenshotHotKey.displayString,
                "record": screenCapture.screenRecordHotKey.displayString,
                "download": downloadComplete.hotKey.displayString
            ])
        }
    }

    private var hotkeysCard: some View {
        SettingsCard {
            SettingsFormRows {
                recorder(
                    chord: $colorPick.hotKey,
                    owner: .colorPick,
                    title: L10n.ColorPick.hotKeyTitle
                )
                SettingsHairline()
                recorder(
                    chord: $ocrSelect.hotKey,
                    owner: .ocrSelect,
                    title: L10n.OCRSelect.hotKeyTitle
                )
                SettingsHairline()
                recorder(
                    chord: $screenCapture.screenshotHotKey,
                    owner: .screenshot,
                    title: L10n.Screenshot.shortHotKeyTitle
                )
                SettingsHairline()
                recorder(
                    chord: $screenCapture.longScreenshotHotKey,
                    owner: .screenshotLong,
                    title: L10n.Screenshot.longHotKeyTitle
                )
                SettingsHairline()
                recorder(
                    chord: $screenCapture.screenRecordHotKey,
                    owner: .screenRecord,
                    title: L10n.ScreenRecord.hotKeyTitle
                )
                SettingsHairline()
                recorder(
                    chord: $downloadComplete.hotKey,
                    owner: .downloadComplete,
                    title: L10n.DownloadComplete.hotKeyTitle
                )
            }
        }
    }

    @ViewBuilder
    private func recorder(
        chord: Binding<HotKeyChord>,
        owner: HotKeyOwnerID,
        title: String
    ) -> some View {
        SettingsHotKeyRecorder(
            chord: chord,
            owner: owner,
            title: title
        )
        .padding(.horizontal, SettingsChrome.Spacing.cardPadding)
        .padding(.vertical, 8)
    }

    private func restoreAllDefaults() {
        // 只复位热键，不碰各 tip 页其它选项。
        colorPick.hotKey = .colorPickDefault
        ocrSelect.hotKey = .ocrSelectDefault
        screenCapture.restoreDefaults()
        downloadComplete.keyboardShortcutEnabled = true
        downloadComplete.hotKey = .downloadCompleteDefault
        AppLog.info("Settings", "快捷键已恢复默认")
    }
}
