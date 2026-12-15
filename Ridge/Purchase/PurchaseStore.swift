import Foundation

/// 购买与许可（本机记录，仅壳子）。
///
/// 支付接口暂不接入：`purchase()` / `restore()` 一律返回 `.notConnected`，不发起任何网络请求，
/// 也**不**据此门控任何功能。接入时只需替换这两个入口的实现，设置页 UI 不变。
@MainActor
final class PurchaseStore: ObservableObject {
    static let shared = PurchaseStore()

    /// 一次买断价（美元）。设置页与宣传站同价，勿各自写死。
    static let priceUSD = Decimal(string: "19.9") ?? 19.9

    enum Result: Equatable {
        case success
        case notConnected
    }

    private let defaults: UserDefaults
    private static let isPurchasedKey = "purchase.isPurchased"

    /// 已购买（本机记录）。
    @Published private(set) var isPurchased: Bool

    /// 按当前语言格式化的价格（如 `US$19.9` / `$19.9` / `19,9 $US`）。
    var priceLabel: String {
        Self.priceUSD.formatted(.currency(code: "USD").precision(.fractionLength(1)))
    }

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isPurchased = defaults.bool(forKey: Self.isPurchasedKey)
    }

    func purchase() -> Result {
        AppLog.info("Purchase", "购买请求", ["result": "notConnected"])
        return .notConnected
    }

    func restore() -> Result {
        AppLog.info("Purchase", "恢复购买请求", ["result": "notConnected"])
        return .notConnected
    }
}
