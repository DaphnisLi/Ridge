import AppKit
import SwiftUI

/// 剪贴板模块配置（无岛预览；入口在控制中心底栏）。磁吸仅隔空传送。
struct ShelfWidgetConfigSection: View {
    @ObservedObject private var shelfSettings = ShelfSettings.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    SettingsCard {
                        SettingsSwitchRow(
                            title: L10n.Shelf.magneticDropToggle,
                            subtitle: L10n.Shelf.magneticDropToggleSubtitle,
                            isOn: $shelfSettings.magneticDropCaptureEnabled
                        )
                    }
                }
                .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
                .padding(.top, 16)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)

            SettingsRestoreDefaultsFooter {
                shelfSettings.restoreMagneticDropDefaults()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SettingsChrome.pageBackground)
        .onAppear {
            AppLog.debug("ControlDeck", "剪贴板配置页已显示", [
                "magneticDrop": shelfSettings.magneticDropCaptureEnabled
            ])
        }
    }
}

/// 混音台模块配置（无岛预览；入口在控制中心底栏）。
struct VolumeWidgetConfigSection: View {
    @ObservedObject private var soundSettings = SoundSettings.shared
    @ObservedObject private var sound = SoundSession.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    // 未授权置顶；已授权整卡不展示。
                    SettingsPermissionCard(
                        status: sound.tapAvailability == .needsScreenCapture ? .request : .authorized,
                        symbol: "rectangle.dashed.badge.record",
                        tint: SettingsChrome.primary,
                        title: L10n.Sound.screenCaptureAccess,
                        subtitle: L10n.Sound.screenCaptureAccessDesc,
                        requestTitle: L10n.Sound.screenCaptureAllow,
                        requestSymbol: "rectangle.dashed.badge.record",
                        action: { sound.requestScreenCaptureAccess() }
                    )
                    SettingsCard {
                        SettingsSwitchRow(
                            title: L10n.Sound.rememberVolumes,
                            subtitle: L10n.Sound.rememberVolumesSubtitle,
                            isOn: $soundSettings.rememberVolumes
                        )
                    }
                }
                .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
                .padding(.top, 16)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)

            SettingsRestoreDefaultsFooter {
                soundSettings.restoreDefaults()
                sound.resetAppVolumes()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SettingsChrome.pageBackground)
        .onAppear {
            sound.start()
            AppLog.debug("ControlDeck", "混音台配置页已显示")
        }
    }
}

