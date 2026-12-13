import AppKit
import SwiftUI

/// 系统 Focus tip 设置：完全磁盘访问。
struct SystemFocusTipWidgetConfigSection: View {
    @ObservedObject private var session = SystemFocusSession.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    diskAccessCard
                }
                .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
                .padding(.top, 16)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SettingsChrome.pageBackground)
        .onAppear {
            SystemFocusSession.shared.start()
            SystemFocusSession.shared.recheckAccess(reason: "configAppear")
            AppLog.info("SystemFocus", "配置页已显示", [
                "canRead": session.canReadStore,
                "active": session.latest.isActive,
                "mode": session.latest.mode?.name ?? ""
            ])
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            SystemFocusSession.shared.recheckAccess(reason: "appActive")
        }
    }

    @ViewBuilder
    private var diskAccessCard: some View {
        SettingsPermissionCard(
            status: session.canReadStore ? .authorized : .openSettings,
            symbol: "internaldrive",
            tint: SettingsChrome.primary,
            title: L10n.SystemFocus.diskAccessTitle,
            subtitle: session.canReadStore
                ? L10n.SystemFocus.diskAccessGrantedDesc
                : L10n.SystemFocus.diskAccessDesc,
            requestTitle: L10n.SystemFocus.diskAccessAllow,
            requestSymbol: "arrow.up.forward.app",
            action: session.canReadStore ? nil : {
                AppLog.warn("SystemFocus", "设置页打开完全磁盘访问")
                SystemPrivacyOpener.open(anchor: "Privacy_AllFiles")
            }
        )
    }
}
