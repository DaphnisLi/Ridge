import SwiftUI

/// 侧栏「快捷键」：全局热键统一录制（PRODUCT §7）。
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

                    captureCard
                    downloadCard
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

    private var captureCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 0) {
                Text(L10n.Settings.hotkeysCaptureSection)
                    .font(SettingsChrome.Font.cardTitle)
                    .foregroundStyle(SettingsChrome.onSurface)
                    .padding(.horizontal, SettingsChrome.Spacing.cardPadding)
                    .padding(.top, SettingsChrome.Spacing.cardPadding)
                    .padding(.bottom, 8)

                SettingsFormRows {
                    recorder(
                        chord: $colorPick.hotKey,
                        owner: .colorPick,
                        title: L10n.ColorPick.hotKeyTitle,
                        subtitle: L10n.ColorPick.hotKeySubtitle
                    )
                    SettingsHairline()
                    recorder(
                        chord: $ocrSelect.hotKey,
                        owner: .ocrSelect,
                        title: L10n.OCRSelect.hotKeyTitle,
                        subtitle: L10n.OCRSelect.hotKeySubtitle
                    )
                    SettingsHairline()
                    recorder(
                        chord: $screenCapture.screenshotHotKey,
                        owner: .screenshot,
                        title: L10n.Screenshot.shortHotKeyTitle,
                        subtitle: L10n.Screenshot.shortHotKeySubtitle
                    )
                    SettingsHairline()
                    recorder(
                        chord: $screenCapture.longScreenshotHotKey,
                        owner: .screenshotLong,
                        title: L10n.Screenshot.longHotKeyTitle,
                        subtitle: L10n.Screenshot.longHotKeySubtitle
                    )
                    SettingsHairline()
                    recorder(
                        chord: $screenCapture.screenRecordHotKey,
                        owner: .screenRecord,
                        title: L10n.ScreenRecord.hotKeyTitle,
                        subtitle: L10n.ScreenRecord.hotKeySubtitle
                    )
                }
            }
        }
    }

    private var downloadCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 0) {
                Text(L10n.Settings.hotkeysDownloadSection)
                    .font(SettingsChrome.Font.cardTitle)
                    .foregroundStyle(SettingsChrome.onSurface)
                    .padding(.horizontal, SettingsChrome.Spacing.cardPadding)
                    .padding(.top, SettingsChrome.Spacing.cardPadding)
                    .padding(.bottom, 4)

                SettingsSwitchRow(
                    title: L10n.DownloadComplete.shortcutTitle,
                    subtitle: L10n.DownloadComplete.shortcutSubtitle,
                    isOn: $downloadComplete.keyboardShortcutEnabled
                )

                SettingsHairline.flush
                    .padding(.horizontal, SettingsChrome.Spacing.cardPadding)

                SettingsHotKeyRecorder(
                    chord: $downloadComplete.hotKey,
                    owner: .downloadComplete,
                    title: L10n.DownloadComplete.shortcutChordTitle,
                    subtitle: L10n.DownloadComplete.shortcutChordSubtitle
                )
                .padding(.horizontal, SettingsChrome.Spacing.cardPadding)
                .padding(.vertical, 8)
                .disabled(!downloadComplete.keyboardShortcutEnabled)
                .opacity(downloadComplete.keyboardShortcutEnabled ? 1 : 0.45)
            }
        }
    }

    @ViewBuilder
    private func recorder(
        chord: Binding<HotKeyChord>,
        owner: HotKeyOwnerID,
        title: String,
        subtitle: String
    ) -> some View {
        SettingsHotKeyRecorder(
            chord: chord,
            owner: owner,
            title: title,
            subtitle: subtitle
        )
        .padding(.horizontal, SettingsChrome.Spacing.cardPadding)
        .padding(.vertical, 8)
    }

    private func restoreAllDefaults() {
        // 只复位热键与下载快捷键开关，不碰各 tip 页其它选项。
        colorPick.hotKey = .colorPickDefault
        ocrSelect.hotKey = .ocrSelectDefault
        screenCapture.restoreDefaults()
        downloadComplete.keyboardShortcutEnabled = true
        downloadComplete.hotKey = .downloadCompleteDefault
        AppLog.info("Settings", "快捷键已恢复默认")
    }
}
