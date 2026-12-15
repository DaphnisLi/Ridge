import Foundation

/// 播放源准入：只认音乐 App，**浏览器播放一律不认**（PRODUCT §5.2）。
///
/// MediaRemote 对同一浏览器会推多种 bundle id（正式版 / Beta / Dev / Canary / Technology Preview，
/// 乃至 WebKit 内容进程），单条 id 硬判必漏；故用「精确 id 表 + 标识/名称关键字」双保险。
enum MediaPlaybackSourcePolicy {
    /// 已知浏览器 bundle id（小写比较）。
    private static let browserBundleIDs: Set<String> = [
        // Safari
        "com.apple.safari",
        "com.apple.safaritechnologypreview",
        "com.apple.webkit.webcontent",
        "com.apple.webkit.networking",
        "com.apple.webkit.gpu",
        "com.apple.safari.webcontent",
        // Chrome
        "com.google.chrome",
        "com.google.chrome.beta",
        "com.google.chrome.dev",
        "com.google.chrome.canary",
        "com.google.chrome.helper",
        // Edge
        "com.microsoft.edgemac",
        "com.microsoft.edgemac.beta",
        "com.microsoft.edgemac.dev",
        "com.microsoft.edgemac.canary",
        // Firefox
        "org.mozilla.firefox",
        "org.mozilla.firefoxdeveloperedition",
        "org.mozilla.nightly",
        // 其它 Chromium 系 / 独立内核
        "com.brave.browser",
        "com.brave.browser.beta",
        "com.brave.browser.nightly",
        "company.thebrowser.arc",
        "company.thebrowser.browser",
        "com.operasoftware.opera",
        "com.operasoftware.operanext",
        "com.operasoftware.operadeveloper",
        "com.vivaldi.vivaldi",
        "org.chromium.chromium",
        "ru.yandex.desktop.yandex-browser",
        "com.duckduckgo.macos.browser",
        "com.kagi.kagimacos",
        "com.maxthon.mac",
        // 国内常见（QQ 浏览器真实 id 为 qqbrowserappmac）
        "com.tencent.qqbrowserappmac",
        "com.tencent.qqbrowser",
        "com.qihoo.360browser",
        "com.qihoo.360se",
        "com.360.browser",
        "com.sogou.sogoumac",
        "com.sogou.desktop"
    ]

    /// 标识 / 应用名分词后命中即判浏览器（子串匹配，覆盖 Beta / Dev / Helper 等变体）。
    private static let browserKeywords: [String] = [
        "browser", "浏览器",
        "safari", "chrome", "chromium", "firefox", "webkit",
        "edgemac", "opera", "vivaldi", "brave", "yandex",
        "duckduckgo", "maxthon", "kagimacos", "qqbrowser", "360browser"
    ]

    /// 该播放源是否为浏览器（bundle id 或应用名任一命中即算）。
    static func isBrowser(bundleIdentifier: String?, applicationName: String? = nil) -> Bool {
        if let id = bundleIdentifier?.lowercased(), !id.isEmpty {
            if browserBundleIDs.contains(id) { return true }
            if matchesBrowserKeyword(id) { return true }
        }
        if let name = applicationName?.lowercased(), !name.isEmpty {
            if matchesBrowserKeyword(name) { return true }
        }
        return false
    }

    private static func matchesBrowserKeyword(_ raw: String) -> Bool {
        // 按非字母数字（含中文）切词，逐词做子串匹配，避免「arc」这类短词误伤整串。
        let tokens = raw.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        for token in tokens {
            for keyword in browserKeywords where token.contains(keyword) {
                return true
            }
        }
        // 中文「浏览器」不按拉丁切词，直接整串兜底。
        return raw.contains("浏览器")
    }
}
