import SwiftUI

/// 屏底弹层：宽=屏宽，高约 200；左上/右上圆角；右上角设置钮深链配置页（PRODUCT §6.1）。
struct ControlCenterBottomSheetRoot: View {
    let sheet: ControlCenterActions.BottomSheet
    var onClose: () -> Void

    private var sheetShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: ControlCenterChrome.bottomSheetTopCornerRadius,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: ControlCenterChrome.bottomSheetTopCornerRadius,
            style: .continuous
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Spacer(minLength: 0)
                Button(action: openSettings) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.Common.settings)
                .help(L10n.Common.settings)

                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.Common.close)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Divider().opacity(0.25)

            Group {
                switch sheet {
                case .shelf:
                    ShelfClipboardDeckView()
                case .stocks:
                    StockIslandView(
                        session: StockSession.shared,
                        settings: StockSettings.shared
                    )
                case .volume:
                    SoundMixerDeckView()
                case .projects:
                    ProjectReleaseDeckView()
                case .worldClock:
                    WorldClockIslandView(
                        session: WorldClockSession.shared,
                        settings: WorldClockSettings.shared
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
        .background {
            sheetShape
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.2), radius: 16, y: -4)
        }
        .clipShape(sheetShape)
        .onAppear {
            AppLog.debug("ControlCenter", "底栏内容出现", ["sheet": sheet.rawValue])
            switch sheet {
            case .shelf:
                break
            case .stocks:
                StockSession.shared.start()
            case .volume:
                SoundSession.shared.start()
            case .projects:
                ProjectReleaseSession.shared.start()
            case .worldClock:
                WorldClockSession.shared.start()
            }
        }
    }

    private var title: String {
        switch sheet {
        case .shelf: return L10n.ControlCenter.shelf
        case .stocks: return L10n.ControlCenter.stocks
        case .volume: return L10n.ControlCenter.volume
        case .projects: return L10n.ControlCenter.projects
        case .worldClock: return L10n.ControlCenter.worldClockSection
        }
    }

    private var settingsWidgetID: WidgetID {
        switch sheet {
        case .shelf:
            return ControlDeckSettings.pageIDPrefix + ".shelf"
        case .stocks:
            return "builtin.stocks"
        case .volume:
            return ControlDeckSettings.pageIDPrefix + ".volume"
        case .projects:
            return ControlDeckSettings.pageIDPrefix + ".projects"
        case .worldClock:
            return "builtin.worldClock"
        }
    }

    private func openSettings() {
        AppLog.info("ControlCenter", "底栏打开设置", ["sheet": sheet.rawValue, "id": settingsWidgetID])
        onClose()
        SettingsNavigator.shared.openWidgetPreview(settingsWidgetID)
    }
}
