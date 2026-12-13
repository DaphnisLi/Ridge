import SwiftUI

/// 网络 / VPN tip 设置：定位授权（SSID）。
struct NetworkLinkTipWidgetConfigSection: View {
    @ObservedObject private var location = NetworkLinkLocationAccess.shared
    @State private var isRequestingLocation = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    locationPermissionCard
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
            NetworkLinkSession.shared.start()
            AppLog.info("NetworkLink", "配置页已显示", [
                "medium": NetworkLinkSession.shared.latest.medium.rawValue,
                "vpn": NetworkLinkSession.shared.latest.vpnActive,
                "location": NetworkLinkLocationAccess.describe(location.status)
            ])
        }
    }

    @ViewBuilder
    private var locationPermissionCard: some View {
        SettingsPermissionCard(
            status: locationPermissionStatus,
            symbol: "location.fill",
            tint: SettingsChrome.primary,
            title: L10n.NetworkLink.locationAccessTitle,
            subtitle: locationPermissionSubtitle,
            requestTitle: L10n.NetworkLink.locationAccessAllow,
            requestSymbol: "wifi",
            action: locationPermissionAction
        )
    }

    private var locationPermissionStatus: SettingsPermissionCard.Status {
        if location.isAuthorized { return .authorized }
        if location.needsRequest {
            return isRequestingLocation ? .busy : .request
        }
        if location.isDeniedOrRestricted { return .openSettings }
        return .openSettings
    }

    private var locationPermissionSubtitle: String {
        if location.isDeniedOrRestricted {
            return L10n.NetworkLink.locationAccessDeniedDesc
        }
        return L10n.NetworkLink.locationAccessDesc
    }

    private var locationPermissionAction: (() -> Void)? {
        if location.isAuthorized { return nil }
        return {
            guard !isRequestingLocation else { return }
            isRequestingLocation = true
            location.requestAccessFromSettings()
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_600_000_000)
                isRequestingLocation = false
            }
        }
    }
}
