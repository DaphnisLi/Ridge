import AppKit
import Foundation

/// 界面语言。默认跟随系统；手动选择写入本 App 的 `AppleLanguages`，重启后生效。
enum AppLanguage: String, CaseIterable, Identifiable, Hashable {
    case system = ""
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case en
    case ja
    case ko
    case de
    case fr
    case es
    case ptBR = "pt-BR"
    case ru
    case it

    var id: String { rawValue }

    /// 语言自身的名称（母语写法，不进 L10n）。
    var nativeName: String {
        switch self {
        case .system: return ""
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .en: return "English"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .de: return "Deutsch"
        case .fr: return "Français"
        case .es: return "Español"
        case .ptBR: return "Português (Brasil)"
        case .ru: return "Русский"
        case .it: return "Italiano"
        }
    }
}

/// 界面语言选择与重启。
@MainActor
final class AppLanguageStore: ObservableObject {
    static let shared = AppLanguageStore()

    private let defaults: UserDefaults
    private static let overrideKey = "app.language.override"
    private static let appleLanguagesKey = "AppleLanguages"

    @Published private(set) var selection: AppLanguage
    /// 已改但尚未重启。
    @Published private(set) var needsRestart = false
    /// 本进程实际生效的本地化（启动时解析）。
    let activeLocalization: String

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        selection = AppLanguage(rawValue: defaults.string(forKey: Self.overrideKey) ?? "") ?? .system
        activeLocalization = Bundle.main.preferredLocalizations.first ?? "zh-Hans"
        AppLog.info("Localization", "界面语言已解析", [
            "override": selection.rawValue.isEmpty ? "system" : selection.rawValue,
            "preferred": activeLocalization,
            "locale": Locale.current.identifier,
            "sample": L10n.General.languageTitle
        ])
    }

    func select(_ language: AppLanguage) {
        guard language != selection else { return }
        selection = language
        if language == .system {
            defaults.removeObject(forKey: Self.overrideKey)
            defaults.removeObject(forKey: Self.appleLanguagesKey)
        } else {
            defaults.set(language.rawValue, forKey: Self.overrideKey)
            defaults.set([language.rawValue], forKey: Self.appleLanguagesKey)
        }
        needsRestart = true
        AppLog.info("Localization", "界面语言已改，重启后生效", [
            "language": language.rawValue.isEmpty ? "system" : language.rawValue
        ])
    }

    /// 立即重启：先拉起新实例，成功后本进程退出。
    func relaunch() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        let url = Bundle.main.bundleURL
        AppLog.info("Localization", "重启 Ridge", ["path": url.path])
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
            if let error {
                AppLog.warn("Localization", "重启失败", ["error": error.localizedDescription])
                return
            }
            Task { @MainActor in NSApp.terminate(nil) }
        }
    }
}
