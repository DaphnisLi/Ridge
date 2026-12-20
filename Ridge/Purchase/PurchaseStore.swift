import AppKit
import Foundation

/// 买断制授权状态：3 天试用 → 到期锁定 → 一次购买后永久解锁。
///
/// 支付服务商未定：`purchase()` / `restorePurchases()` 是预留接口，不接任何支付 SDK，
/// 也不发起网络请求。首次启动时刻与解锁状态只写本机 `UserDefaults`。
@MainActor
final class PurchaseStore: ObservableObject {
    enum Status: Equatable {
        case trial(remaining: TimeInterval)
        case expired
        case purchased

        var isUnlocked: Bool {
            if case .expired = self { return false }
            return true
        }
    }

    enum Result: Equatable {
        case success
        case notConnected
    }

    static let shared = PurchaseStore()

    /// 试用时长：3 天。
    static let trialDuration: TimeInterval = 3 * 24 * 60 * 60
    /// 一次买断价展示值。设置页、购买弹窗与宣传站同价，勿各自写死。
    static let displayPrice = "US$19.9"

    @Published private(set) var status: Status

    private let defaults: UserDefaults
    private static let firstLaunchKey = "purchase.firstLaunchDate"
    private static let isPurchasedKey = "purchase.isPurchased"
    private let firstLaunchDate: Date
    private var refreshTimer: Timer?
    private var activationObserver: NSObjectProtocol?

    /// 已购买（本机记录）。
    var isPurchased: Bool {
        if case .purchased = status { return true }
        return false
    }

    /// 价格展示值（固定 US$19.9，不随语言改写货币写法）。
    var priceLabel: String { Self.displayPrice }

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let firstLaunch: Date
        if let stored = defaults.object(forKey: Self.firstLaunchKey) as? Date {
            firstLaunch = stored
        } else {
            firstLaunch = Date()
            defaults.set(firstLaunch, forKey: Self.firstLaunchKey)
        }
        firstLaunchDate = firstLaunch
        let initial = Self.makeStatus(
            firstLaunchDate: firstLaunch,
            purchased: defaults.bool(forKey: Self.isPurchasedKey)
        )
        status = initial
        AppLog.warn("Purchase", "授权状态已载入", [
            "status": Self.describe(initial),
            "firstLaunch": Int(firstLaunch.timeIntervalSince1970)
        ])
    }

    /// 功能是否可用。直接按当前时间计算，不受界面刷新间隔影响。
    var isFeatureUnlocked: Bool {
        Self.makeStatus(
            firstLaunchDate: firstLaunchDate,
            purchased: defaults.bool(forKey: Self.isPurchasedKey)
        ).isUnlocked
    }

    /// 试用剩余时长，例如「2 天 3 小时」（按当前语言格式化）。
    var trialRemainingText: String? {
        guard case .trial(let remaining) = status else { return nil }
        let formatter = DateComponentsFormatter()
        formatter.calendar = Calendar.current
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.day, .hour, .minute]
        formatter.maximumUnitCount = 2
        return formatter.string(from: max(60, remaining))
    }

    /// 每 30 秒与 App 回到前台时各刷新一次。
    func startObserving() {
        guard refreshTimer == nil else { return }
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer

        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func refresh() {
        let newStatus = Self.makeStatus(
            firstLaunchDate: firstLaunchDate,
            purchased: defaults.bool(forKey: Self.isPurchasedKey)
        )
        guard newStatus != status else { return }
        AppLog.warn("Purchase", "授权状态变更", [
            "from": Self.describe(status),
            "to": Self.describe(newStatus)
        ])
        status = newStatus
    }

    /// 开发阶段：点击即直接授予资格，写入本机 `purchase.isPurchased` 后刷新状态。
    /// 上线接入支付 SDK 时，在此替换为真实购买流程；成功回调内同样写入该标记。
    func purchase() -> Result {
        defaults.set(true, forKey: Self.isPurchasedKey)
        refresh()
        AppLog.warn("Purchase", "开发模式直接授予已购买", ["status": Self.describe(status)])
        return .success
    }

    /// 开发阶段与购买同效：写入已购买标记。上线后替换为查询真实购买记录。
    func restorePurchases() -> Result {
        defaults.set(true, forKey: Self.isPurchasedKey)
        refresh()
        AppLog.warn("Purchase", "开发模式恢复购买即授予已购买", ["status": Self.describe(status)])
        return .success
    }

    private static func makeStatus(
        firstLaunchDate: Date,
        purchased: Bool,
        now: Date = Date()
    ) -> Status {
        if purchased { return .purchased }
        let remaining = firstLaunchDate.addingTimeInterval(trialDuration).timeIntervalSince(now)
        guard remaining > 0 else { return .expired }
        // 按分钟取整，界面只在分钟变化时刷新；最后一分钟仍显示 1 分钟。
        return .trial(remaining: max(60, floor(remaining / 60) * 60))
    }

    private static func describe(_ status: Status) -> String {
        switch status {
        case .trial(let remaining): "trial(remaining=\(Int(remaining)))"
        case .expired: "expired"
        case .purchased: "purchased"
        }
    }
}
