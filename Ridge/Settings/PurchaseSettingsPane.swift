import SwiftUI

/// 购买与许可：3 天试用 + US$19.9 一次买断。支付接口暂不接入——按钮只提示未接入，不发任何网络请求。
struct PurchaseSettingsPane: View {
    @ObservedObject private var store = PurchaseStore.shared
    @State private var hint: String?
    @State private var showOffer = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                planCard
                benefitsCard
                if let hint, !hint.isEmpty {
                    Text(hint)
                        .font(SettingsChrome.Font.caption)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                }
            }
            .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .sheet(isPresented: $showOffer) {
            PaywallView(mode: .offer)
        }
        .onAppear {
            AppLog.warn("Settings", "购买页已显示", [
                "purchased": store.isPurchased,
                "price": store.priceLabel
            ])
        }
    }

    // MARK: - 方案

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.Purchase.planTitle)
                        .font(SettingsChrome.Font.sectionTitle)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                    Text(store.priceLabel)
                        .font(SettingsChrome.Font.heroMetric)
                        .foregroundStyle(SettingsChrome.onSurface)
                    Text(L10n.Purchase.oneTime)
                        .font(SettingsChrome.Font.body)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                    if let remaining = store.trialRemainingText {
                        Text(L10n.Purchase.trialRemaining(remaining))
                            .font(SettingsChrome.Font.caption)
                            .foregroundStyle(SettingsChrome.onSurfaceVariant)
                    }
                }
                Spacer(minLength: 0)
                statusChip
            }

            SettingsHairline.flush

            HStack(spacing: 12) {
                Button {
                    handle(store.purchase())
                } label: {
                    Text(L10n.Purchase.buyButton)
                        .font(SettingsChrome.Font.rowTitle)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .tint(SettingsChrome.primary)
                .disabled(store.isPurchased)

                Button {
                    handle(store.restorePurchases())
                } label: {
                    Text(L10n.Purchase.restoreButton)
                        .font(SettingsChrome.Font.rowTitle)
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)

                if !store.isPurchased {
                    Button {
                        showOffer = true
                    } label: {
                        Text(L10n.Purchase.viewPlan)
                            .font(SettingsChrome.Font.rowTitle)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                }

                Spacer(minLength: 0)
            }
        }
        .padding(SettingsChrome.Spacing.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: SettingsChrome.Radius.bento, style: .continuous)
                .fill(SettingsChrome.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SettingsChrome.Radius.bento, style: .continuous)
                .strokeBorder(SettingsChrome.cardStroke, lineWidth: SettingsChrome.cardStrokeWidth)
        )
    }

    private var statusChip: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(store.isPurchased ? SettingsChrome.secondary : SettingsChrome.onSurfaceVariant)
                .frame(width: 6, height: 6)
            Text(statusText)
                .font(SettingsChrome.Font.caption)
                .foregroundStyle(SettingsChrome.onSurfaceVariant)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(store.isPurchased ? SettingsChrome.secondaryContainer.opacity(0.55) : SettingsChrome.surfaceContainer)
        )
        .accessibilityLabel("\(L10n.Purchase.statusTitle)：\(statusText)")
    }

    private var statusText: String {
        switch store.status {
        case .trial: return L10n.Purchase.statusTrial
        case .expired: return L10n.Purchase.statusExpired
        case .purchased: return L10n.Purchase.statusPurchased
        }
    }

    // MARK: - 权益

    private var benefitsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.Purchase.benefitsTitle)
                .font(SettingsChrome.Font.caption)
                .foregroundStyle(SettingsChrome.onSurfaceVariant)
                .textCase(.uppercase)
                .padding(.horizontal, 4)

            SettingsCard {
                VStack(spacing: 0) {
                    benefitRow(L10n.Purchase.benefitFeatures)
                    SettingsHairline()
                    benefitRow(L10n.Purchase.benefitUpdates)
                }
            }
        }
    }

    private func benefitRow(_ title: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(SettingsChrome.Font.iconTile)
                .foregroundStyle(SettingsChrome.secondary)
                .frame(width: 32, height: 32)
                .accessibilityHidden(true)
            Text(title)
                .font(SettingsChrome.Font.sectionTitle)
                .foregroundStyle(SettingsChrome.onSurface)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, SettingsChrome.Spacing.cardPadding)
        .padding(.vertical, 12)
    }

    private func handle(_ result: PurchaseStore.Result) {
        switch result {
        case .success:
            hint = nil
        case .notConnected:
            hint = L10n.Purchase.notConnected
        }
    }
}
