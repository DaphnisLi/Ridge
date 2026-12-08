import SwiftUI

/// 屏底弹层：宽=屏宽，高约 200（PRODUCT §6.1）。
struct ControlCenterBottomSheetRoot: View {
    let sheet: ControlCenterActions.BottomSheet
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.2), radius: 16, y: -4)
        }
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
}
