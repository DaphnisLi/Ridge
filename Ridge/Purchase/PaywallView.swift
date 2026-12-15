import AppKit
import SwiftUI

/// 购买弹窗：试用期内主动打开可关闭；试用到期后盖在模糊的主界面上，不可关闭。
struct PaywallView: View {
    enum Mode {
        /// 试用期内主动打开，可关闭。
        case offer
        /// 试用到期，不可关闭。
        case expired
    }

    let mode: Mode

    @ObservedObject private var store = PurchaseStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var hint: String?

    private var isExpired: Bool { mode == .expired }

    var body: some View {
        ViewThatFits(in: .vertical) {
            content(compact: false)
            content(compact: true)
        }
        .background(
            RoundedRectangle(cornerRadius: SettingsChrome.Radius.bento, style: .continuous)
                .fill(SettingsChrome.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SettingsChrome.Radius.bento, style: .continuous)
                .strokeBorder(SettingsChrome.cardStroke, lineWidth: SettingsChrome.cardStrokeWidth)
        )
        .shadow(color: .black.opacity(0.18), radius: 30, y: 16)
    }

    /// 常规间距放不下时（文案较长的语言）改用紧凑间距。
    private func content(compact: Bool) -> some View {
        VStack(spacing: compact ? 12 : 18) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: compact ? 44 : 64, height: compact ? 44 : 64)

            VStack(spacing: 8) {
                Text(isExpired ? L10n.Purchase.statusExpired : L10n.Purchase.oneTime)
                    .font(SettingsChrome.Font.pageTitle)
                    .foregroundStyle(SettingsChrome.onSurface)
                Text(subtitle)
                    .font(SettingsChrome.Font.body)
                    .foregroundStyle(SettingsChrome.onSurfaceVariant)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            planCard

            VStack(spacing: 10) {
                Button {
                    handle(store.purchase())
                } label: {
                    Text(L10n.Purchase.paywallBuy(store.priceLabel))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(SettingsChrome.primary)

                HStack(spacing: 18) {
                    Button(L10n.Purchase.restoreButton) {
                        handle(store.restorePurchases())
                    }
                    if !isExpired {
                        Button(L10n.Purchase.paywallLater) {
                            dismiss()
                        }
                    }
                }
                .buttonStyle(.borderless)
            }

            if let hint {
                Label(hint, systemImage: "info.circle")
                    .font(SettingsChrome.Font.caption)
                    .foregroundStyle(SettingsChrome.onSurfaceVariant)
            }

            legalFootnote
        }
        .padding(compact ? 22 : 30)
        .frame(width: 460)
    }

    private var subtitle: String {
        switch store.status {
        case .trial:
            return L10n.Purchase.paywallTrialSubtitle(store.trialRemainingText ?? "")
        case .expired:
            return L10n.Purchase.paywallExpiredSubtitle
        case .purchased:
            return L10n.Purchase.paywallPurchasedSubtitle
        }
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(store.priceLabel)
                    .font(SettingsChrome.Font.heroMetric)
                    .foregroundStyle(SettingsChrome.onSurface)
                Text(L10n.Purchase.oneTime)
                    .font(SettingsChrome.Font.body)
                    .foregroundStyle(SettingsChrome.onSurfaceVariant)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                benefit(L10n.Purchase.benefitFeatures)
                benefit(L10n.Purchase.benefitUpdates)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SettingsChrome.Spacing.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: SettingsChrome.Radius.card, style: .continuous)
                .fill(SettingsChrome.surfaceContainerLow)
        )
    }

    private func benefit(_ text: String) -> some View {
        Label {
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(SettingsChrome.secondary)
        }
        .font(SettingsChrome.Font.rowTitle)
        .foregroundStyle(SettingsChrome.onSurface)
    }

    private var legalFootnote: some View {
        HStack(spacing: 2) {
            Text(L10n.Purchase.paywallLegalPrefix)
            Button(L10n.Purchase.paywallLegalTerms) {
                LegalDocumentOpener.open(.terms)
            }
            Text(L10n.Purchase.paywallLegalAnd)
            Button(L10n.Purchase.paywallLegalPrivacy) {
                LegalDocumentOpener.open(.privacy)
            }
        }
        .font(SettingsChrome.Font.caption)
        .foregroundStyle(SettingsChrome.onSurfaceVariant)
        .buttonStyle(.link)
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
