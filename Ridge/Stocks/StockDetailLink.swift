import AppKit
import Foundation

/// 屏底行情卡 → 权威详情页（Yahoo Finance，与主行情源一致）。
enum StockDetailLink {
    /// `https://finance.yahoo.com/quote/<symbol>`；空代码返回 `nil`。
    static func quoteURL(symbol: String) -> URL? {
        let trimmed = symbol.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/")
        let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: allowed) ?? trimmed
        return URL(string: "https://finance.yahoo.com/quote/\(encoded)")
    }

    /// 关控制中心 / 二级面板后打开浏览器详情。
    @MainActor
    static func openQuote(symbol: String, reason: String) {
        guard let url = quoteURL(symbol: symbol) else {
            AppLog.warn("Stocks", "无法构造详情 URL", ["symbol": symbol, "reason": reason])
            return
        }
        ControlCenterPanelController.shared.dismiss(reason: reason)
        let ok = NSWorkspace.shared.open(url)
        AppLog.info("Stocks", "打开行情详情页", [
            "symbol": symbol,
            "ok": ok ? 1 : 0,
            "reason": reason
        ])
    }
}
