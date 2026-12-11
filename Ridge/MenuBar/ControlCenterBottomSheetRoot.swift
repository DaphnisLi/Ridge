import SwiftUI

/// 屏底弹层内容：玻璃由 AppKit 铺满窗底；本视图只排坞上内容（PRODUCT §6.1）。
struct ControlCenterBottomSheetRoot: View {
    let sheet: ControlCenterActions.BottomSheet
    var contentBottomInset: CGFloat
    var contentHeight: CGFloat = ControlCenterChrome.bottomSheetHeight
    var onClose: () -> Void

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
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
        .frame(height: contentHeight)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // 玻璃在 AppKit 根视图；此处透明以免叠两层。
        .background(Color.clear)
        .preferredColorScheme(.dark)
        .onAppear {
            AppLog.debug("ControlCenter", "底栏内容出现", [
                "sheet": sheet.rawValue,
                "contentBottomInset": Int(contentBottomInset),
                "contentHeight": Int(contentHeight)
            ])
            switch sheet {
            case .shelf:
                break
            case .stocks:
                StockSession.shared.start()
            case .volume:
                SoundSession.shared.start()
            case .projects:
                ProjectReleaseSession.shared.start()
            }
        }
    }

    private var title: String {
        switch sheet {
        case .shelf: return L10n.ControlCenter.shelf
        case .stocks: return L10n.ControlCenter.stocks
        case .volume: return L10n.ControlCenter.volume
        case .projects: return L10n.ControlCenter.projects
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
        }
    }

    private func openSettings() {
        AppLog.info("ControlCenter", "底栏打开设置", ["sheet": sheet.rawValue, "id": settingsWidgetID])
        onClose()
        SettingsNavigator.shared.openWidgetPreview(settingsWidgetID)
    }
}
