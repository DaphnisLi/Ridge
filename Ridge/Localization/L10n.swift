import Foundation

/// 用户可见文案入口。新增语言时只补 `Localizable.xcstrings` / `InfoPlist.xcstrings`，勿在业务里硬编码中文。
///
/// 用法：`Text(L10n.Settings.island)`、`Button(L10n.Common.restoreDefaults) { … }`
/// 带参数：`L10n.Meeting.leadBadge(10)`
enum L10n {
    // MARK: - Common

    enum Common {
        static var restoreDefaults: String { tr("common.restore_defaults", "恢复默认设置") }
        static var add: String { tr("common.add", "添加") }
        static var delete: String { tr("common.delete", "删除") }
        static var preview: String { tr("common.preview", "预览") }
        static var settings: String { tr("common.settings", "设置") }
        static var quitApp: String { tr("common.quit_app", "退出") }
        static var close: String { tr("common.close", "关闭") }
        static var openSystemSettings: String { tr("common.open_system_settings", "打开系统设置") }
        static var requesting: String { tr("common.requesting", "请求中…") }
        static var comingSoon: String { tr("common.coming_soon", "即将推出") }
        static var authorize: String { tr("common.authorize", "授权") }
        static var authorized: String { tr("common.authorized", "已授权") }
        static var minuteUnit: String { tr("common.minute_unit", "分") }
        static var about: String { tr("common.about", "Ridge") }
        static var checkForUpdates: String { tr("common.check_for_updates", "检查更新") }
        static var sendFeedback: String { tr("common.send_feedback", "发送反馈") }
    }

    // MARK: - Settings shell

    enum Settings {
        static var island: String { tr("settings.section.island", "灵动岛") }
        static var controlDeck: String { tr("settings.section.control_deck", "控制台") }
        static var widgets: String { tr("settings.section.widgets", "小组件") }
        static var hotkeys: String { tr("settings.section.hotkeys", "快捷键") }
        static var hotkeysPageSubtitle: String {
            tr(
                "settings.hotkeys.page_subtitle",
                "全局热键；冲突组合无法保存。须含 ⌘ / ⌥ / ⌃ / ⇧ 之一。"
            )
        }
        static var hotkeysCaptureSection: String {
            tr("settings.hotkeys.capture_section", "取色与截屏")
        }
        static var hotkeysDownloadSection: String {
            tr("settings.hotkeys.download_section", "浏览器下载")
        }
        static var resourceMonitor: String { tr("settings.section.resource_monitor", "RAM 监控与进程树") }
        static var focusInsights: String { tr("settings.section.focus_insights", "专注与击键") }
        static var general: String { tr("settings.section.general", "通用设置") }
        static var about: String { tr("settings.section.about", "关于与支持") }
        static var sidebarFeatures: String { tr("settings.sidebar.features", "功能") }
        static var sidebarPreferences: String { tr("settings.sidebar.preferences", "设置") }

        static var islandPageTitle: String { tr("settings.island.page_title", "灵动岛设置") }
        static var islandPageSubtitle: String {
            tr(
                "settings.island.page_subtitle",
                "紧凑模块化布局，精细调控色彩、物理几何形变与触觉反馈"
            )
        }
        static var presetTheme: String { tr("settings.island.preset_theme", "预设主题外观") }
        static var themeCountBadge: String { tr("settings.island.theme_count_badge", "5 款精美预设") }
        static var themeClickHint: String { tr("settings.island.theme_click_hint", "点击即刻无缝换肤") }
        static var themeInUse: String { tr("settings.island.theme_in_use", "使用中") }
        static var geometryTitle: String {
            tr("settings.island.geometry_title", "下圆角物理曲率微调")
        }
        static var geometrySubtitle: String {
            tr(
                "settings.island.geometry_subtitle",
                "专为 MacBook 顶部刘海贴合设计，顶部平直贴边，底部双圆角曲率精细调校"
            )
        }
        static var curvatureLabel: String { tr("settings.island.curvature_label", "当前曲率:") }
        static func curvatureBadgeNamed(_ name: String, _ pts: Int) -> String {
            String(format: tr("settings.island.curvature_badge_named_format", "%@ %d pt"), name, pts)
        }
        static func curvatureBadgeCustom(_ pts: Int) -> String {
            String(format: tr("settings.island.curvature_badge_custom_format", "自定义 %d pt"), pts)
        }
        static var geometryPreview: String {
            tr("settings.island.geometry_preview", "下圆角动态形态预览")
        }
        static var geometryPreviewHint: String {
            tr("settings.island.geometry_preview_hint", "顶部平直贴顶 · 双下圆角实时联动")
        }
        static var cornerPresetFlat: String { tr("settings.island.corner_preset_flat", "平角") }
        static var cornerPresetClassic: String { tr("settings.island.corner_preset_classic", "经典") }
        static var cornerPresetDefault: String { tr("settings.island.corner_preset_default", "默认") }
        static var cornerPresetRound: String { tr("settings.island.corner_preset_round", "圆润") }
        static var presetCustom: String { tr("settings.island.preset_custom", "自定义") }
        static var bottomCorner: String { tr("settings.island.bottom_corner", "下圆角曲率半径") }
        static var cornerSquare: String { tr("settings.island.corner_square", "直角") }
        static var cornerRoundMax: String { tr("settings.island.corner_round_max", "最大圆润") }
        static var motionTitle: String { tr("settings.island.motion_title", "动画与触觉感知") }
        static var animationSpeed: String { tr("settings.island.animation_speed", "展开动画速度") }
        static var speedSlow: String { tr("settings.island.speed_slow", "慢") }
        static var speedFast: String { tr("settings.island.speed_fast", "快") }
        static var speedSnap: String { tr("settings.island.speed_snap", "疾速") }
        static var speedStandard: String { tr("settings.island.speed_standard", "标准") }
        static var speedSmooth: String { tr("settings.island.speed_smooth", "丝滑") }
        static var hapticIntensity: String { tr("settings.island.haptic_intensity", "震感强度") }
        static var hapticTapticHint: String { tr("settings.island.haptic_taptic", "Taptic") }
        static var hideInFullscreen: String { tr("settings.island.hide_in_fullscreen", "全屏时禁用灵动岛") }
        static var hideFullscreenBadge: String {
            tr("settings.island.hide_fullscreen_badge", "智能避让免打扰")
        }
        static var hideFullscreenSubtitle: String {
            tr(
                "settings.island.hide_fullscreen_subtitle",
                "运行全屏沉浸应用、游戏或影视全屏播放时自动隐藏，防止视线遮挡与误触"
            )
        }
        static var displaysTitle: String {
            tr("settings.island.displays_title", "显示在哪些显示器")
        }
        static var displaysSubtitle: String {
            tr(
                "settings.island.displays_subtitle",
                "勾选显示，至少留一块。无刘海时自动展示胶囊态"
            )
        }
        static var displaysMainBadge: String {
            tr("settings.island.displays_main_badge", "主屏")
        }
        static var displaysNotchBadge: String {
            tr("settings.island.displays_notch_badge", "刘海")
        }
        static var displaysCapsuleBadge: String {
            tr("settings.island.displays_capsule_badge", "胶囊")
        }
        static var displaysMirrorBadge: String {
            tr("settings.island.displays_mirror_badge", "镜像")
        }
        static var displaysBuiltinName: String {
            tr("settings.island.displays_builtin_name", "内置显示器")
        }
        static var displaysExternalFallback: String {
            tr("settings.island.displays_external_fallback", "外接显示器")
        }
        static var displaysInUse: String {
            tr("settings.island.displays_in_use", "使用中")
        }

        static var hapticOff: String { tr("settings.haptic.off", "关") }
        static var hapticLight: String { tr("settings.haptic.light", "轻") }
        static var hapticMedium: String { tr("settings.haptic.medium", "中") }
        static var hapticStrong: String { tr("settings.haptic.strong", "强") }

        static var styleNotch: String { tr("settings.style.notch", "刘海") }
        static var styleNotchSubtitle: String { tr("settings.style.notch_subtitle", "贴合刘海，悬停展开") }
        static var stylePill: String { tr("settings.style.pill", "菜单栏下方胶囊") }
        static var stylePillSubtitle: String {
            tr("settings.style.pill_subtitle", "无硬件刘海时四周圆角并与顶部留白")
        }

        static var themeMidnight: String { tr("settings.theme.midnight", "经典黑") }
        static var themeAfterglow: String { tr("settings.theme.afterglow", "暖暮余晖") }
        static var themeLumenPark: String { tr("settings.theme.lumen_park", "林荫微光") }
        static var themeGraphite: String { tr("settings.theme.graphite", "中性灰") }
        static var themeTide: String { tr("settings.theme.tide", "深海潮汐") }
    }

    // MARK: - General / About / Privacy hub / Onboarding

    enum General {
        static var preferenceBadge: String { tr("general.preference_badge", "偏好设置") }
        static var pageTitle: String { tr("general.page_title", "通用设置与权限") }
        static var pageSubtitle: String {
            tr("general.page_subtitle", "管理开机自启与小组件所需系统权限。")
        }
        static var launchSection: String { tr("general.launch_section", "启动") }
        static var launchAtLogin: String { tr("general.launch_at_login", "开机时自动启动 Ridge") }
        static var launchAtLoginSubtitle: String {
            tr("general.launch_at_login_subtitle", "登录系统后自动在后台静默运行")
        }
        static var openLoginItems: String { tr("general.open_login_items", "打开系统登录项…") }
        static var captureHotKeysSection: String {
            tr("general.capture_hotkeys_section", "截屏与录屏快捷键")
        }
        static var screenshotHotKeyTitle: String {
            tr("general.screenshot_hotkey_title", "截屏")
        }
        static var screenshotHotKeySubtitle: String {
            tr("general.screenshot_hotkey_subtitle", "默认 ⌥⌘S；进入截屏选区")
        }
        static var longScreenshotHotKeyTitle: String {
            tr("general.long_screenshot_hotkey_title", "长截屏")
        }
        static var longScreenshotHotKeySubtitle: String {
            tr("general.long_screenshot_hotkey_subtitle", "默认 ⌥⌘L；进入长截屏选区（需辅助功能）")
        }
        static var screenRecordHotKeyTitle: String {
            tr("general.screen_record_hotkey_title", "录屏")
        }
        static var screenRecordHotKeySubtitle: String {
            tr("general.screen_record_hotkey_subtitle", "默认 ⌥⌘R；进入录屏选区")
        }
        static var permissionsSection: String { tr("general.permissions_section", "系统权限状态") }
        static func permissionsReadyCount(_ ready: Int, _ total: Int) -> String {
            String(format: tr("general.permissions_ready_format", "%d / %d 已就绪"), ready, total)
        }
        static var updatesSection: String { tr("general.updates_section", "更新") }
        static var autoCheckUpdates: String { tr("general.auto_check_updates", "自动检查更新") }
        static var autoCheckUpdatesSubtitle: String {
            tr("general.auto_check_updates_subtitle", "有新版本时提示；官网分发版使用 Sparkle")
        }
        static var checkForUpdatesNow: String { tr("general.check_for_updates_now", "立即检查更新") }
    }

    enum About {
        static var pageTitle: String { tr("about.page_title", "关于 Ridge") }
        static func versionFormat(_ version: String) -> String {
            String(format: tr("about.version_format", "版本 %@"), version)
        }
        static func versionBadge(_ version: String) -> String {
            String(format: tr("about.version_badge_format", "v%@"), version)
        }
        static var editionBadge: String { tr("about.edition_badge", "桌面版") }
        static var tagline: String {
            tr("about.tagline", "Mac 灵动岛与硬件交互枢纽")
        }
        static var architectureHint: String {
            tr(
                "about.architecture_hint",
                "原生 macOS 应用 · Universal Binary（Apple Silicon / Intel）"
            )
        }
        static var autoCheckUpdates: String { tr("about.auto_check_updates", "自动检查更新") }
        static var autoCheckUpdatesSubtitle: String {
            tr("about.auto_check_updates_subtitle", "有新版本时静默提示")
        }
        static var checkForUpdatesButton: String { tr("about.check_for_updates_button", "检查更新…") }
        static func upToDateStatus(_ version: String) -> String {
            String(format: tr("about.up_to_date_status_format", "当前已是最新版本（%@）"), version)
        }
        static var legalSection: String { tr("about.legal_section", "法律与合规承诺") }
        static var privacyPolicy: String { tr("about.privacy_policy", "隐私保护政策") }
        static var privacyPolicySubtitle: String {
            tr(
                "about.privacy_policy_subtitle",
                "日历、外设与进程等数据均在本机处理，不上传遥测。"
            )
        }
        static var termsOfUse: String { tr("about.terms_of_use", "用户使用许可协议") }
        static var termsOfUseSubtitle: String {
            tr(
                "about.terms_of_use_subtitle",
                "关于软件许可、使用范围与免责声明。"
            )
        }
        static var supportSection: String { tr("about.support_section", "诊断报告与开发者支持") }
        static var quitSection: String { tr("about.quit_section", "退出应用") }
        static var quitSubtitle: String {
            tr("about.quit_subtitle", "结束 Ridge 进程；菜单栏图标与岛一并关闭")
        }
        static var sendSuggestion: String { tr("about.send_suggestion", "提交功能建议") }
        static var sendSuggestionSubtitle: String {
            tr("about.send_suggestion_subtitle", "分享你的功能想法与改进灵感")
        }
        static var reportBug: String { tr("about.report_bug", "报告 Bug 与异常") }
        static var reportBugSubtitle: String {
            tr("about.report_bug_subtitle", "描述问题并自动附带当天日志与诊断摘要")
        }
        static var sendFeedback: String { tr("about.send_feedback", "发送反馈…") }
        static var attachDiagnostics: String { tr("about.attach_diagnostics", "反馈时附带诊断信息") }
        static var attachDiagnosticsSubtitle: String {
            tr("about.attach_diagnostics_subtitle", "包含版本、路径与权限摘要，不含密码与令牌")
        }
        static var copyDiagnostics: String { tr("about.copy_diagnostics", "复制诊断信息") }
        static var diagnosticsCopied: String { tr("about.diagnostics_copied", "诊断信息已复制到剪贴板") }
        static var checkForUpdates: String { tr("about.check_for_updates", "检查更新…") }
        static var openWebsite: String { tr("about.open_website", "访问官网") }
        static var actionFailed: String { tr("about.action_failed", "操作未能完成，请稍后重试") }
        static var upToDate: String { tr("about.up_to_date", "当前已是最新版本") }
        static var updateFailedHint: String {
            tr("about.update_failed_hint", "暂时无法检查更新，已打开发版页")
        }
        static var updateFallbackHint: String {
            tr("about.update_fallback_hint", "更新源未配置或不可用，已打开发版页")
        }
    }

    enum PrivacyHub {
        static var intro: String {
            tr(
                "privacy_hub.intro",
                "下列权限仅在你启用相关功能时使用。可随时在系统设置中撤回。"
            )
        }
        static var pageSubtitle: String {
            tr(
                "privacy_hub.page_subtitle",
                "了解 Ridge 如何处理数据；系统权限状态请在「通用设置」中查看与授权。"
            )
        }
        static var openGeneralPermissions: String {
            tr("privacy_hub.open_general_permissions", "前往通用设置查看权限状态")
        }
        static var permissionsSection: String { tr("privacy_hub.permissions_section", "权限状态") }
        static var calendar: String { tr("privacy_hub.calendar", "日历") }
        static var calendarTitle: String { tr("privacy_hub.calendar_title", "日历访问权限") }
        static var calendarSubtitle: String {
            tr("privacy_hub.calendar_subtitle", "用于展示下一场会议并一键入会")
        }
        static var screenCapture: String { tr("privacy_hub.screen_capture", "屏幕录制（按 App 音量）") }
        static var screenCaptureTitle: String { tr("privacy_hub.screen_capture_title", "屏幕录制与音频") }
        static var screenCaptureSubtitle: String {
            tr(
                "privacy_hub.screen_capture_subtitle",
                "用于应用音量调节、屏幕取色 / 框选文字与截屏"
            )
        }
        static var accessibilityTitle: String { tr("privacy_hub.accessibility_title", "辅助功能") }
        static var accessibilitySubtitle: String {
            tr(
                "privacy_hub.accessibility_subtitle",
                "用于长截屏自动滚动拼接；短截屏不需要"
            )
        }
        static var inputMonitoring: String { tr("privacy_hub.input_monitoring", "输入监控（击键统计）") }
        static var inputMonitoringTitle: String { tr("privacy_hub.input_monitoring_title", "输入监控") }
        static var inputMonitoringSubtitle: String {
            tr("privacy_hub.input_monitoring_subtitle", "用于按键敲击频率统计与全局快捷键感知")
        }
        static var bluetooth: String { tr("privacy_hub.bluetooth", "蓝牙（外设电量）") }
        static var bluetoothTitle: String { tr("privacy_hub.bluetooth_title", "蓝牙与外设") }
        static var bluetoothSubtitle: String {
            tr("privacy_hub.bluetooth_subtitle", "用于在灵动岛实时显示蓝牙外设电量")
        }
        static var locationTitle: String { tr("privacy_hub.location_title", "定位（Wi‑Fi 名称）") }
        static var locationSubtitle: String {
            tr(
                "privacy_hub.location_subtitle",
                "用于读取当前 Wi‑Fi 名称；开启「网络与 VPN」提示时申请，不用于追踪位置"
            )
        }
        static var fullDiskTitle: String { tr("privacy_hub.full_disk_title", "完全磁盘访问") }
        static var fullDiskSubtitle: String {
            tr(
                "privacy_hub.full_disk_subtitle",
                "用于读取系统 Focus 模式名称、图标与结束时间；开启「系统专注模式」提示时申请"
            )
        }
        static var pendingBadge: String { tr("privacy_hub.pending_badge", "待授权") }
        static var goAuthorize: String { tr("privacy_hub.go_authorize", "前往授权") }
        static var notAuthorized: String { tr("privacy_hub.not_authorized", "未授权") }
        static var notDetermined: String { tr("privacy_hub.not_determined", "尚未请求") }
        static var denied: String { tr("privacy_hub.denied", "已拒绝") }
        static var manageInSystem: String { tr("privacy_hub.manage_in_system", "在系统中管理") }
    }

    enum Onboarding {
        static var windowTitle: String { tr("onboarding.window_title", "欢迎使用 Ridge") }
        static var skip: String { tr("onboarding.skip", "跳过") }
        static var next: String { tr("onboarding.next", "继续") }
        static var back: String { tr("onboarding.back", "上一步") }
        static var done: String { tr("onboarding.done", "开始使用") }
        static var grantNextPermission: String { tr("onboarding.grant_next", "授权") }
        static var openSystemSettingsAgain: String {
            tr("onboarding.open_system_settings_again", "打开系统设置")
        }
        static var stepIslandEyebrow: String {
            tr("onboarding.island_eyebrow", "macOS 灵动体验")
        }
        static var stepIslandTitle: String { tr("onboarding.island_title", "认识灵动岛") }
        static var stepIslandBody: String {
            tr(
                "onboarding.island_body",
                "刘海处已出现正在播放的小岛。也可把指针移上去，展开媒体控制面板试试。"
            )
        }
        static var videoPlaceholder: String {
            tr("onboarding.video_placeholder", "演示视频稍后加入")
        }
        static var stepPickEyebrow: String {
            tr("onboarding.pick_eyebrow", "精选功能")
        }
        static var stepPickTitle: String { tr("onboarding.pick_title", "推荐开启") }
        static var stepPickBody: String {
            tr(
                "onboarding.pick_body",
                "安装后全部关闭。以下为推荐开启项（已预勾选），可按需调整；完成引导后才会打开勾选项，并仅为其申请权限。"
            )
        }
        static var stepPermissionsEyebrow: String {
            tr("onboarding.permissions_eyebrow", "系统偏好与安全")
        }
        static var stepPermissionsTitle: String { tr("onboarding.permissions_title", "授权所需权限") }
        static var stepPermissionsBody: String {
            tr(
                "onboarding.permissions_body",
                "日历、屏幕录制、蓝牙等权限仅在使用对应功能时需要。"
            )
        }
        static var stepPermissionsResumeBody: String {
            tr(
                "onboarding.permissions_resume_body",
                "按队列逐项授权。若系统要求关闭 App，重新打开 Ridge 会回到这里继续。"
            )
        }
        static var stepPermissionsHint: String {
            tr(
                "onboarding.permissions_hint",
                "点击授权将唤起 macOS 系统弹窗。如遇系统安全性限制，可在「系统设置 › 隐私与安全性」中手动勾选 Ridge。"
            )
        }
        static var permissionsAllDone: String {
            tr("onboarding.permissions_all_done", "所需权限已就绪")
        }
        static var awaitingRelaunchBadge: String {
            tr("onboarding.awaiting_relaunch_badge", "待重开")
        }
        static var awaitingRelaunchHint: String {
            tr(
                "onboarding.awaiting_relaunch_hint",
                "请在系统设置中打开开关后重新打开 Ridge；将自动回到本页继续下一项。"
            )
        }
        static var stepLaunchTitle: String { tr("onboarding.launch_title", "开机自启") }
        static var stepLaunchBody: String {
            tr(
                "onboarding.launch_body",
                "建议开启登录时启动，以便随时使用灵动岛。之后仍可在「通用」或系统登录项中更改。"
            )
        }
        static var stepLaunchToggleSubtitle: String {
            tr(
                "onboarding.launch_toggle_subtitle",
                "登录 Mac 后静默在后台启动，无需手动开启"
            )
        }
        static var stepWidgetsTitle: String { tr("onboarding.widgets_title", "配置小组件") }
        static var stepWidgetsBody: String {
            tr(
                "onboarding.widgets_body",
                "在设置「小组件」中开关与排序功能。接下来将打开小组件库。"
            )
        }
    }

    // MARK: - Widgets library

    enum Widgets {
        static var libraryIntro: String {
            tr(
                "widgets.library.intro",
                "上方为被动提示（可开关）；下方为主动工具（无开关，靠控制中心与快捷键唤起）。点击卡片进入预览与设置。"
            )
        }
        static var libraryTitle: String { tr("widgets.library.title", "小组件库") }
        static var developerSectionTitle: String {
            tr("widgets.developer.section_title", "开发者小组件")
        }
        static var passiveSectionTitle: String {
            tr("widgets.passive_section_title", "被动提示")
        }
        static var activeSectionTitle: String {
            tr("widgets.active_section_title", "主动工具")
        }
        static var configureLink: String {
            tr("widgets.configure_link", "配置参数与交互")
        }
        static var libraryEmpty: String { tr("widgets.library.empty", "暂无可用小组件。") }

        static func familySectionTitle(_ family: WidgetLibraryFamily) -> String {
            switch family {
            case .tip: return tr("widgets.family.tip.title", "提示")
            case .live: return tr("widgets.family.live.title", "实况")
            case .panel: return tr("widgets.family.panel.title", "面板")
            }
        }

        static func familySectionBadge(_ family: WidgetLibraryFamily) -> String {
            switch family {
            case .tip: return tr("widgets.family.tip.badge", "触阈瞬时")
            case .live: return tr("widgets.family.live.badge", "状态可点进")
            case .panel: return tr("widgets.family.panel.badge", "常驻操作")
            }
        }

        static func familySectionAside(_ family: WidgetLibraryFamily) -> String {
            switch family {
            case .tip:
                return tr("widgets.family.tip.aside", "事件触发时短暂上岛")
            case .live:
                return tr("widgets.family.live.aside", "有状态时提示，点进面板")
            case .panel:
                return tr("widgets.family.panel.aside", "展开后驻留操作，不靠提示冒出")
            }
        }

        /// 库卡分类徽章。
        static func categoryBadge(for widgetID: WidgetID) -> String {
            switch widgetID {
            case "system.controlDeck.shelf":
                return tr("widgets.category.shelf", "剪贴板")
            case "system.controlDeck.volume":
                return tr("widgets.category.volume", "音频通道")
            case "system.controlDeck.projects":
                return tr("widgets.category.projects", "开发者")
            case "system.controlDeck.battery":
                return tr("widgets.category.battery", "蓝牙设备")
            case "builtin.meeting":
                return tr("widgets.category.meeting", "日程提醒")
            case "builtin.media":
                return tr("widgets.category.media", "流媒体")
            case "builtin.focusTimer":
                return tr("widgets.category.focus_timer", "效率工具")
            case "builtin.aiUsage":
                return tr("widgets.category.ai_usage", "开发者")
            case "builtin.moveReminder":
                return tr("widgets.category.move_reminder", "健康提醒")
            case "builtin.worldClock":
                return tr("widgets.category.world_clock", "时区时钟")
            case "builtin.stocks":
                return tr("widgets.category.stocks", "行情看板")
            case "builtin.colorPick":
                return tr("widgets.category.color_pick", "屏幕取色")
            case "builtin.ocrSelect":
                return tr("widgets.category.ocr_select", "框选文字提取")
            case "builtin.screenshot":
                return tr("widgets.category.screenshot", "截屏")
            case "builtin.screenRecord":
                return tr("widgets.category.screen_record", "录屏")
            case "builtin.peripheralTip":
                return tr("widgets.category.peripheral_tip", "外设状态")
            case "builtin.macBatteryTip":
                return tr("widgets.category.mac_battery_tip", "本机电池")
            case "builtin.networkLinkTip":
                return tr("widgets.category.network_link_tip", "网络与 VPN")
            case "builtin.systemFocusTip":
                return tr("widgets.category.system_focus_tip", "系统专注模式")
            case "builtin.downloadComplete":
                return tr("widgets.category.download_complete", "浏览器下载")
            case "builtin.copiedNotice":
                return tr("widgets.category.copied_notice", "剪贴板提示")
            default:
                return tr("widgets.category.generic", "小组件")
            }
        }

        /// 库卡底栏辅助说明。
        static func cardFooterHint(for widgetID: WidgetID) -> String {
            switch widgetID {
            case "system.controlDeck.shelf":
                return tr("widgets.footer.shelf", "拖文件靠近可隔空传送")
            case "system.controlDeck.volume":
                return tr("widgets.footer.volume", "支持按键触控板快捷微调")
            case "system.controlDeck.projects":
                return tr("widgets.footer.projects", "自动检测 npm / cargo / swiftc")
            case "system.controlDeck.battery":
                return tr("widgets.footer.battery", "支持键盘、触控板及第三方蓝牙手柄")
            case "builtin.meeting":
                return tr("widgets.footer.meeting", "同步 macOS 系统日历")
            case "builtin.media":
                return tr("widgets.footer.media", "支持 Apple Music、Spotify、网易云")
            case "builtin.focusTimer":
                return tr("widgets.footer.focus_timer", "联动 macOS 免打扰专注模式")
            case "builtin.aiUsage":
                return tr("widgets.footer.ai_usage", "阈值预警与密钥本地脱敏存储")
            case "builtin.moveReminder":
                return tr("widgets.footer.move_reminder", "系统空闲探测 · 无需输入监控权限")
            case "builtin.worldClock":
                return tr("widgets.footer.world_clock", "固钉城市 · 时差与昼夜动态")
            case "builtin.stocks":
                return tr("widgets.footer.stocks", "固钉标的 · 分时与涨跌")
            case "builtin.colorPick":
                return tr("widgets.footer.color_pick", "快捷键唤醒 · 色值写入剪贴板")
            case "builtin.ocrSelect":
                return tr("widgets.footer.ocr_select", "快捷键唤醒 · 框选识别文字")
            case "builtin.screenshot":
                return tr("widgets.footer.screenshot", "快捷键唤醒 · 截屏 / 长截屏")
            case "builtin.screenRecord":
                return tr("widgets.footer.screen_record", "快捷键唤醒 · 选区开录")
            case "builtin.peripheralTip":
                return tr("widgets.footer.peripheral_tip", "低电 / 满电 / 接入瞬时提示")
            case "builtin.macBatteryTip":
                return tr("widgets.footer.mac_battery_tip", "充电中 / 低电 / 充满瞬时提示")
            case "builtin.networkLinkTip":
                return tr("widgets.footer.network_link_tip", "Wi‑Fi / 以太网 / VPN 通断瞬时提示")
            case "builtin.systemFocusTip":
                return tr("widgets.footer.system_focus_tip", "Focus / 勿扰开·关·切换瞬时提示")
            case "builtin.downloadComplete":
                return tr(
                    "widgets.footer.download_complete",
                    "下载中估速上岛 · 完成后点按打开或 Reveal"
                )
            case "builtin.copiedNotice":
                return tr("widgets.footer.copied_notice", "复制成功时刘海右侧圆岛提示")
            default:
                return tr("widgets.footer.generic", "点击进入配置")
            }
        }

        static func cardFooterSymbol(for widgetID: WidgetID) -> String {
            switch widgetID {
            case "system.controlDeck.shelf": return "line.3.horizontal"
            case "system.controlDeck.volume": return "waveform"
            case "system.controlDeck.projects": return "terminal"
            case "system.controlDeck.battery": return "battery.100.bolt"
            case "builtin.meeting": return "calendar"
            case "builtin.media": return "waveform"
            case "builtin.focusTimer": return "moon.zzz"
            case "builtin.aiUsage": return "brain.head.profile"
            case "builtin.moveReminder": return "figure.stand"
            case "builtin.worldClock": return "globe"
            case "builtin.stocks": return "chart.line.uptrend.xyaxis"
            case "builtin.colorPick": return "eyedropper"
            case "builtin.ocrSelect": return "text.viewfinder"
            case "builtin.screenshot": return "camera.viewfinder"
            case "builtin.screenRecord": return "record.circle"
            case "builtin.peripheralTip": return "battery.25"
            case "builtin.macBatteryTip": return "laptopcomputer"
            case "builtin.networkLinkTip": return "wifi"
            case "builtin.systemFocusTip": return "moon.fill"
            case "builtin.downloadComplete": return "arrow.down.circle.fill"
            case "builtin.copiedNotice": return "doc.on.clipboard"
            default: return "slider.horizontal.3"
            }
        }
        static var notFound: String { tr("widgets.not_found", "找不到该小组件。") }
        static var cannotPreview: String { tr("widgets.cannot_preview", "无法预览") }
        static var pageDotsA11y: String { tr("widgets.page_dots_a11y", "小组件分页") }
        static var pageDotsCornerValueFormat: String {
            tr(
                "widgets.page_dots_corner_value_format",
                "左侧 %d 页，右侧 %d 页，当前第 %d / %d 页"
            )
        }
        static var meetingPreviewTitle: String { tr("widgets.meeting_preview_title", "下一场会议提醒设置") }
        static var mediaPreviewTitle: String { tr("widgets.media_preview_title", "正在播放") }
        static var focusTimerPreviewTitle: String {
            tr("widgets.focus_timer_preview_title", "专注计时")
        }
        static var emptySummary: String { tr("widgets.empty.summary", "尚未添加小组件时的提示") }
        static var emptyTitle: String { tr("widgets.empty.title", "尚未添加小组件") }
        static var emptySubtitle: String { tr("widgets.empty.subtitle", "启用或添加后，内容会显示在这里") }
        static var emptyAdd: String { tr("widgets.empty.add", "去添加小组件") }
    }

    // MARK: - Sound（控制台混音台组件文案）

    enum Sound {
        static var mixerTitle: String { tr("sound.mixer.title", "专业双轨混音台") }
        static var mixerBadge: String { tr("sound.mixer.badge", "Studio Pro") }
        static var masterOutputVolume: String { tr("sound.mixer.master_output", "主输出音量") }
        static var currentOutputDevice: String { tr("sound.mixer.current_output", "当前输出设备") }
        static var activeOutput: String { tr("sound.mixer.active_output", "当前输出") }
        static var builtInHint: String { tr("sound.mixer.built_in", "内建") }
        static func batteryPercent(_ value: Int) -> String {
            String(format: tr("sound.mixer.battery_percent_format", "电量 %d%%"), value)
        }
        static var noOutputDevices: String { tr("sound.mixer.no_outputs", "未发现可用输出设备") }
        static var perAppMix: String { tr("sound.mixer.per_app", "发声应用独立混音") }
        static func activeSources(_ count: Int) -> String {
            String(format: tr("sound.mixer.active_sources_format", "%d 个源激活"), count)
        }
        static var mixerFooterHint: String {
            tr("sound.mixer.footer_hint", "自动跟随发声源")
        }
        static var noActiveApps: String {
            tr("sound.no_active_apps", "当前没有正在播放的 App")
        }
        static var appMutedNow: String { tr("sound.app_muted_now", "当前静音") }
        static var appPlaying: String { tr("sound.app_playing", "正在播放") }
        static var appIdle: String { tr("sound.app_idle", "待机") }
        static var muteApp: String { tr("sound.mute_app", "静音此 App") }
        static var unmuteApp: String { tr("sound.unmute_app", "恢复声音") }
        static var rememberVolumes: String {
            tr("sound.remember_volumes", "记住每 App 音量")
        }
        static var rememberVolumesSubtitle: String {
            tr("sound.remember_volumes_subtitle", "重启后自动恢复上次设定")
        }
        static var resetAppVolumes: String { tr("sound.reset_app_volumes", "重置 App 音量") }
        static var grantScreenCapture: String {
            tr("sound.grant_screen_capture", "授权屏幕录制以启用按 App 音量")
        }
        static var screenCaptureAccess: String {
            tr("sound.screen_capture_access", "屏幕录制权限")
        }
        static var screenCaptureAccessDesc: String {
            tr(
                "sound.screen_capture_access_desc",
                "用于按 App 调音量，不会录制画面"
            )
        }
        static var screenCaptureAllow: String {
            tr("sound.screen_capture_allow", "授权屏幕录制")
        }
        static var needsMacOS142Body: String {
            tr("sound.needs_macos142_body", "按 App 音量需要 macOS 14.2 或更高版本。")
        }
        static var tapUnavailableHint: String {
            tr("sound.tap_unavailable_hint", "按 App 音量暂不可用，请检查系统版本与屏幕录制权限")
        }
        static var mixerPrefsTitle: String { tr("sound.mixer.prefs_title", "混音台选项") }
        static var mixerPrefsIntro: String {
            tr(
                "sound.mixer.prefs_intro",
                "按 App 音量需 macOS 14.2+ 与屏幕录制权限。"
            )
        }
        static var moduleLive: String { tr("sound.module_live", "已启用") }
        static var previewDeviceSpeakers: String {
            tr("sound.preview.device_speakers", "MacBook Pro 扬声器")
        }
        static var previewDeviceAirPods: String {
            tr("sound.preview.device_airpods", "AirPods Pro")
        }
        static var previewAppMusic: String { tr("sound.preview.app_music", "音乐") }
        static var previewAppSafari: String { tr("sound.preview.app_safari", "Safari") }
    }

    // MARK: - Control deck

    enum ControlDeck {
        static var title: String { tr("control_deck.title", "控制台") }
        static var intro: String {
            tr(
                "control_deck.intro",
                "类似手机控制中心：集中放电量、音量、防休眠等功能性磁贴。会议倒计时等内容型信息仍在「小组件」里各自成页，不会塞进控制台。"
            )
        }
        static var showOnIsland: String { tr("control_deck.show_on_island", "在灵动岛显示控制台") }
        static var enabledHint: String {
            tr(
                "control_deck.enabled_hint",
                "已开启。展开岛后可左右滑动到混音台页（约 660×300，高于普通页）。"
            )
        }
        static var disabledHint: String {
            tr("control_deck.disabled_hint", "最多一个控制台。开启后会出现在岛的分页中。")
        }
        static var previewOnIsland: String { tr("control_deck.preview_on_island", "在岛上预览控制台") }
        static var plannedModules: String { tr("control_deck.planned_modules", "规划中的功能模块") }
        static var plannedIntro: String {
            tr("control_deck.planned_intro", "以下能力将逐步接入控制台；与「小组件」库相互独立，无需拖拽放入。")
        }

        static var moduleBattery: String { tr("control_deck.module.battery", "电量与外设") }
        static var moduleBatterySummary: String {
            tr("control_deck.module.battery_summary", "有外设时先提示，点进后查看电量；低电与满电亦经瞬时通知")
        }
        static var batterySettingsRetired: String {
            tr(
                "control_deck.battery_settings_retired",
                "外设电量已改到菜单栏控制中心展示，不再需要单独设置页。"
            )
        }
        static var moduleVolume: String { tr("control_deck.module.volume", "输出音量") }
        static var moduleProjects: String { tr("control_deck.module.projects", "项目释放") }
        static var moduleShelf: String { tr("control_deck.module.shelf", "剪贴板历史") }
        static var moduleShelfSummary: String {
            tr(
                "control_deck.module.shelf_summary",
                "找回复制过的文字、链接、颜色与截图；拖文件靠近可隔空传送"
            )
        }
        static var moduleVolumeSummary: String {
            tr("control_deck.module.volume_summary", "快速调节系统与按 App 输出音量")
        }
        static var moduleVolumeSummaryLive: String {
            tr(
                "control_deck.module.volume_summary_live",
                "控制台混音台：主输出、设备切换、按 App 独立音量"
            )
        }
        static var moduleFocus: String { tr("control_deck.module.focus", "专注与防休眠") }
        static var moduleFocusSummary: String {
            tr("control_deck.module.focus_summary", "保持唤醒、计时专注等快捷操作")
        }
        static var moduleSystem: String { tr("control_deck.module.system", "系统状态") }
        static var moduleSystemSummary: String {
            tr("control_deck.module.system_summary", "CPU、内存等瞬时读数")
        }

        static var nowPlaying: String { tr("control_deck.tile.now_playing", "正在播放") }
        static var mediaSoon: String { tr("control_deck.tile.media_soon", "媒体控制即将接入") }
        static var weather: String { tr("control_deck.tile.weather", "天气") }
        static var weatherSoon: String { tr("control_deck.tile.weather_soon", "稍后接入") }
        static var keepAwake: String { tr("control_deck.tile.keep_awake", "防休眠") }
        static var focus: String { tr("control_deck.tile.focus", "专注") }
        static var system: String { tr("control_deck.tile.system", "系统") }
        static var systemMetersSoon: String {
            tr("control_deck.tile.system_meters_soon", "CPU / 内存读数即将接入")
        }
    }

    // MARK: - Move Reminder（久坐起身）

    enum MoveReminder {
        static var widgetName: String { tr("move_reminder.widget.name", "久坐起身律动") }
        static var widgetSummary: String {
            tr(
                "move_reminder.widget.summary",
                "无声呼吸态微动画提醒；可一键免打扰至当天"
            )
        }
        static var activeTriggerTitle: String {
            tr("move_reminder.active.title", "连续活跃触发时长")
        }
        static var activeTriggerSubtitle: String {
            tr(
                "move_reminder.active.subtitle",
                "检测到键盘、鼠标或触控板持续交互达到该阈值时唤起提醒通知"
            )
        }
        static var leaveResetTitle: String {
            tr("move_reminder.leave.title", "离开自动判定重置")
        }
        static var leaveResetSubtitle: String {
            tr(
                "move_reminder.leave.subtitle",
                "闲置超过此时间判定人已离开，计时清零重来，避免短暂起身后误报"
            )
        }
        static var restTitle: String {
            tr("move_reminder.rest.title", "建议活动时长")
        }
        static var restSubtitle: String {
            tr(
                "move_reminder.rest.subtitle",
                "提示时建议的站立舒展目标；三档随上方连续活跃时长联动"
            )
        }
        static var feedbackSection: String {
            tr("move_reminder.feedback.section", "通知反馈与免打扰")
        }
        static var hapticTitle: String {
            tr("move_reminder.haptic.title", "触控板轻柔触感反馈")
        }
        static var hapticSubtitle: String {
            tr(
                "move_reminder.haptic.subtitle",
                "Force Touch 触控板发出单次振动反馈伴随通知"
            )
        }
        static var smartAvoidTitle: String {
            tr("move_reminder.smart_avoid.title", "智能避让全屏演讲")
        }
        static var smartAvoidSubtitle: String {
            tr(
                "move_reminder.smart_avoid.subtitle",
                "视频会议、全屏演示或屏幕共享时自动暂停累计"
            )
        }
        static func minutes(_ n: Int) -> String {
            String(format: tr("move_reminder.minutes_format", "%d 分钟"), n)
        }
        static func noticeTitle(_ minutes: Int) -> String {
            String(format: tr("move_reminder.notice.title_format", "已连续坐 %d 分钟"), minutes)
        }
        /// 岛上左翼极简度规：`30m`（不写「久坐」）。
        static func metricTitle(_ minutes: Int) -> String {
            String(format: tr("move_reminder.notice.metric_format", "%dm"), minutes)
        }
        static var noticeBadge: String {
            tr("move_reminder.notice.badge", "推荐起立")
        }
        static func noticeSubtitle(_ restMinutes: Int) -> String {
            String(
                format: tr("move_reminder.notice.subtitle_format", "建议起身活动 %d 分钟"),
                restMinutes
            )
        }
        static var muteToday: String {
            tr("move_reminder.notice.mute_today", "今天不再提醒")
        }
    }

    // MARK: - World Clock（世界时钟）

    enum WorldClock {
        static var widgetName: String { tr("world_clock.widget.name", "世界时钟") }
        static var widgetSummary: String {
            tr(
                "world_clock.widget.summary",
                "固钉全球城市时区，岛上展开对照本地时差与昼夜"
            )
        }
        static var searchTitle: String { tr("world_clock.search.title", "搜索并添加时区") }
        static var searchHint: String {
            tr("world_clock.search.hint", "精选城市 + 全球 IANA 时区")
        }
        static var searchPlaceholder: String {
            tr(
                "world_clock.search.placeholder",
                "输入城市名或时区缩写（如 PST、伦敦、Tokyo…）"
            )
        }
        static var add: String { tr("world_clock.add", "添加") }
        static var pinnedTitle: String { tr("world_clock.pinned.title", "已固钉城市管理") }
        static var pinnedSubtitle: String {
            tr(
                "world_clock.pinned.subtitle",
                "拖拽左侧手柄调整顺序，可修改别名；最多固钉 4 个，与控制中心摘要一致"
            )
        }
        static var pinnedEmpty: String {
            tr("world_clock.pinned.empty", "尚未固钉城市，请在上方搜索添加")
        }
        static func slotUsage(_ used: Int, _ max: Int) -> String {
            String(
                format: tr("world_clock.pinned.slots_format", "%d / %d 已占用"),
                used,
                max
            )
        }
        static var aliasLabel: String { tr("world_clock.alias.label", "别名:") }
        static var aliasPlaceholder: String {
            tr("world_clock.alias.placeholder", "填写别名")
        }
        static var setPrimary: String { tr("world_clock.set_primary", "设为主城市") }
        static var remove: String { tr("world_clock.remove", "移除") }
        static var dragHandleHelp: String {
            tr("world_clock.drag_handle.help", "拖拽调整顺序")
        }
        static func dstActive(_ abbr: String) -> String {
            String(format: tr("world_clock.dst.active_format", "%@ 生效中"), abbr)
        }
        static func noDST(_ abbr: String) -> String {
            String(format: tr("world_clock.dst.none_format", "无夏令时 (%@)"), abbr)
        }
        static var prefsTitle: String { tr("world_clock.prefs.title", "胶囊呈现偏好") }
        static var timeFormatTitle: String { tr("world_clock.format.title", "时间制式") }
        static var timeFormatSubtitle: String {
            tr("world_clock.format.subtitle", "24 小时或 12 小时制附带 AM/PM")
        }
        static var format24h: String { tr("world_clock.format.24h", "24h") }
        static var format12h: String { tr("world_clock.format.12h", "12h") }
        static var dayNightTitle: String {
            tr("world_clock.day_night.title", "昼夜图标动态展示")
        }
        static var dayNightSubtitle: String {
            tr("world_clock.day_night.subtitle", "依据当地大致日出日落展示日/月")
        }
        static var offsetTitle: String {
            tr("world_clock.offset.title", "相对本机时差角标")
        }
        static var offsetSubtitle: String {
            tr("world_clock.offset.subtitle", "实时显示「+3h 今天」或「-8h 昨天」")
        }
        static var emptyIsland: String {
            tr("world_clock.island.empty", "添加城市后显示世界时钟")
        }
        static var today: String { tr("world_clock.day.today", "今天") }
        static var yesterday: String { tr("world_clock.day.yesterday", "昨天") }
        static var tomorrow: String { tr("world_clock.day.tomorrow", "明天") }
    }

    // MARK: - Stocks（行情）

    enum Stocks {
        static var widgetName: String { tr("stocks.widget.name", "股票行情") }
        static var widgetSummary: String {
            tr(
                "stocks.widget.summary",
                "固钉最多三只标的，岛上展示现价、涨跌与当日分时"
            )
        }
        static func watchlistTitle(_ used: Int, _ max: Int) -> String {
            String(
                format: tr("stocks.watchlist.title_format", "固钉席位（%d / %d）"),
                used,
                max
            )
        }
        static var dragHint: String {
            tr("stocks.watchlist.drag_hint", "拖拽左侧手柄排序")
        }
        static var searchPlaceholder: String {
            tr(
                "stocks.search.placeholder",
                "输入代码或名称（如 MSFT、苹果、腾讯）"
            )
        }
        static var addSymbol: String { tr("stocks.add_symbol", "添加代号") }
        static var add: String { tr("stocks.add", "添加") }
        static var remove: String { tr("stocks.remove", "移出") }
        static var searching: String { tr("stocks.searching", "正在查询…") }
        static var searchEmpty: String { tr("stocks.search.empty", "未找到匹配标的") }
        static var searchFailed: String { tr("stocks.search.failed", "搜索失败，请稍后重试") }
        static var searchResultsHeader: String {
            tr("stocks.search.results_header", "匹配结果")
        }
        static var watchlistEmpty: String {
            tr("stocks.watchlist.empty", "尚未固钉标的，请搜索添加")
        }
        static var prefsTitle: String { tr("stocks.prefs.title", "显示及色彩偏好") }
        static var colorTitle: String { tr("stocks.color.title", "涨跌配色逻辑") }
        static var colorSubtitle: String {
            tr("stocks.color.subtitle", "适配跨市场交易的视觉习惯")
        }
        static var colorInternational: String {
            tr("stocks.color.international", "国际惯例（绿涨红跌）")
        }
        static var colorGreaterChina: String {
            tr("stocks.color.cn", "大中华惯例（红涨绿跌）")
        }
        static var formatTitle: String { tr("stocks.format.title", "货币符与单位格式") }
        static var formatSubtitle: String {
            tr("stocks.format.subtitle", "在有限宽度中保留关键数字")
        }
        static var formatAdaptive: String {
            tr("stocks.format.adaptive", "自适应货币符")
        }
        static var formatBare: String { tr("stocks.format.bare", "纯数值") }
        static var formatPercent: String {
            tr("stocks.format.percent", "涨跌幅优先")
        }
        static var sparklineTitle: String {
            tr("stocks.sparkline.title", "当日走势波形")
        }
        static var sparklineSubtitle: String {
            tr("stocks.sparkline.subtitle", "以分时曲线展示当日走势")
        }
        static var emptyIsland: String {
            tr("stocks.island.empty", "添加标的后显示行情")
        }
        static var afterHours: String { tr("stocks.after_hours", "盘后") }
        static var fetchFailed: String {
            tr("stocks.fetch.failed", "行情暂时不可用，将自动重试")
        }
        static var fetchPartial: String {
            tr("stocks.fetch.partial", "部分标的刷新失败")
        }
        static var quoteUpdating: String { tr("stocks.quote.updating", "更新中…") }
        static var quoteStale: String { tr("stocks.quote.stale", "上次行情") }
        static var quoteUnavailable: String {
            tr("stocks.quote.unavailable", "暂无行情")
        }

        /// 岛预览下方：分时曲线含义说明。
        static var sparklineExplainer: String {
            tr(
                "stocks.sparkline.explainer",
                "波形为当日 5 分钟收盘价；现价取实时报价，可能与终点略有差异。完整分时仅 Yahoo 可用，其它源只更新价格。"
            )
        }

        static var dataSourceLabel: String { tr("stocks.source.label", "数据源：") }
        static var dataSourceUnknown: String { tr("stocks.source.unknown", "暂无") }
        static var dataSourceMixed: String { tr("stocks.source.mixed", "混合") }
        static var dataSourceCached: String { tr("stocks.source.cached", "本地缓存") }
        static var dataSourceHint: String {
            tr("stocks.source.hint", "连通不佳时会自动切换备用源")
        }

        static func providerName(_ provider: StockQuoteProvider) -> String {
            switch provider {
            case .yahooChart:
                return tr("stocks.source.yahoo_chart", "Yahoo Finance 分时")
            case .yahooQuote:
                return tr("stocks.source.yahoo_quote", "Yahoo Finance 报价")
            case .stooq:
                return tr("stocks.source.stooq", "Stooq")
            case .sina:
                return tr("stocks.source.sina", "新浪财经")
            case .eastmoney:
                return tr("stocks.source.eastmoney", "东方财富")
            }
        }

        static func dataSourceSummary(_ text: String) -> String {
            String(
                format: tr("stocks.source.summary_format", "数据源：%@"),
                locale: .current,
                text
            )
        }
    }

    // MARK: - AI Usage（额度监测）

    enum AIUsage {
        static var widgetName: String { tr("ai_usage.widget.name", "AI 额度追踪") }
        static var widgetSummary: String {
            tr(
                "ai_usage.widget.summary",
                "剩余额度触阈时在岛上提示"
            )
        }
        static var bannerTitle: String {
            tr("ai_usage.banner.title", "AI 额度提醒")
        }
        static var sensingSubtitle: String {
            tr(
                "ai_usage.sensing.subtitle",
                "开启后后台读取额度；触达阈值时岛上提示约 3 秒。"
            )
        }
        static func sensedChannels(_ ready: Int, _ total: Int) -> String {
            String(
                format: tr("ai_usage.sensed_channels_format", "已接入 %d/%d"),
                ready,
                total
            )
        }
        static var thresholdsTitle: String {
            tr("ai_usage.thresholds.title", "触发阈值")
        }
        static var thresholdsSubtitle: String {
            tr(
                "ai_usage.thresholds.subtitle",
                "剩余百分比触达任一档时，岛上提示约 3 秒"
            )
        }
        static var thresholdsValid: String {
            tr("ai_usage.thresholds.valid", "层级有效")
        }
        static var thresholdsValidHierarchy: String {
            tr("ai_usage.thresholds.valid_hierarchy", "充裕 > 警戒 > 截流")
        }
        static var thresholdAbundant: String {
            tr("ai_usage.threshold.abundant", "充裕")
        }
        static var thresholdWarning: String {
            tr("ai_usage.threshold.warning", "警戒")
        }
        static var thresholdCritical: String {
            tr("ai_usage.threshold.critical", "截流")
        }
        static var thresholdAbundantStage: String {
            tr("ai_usage.threshold.abundant_stage", "充裕")
        }
        static var thresholdWarningStage: String {
            tr("ai_usage.threshold.warning_stage", "警戒")
        }
        static var thresholdCriticalStage: String {
            tr("ai_usage.threshold.critical_stage", "截流")
        }
        static var thresholdRangeAbundant: String {
            tr("ai_usage.threshold.range_abundant", "50%–80%")
        }
        static var thresholdRangeWarning: String {
            tr("ai_usage.threshold.range_warning", "20%–45%")
        }
        static var thresholdRangeCritical: String {
            tr("ai_usage.threshold.range_critical", "5%–15%")
        }
        static var providersTitle: String {
            tr("ai_usage.providers.title", "Cursor 额度")
        }
        static var syncAction: String { tr("ai_usage.sync", "同步") }
        static var providerCursor: String { tr("ai_usage.provider.cursor", "Cursor") }
        static var providerClaude: String { tr("ai_usage.provider.claude", "Claude") }
        static var providerCodex: String { tr("ai_usage.provider.codex", "Codex") }
        static var providerUnavailable: String {
            tr("ai_usage.provider.unavailable", "尚未接入")
        }
        static var planTrial: String { tr("ai_usage.plan.trial", "试用") }
        static var planFree: String { tr("ai_usage.plan.free", "免费") }
        static var stageAbundant: String { tr("ai_usage.stage.abundant", "充裕") }
        static var stageWarning: String { tr("ai_usage.stage.warning", "警戒") }
        static var stageCritical: String { tr("ai_usage.stage.critical", "截流") }
        static var stageCriticalIntense: String {
            tr("ai_usage.stage.critical_intense", "严重不足！")
        }
        static var stageUnknown: String { tr("ai_usage.stage.unknown", "未知") }
        static var remainingLabel: String { tr("ai_usage.remaining", "剩余") }
        static var windowPlanTotal: String {
            tr("ai_usage.window.plan_total", "套餐额度")
        }
        static var windowPlanTotalCycle: String {
            tr("ai_usage.window.plan_total_cycle", "套餐额度")
        }
        static var windowPlanAuto: String {
            tr("ai_usage.window.plan_auto", "Auto 额度")
        }
        static var expandedSubtitle: String {
            tr("ai_usage.expanded.subtitle", "订阅周期与按需用量")
        }
        static var cursorQuotaHint: String {
            tr("ai_usage.cursor.quota_hint", "套餐会重置 · 按需不会")
        }
        static var onDemandTitle: String {
            tr("ai_usage.ondemand.title", "按需花费")
        }
        static var onDemandNoReset: String { tr("ai_usage.ondemand.no_reset", "无重置") }
        static var onDemandSettled: String { tr("ai_usage.ondemand.settled", "已花费") }
        static var onDemandBillingNote: String {
            tr("ai_usage.ondemand.billing_note", "随月度账单结算")
        }
        static func onDemandOccupancy(_ percent: Double) -> String {
            String(format: tr("ai_usage.ondemand.occupancy_format", "占用 %.1f%%"), percent)
        }
        static func onDemandRemaining(_ usd: Double) -> String {
            String(format: tr("ai_usage.ondemand.remaining_format", "剩余 $%.2f"), usd)
        }
        static func onDemandSoftLimit(_ usd: Double) -> String {
            String(format: tr("ai_usage.ondemand.soft_limit_format", "上限 $%.2f"), usd)
        }
        static var resetUnknown: String { tr("ai_usage.reset.unknown", "重置时间未知") }
        static var resetSoon: String { tr("ai_usage.reset.soon", "即将重置") }
        static var resetSoonShort: String { tr("ai_usage.reset.soon_short", "即将") }
        static var resetVerb: String { tr("ai_usage.reset.verb", "重置") }
        static var resetRemainHMFormat: String {
            tr("ai_usage.reset.remain_hm_format", "余 %d:%02d")
        }
        static func resetToday(_ time: String) -> String {
            String(format: tr("ai_usage.reset.today_format", "今日 %@ 重置"), time)
        }
        static func resetTomorrow(_ time: String) -> String {
            String(format: tr("ai_usage.reset.tomorrow_format", "明日 %@ 重置"), time)
        }
        static func resetTomorrowShort(_ time: String) -> String {
            String(format: tr("ai_usage.reset.tomorrow_short_format", "明日 %@"), time)
        }
        static func resetAt(_ when: String) -> String {
            String(format: tr("ai_usage.reset.at_format", "%@ 重置"), when)
        }
        /// 24 小时外：`重置 14d 后`
        static func resetAfterDays(_ days: Int) -> String {
            String(format: tr("ai_usage.reset.after_days_format", "重置 %dd 后"), days)
        }
        /// 24 小时内：`重置 9h 后`
        static func resetAfterHours(_ hours: Int) -> String {
            String(format: tr("ai_usage.reset.after_hours_format", "重置 %dh 后"), hours)
        }
        /// 1 小时内：`47m 重置`
        static func resetInMinutesLeading(_ minutes: Int) -> String {
            String(format: tr("ai_usage.reset.in_minutes_leading_format", "%dm 重置"), minutes)
        }
        static func resetInDays(_ days: Int) -> String {
            String(format: tr("ai_usage.reset.in_days_format", "余 %d 天"), days)
        }
        static func resetInHours(_ hours: Int) -> String {
            String(format: tr("ai_usage.reset.in_hours_format", "余 %dh"), hours)
        }
        static func resetInMinutes(_ minutes: Int) -> String {
            String(format: tr("ai_usage.reset.in_minutes_format", "余 %dm"), minutes)
        }
        static func noticeWarning(_ percent: Int) -> String {
            String(format: tr("ai_usage.notice.warning_format", "Cursor 额度剩余 %d%%，已进入警戒"), percent)
        }
        static func noticeCritical(_ percent: Int) -> String {
            String(format: tr("ai_usage.notice.critical_format", "Cursor 额度剩余 %d%%，接近截流"), percent)
        }
        static var errorNotSignedIn: String {
            tr("ai_usage.error.not_signed_in", "未检测到 Cursor 登录，请先在 Cursor 中登录")
        }
        static var errorKeychain: String {
            tr("ai_usage.error.keychain", "无法读取 Cursor 钥匙串，请在系统弹窗中允许 Ridge 访问")
        }
        static var errorDecrypt: String {
            tr("ai_usage.error.decrypt", "无法解密 Cursor 登录态，请更新 Cursor 后重试")
        }
        static var errorUnauthorized: String {
            tr("ai_usage.error.unauthorized", "Cursor 登录已失效，请重新登录 Cursor")
        }
        static var errorNetwork: String {
            tr("ai_usage.error.network", "暂时无法连接 Cursor 用量服务")
        }
        static var errorGeneric: String {
            tr("ai_usage.error.generic", "读取额度失败")
        }
    }

    // MARK: - Media（正在播放）

    enum Media {
        static var widgetName: String { tr("media.widget.name", "正在播放") }
        static var widgetSummary: String {
            tr("media.widget.summary", "播放时以小岛常驻，悬停展开播放控制")
        }
        static var playersTitle: String { tr("media.players.title", "支持的播放源") }
        static var playersSubtitle: String {
            tr("media.players.subtitle", "（自动接管系统媒体协议）")
        }
        static var playersAllSupported: String {
            tr("media.players.all_supported", "已全部就绪")
        }
        static var playerAppleMusic: String { tr("media.player.apple_music", "Apple Music") }
        static var playerAppleMusicSubtitle: String {
            tr("media.player.apple_music.subtitle", "原生支持")
        }
        static var playerSpotify: String { tr("media.player.spotify", "Spotify") }
        static var playerSpotifySubtitle: String {
            tr("media.player.spotify.subtitle", "Connect")
        }
        static var playerBrowser: String { tr("media.player.browser", "网页媒体") }
        static var playerBrowserSubtitle: String {
            tr("media.player.browser.subtitle", "浏览器媒体流")
        }
        static var playerPodcasts: String { tr("media.player.podcasts", "播客") }
        static var playerPodcastsSubtitle: String {
            tr("media.player.podcasts.subtitle", "Podcasts")
        }

        static var previewSampleTitle: String {
            tr("media.preview.sample_title", "Midnight City")
        }
        static var previewSampleArtist: String {
            tr("media.preview.sample_artist", "M83")
        }
        static var previewStageExpanded: String {
            tr("media.preview.stage.expanded", "展开播放")
        }
        /// 播放中常驻小岛（勿称「收起待命」）。
        static var previewStagePlaying: String {
            tr("media.preview.stage.playing", "正在播放")
        }
        static var previewExpandedBadge: String {
            tr("media.preview.badge.expanded", "控制")
        }
        static var previewStandbyBadge: String {
            tr("media.preview.badge.standby", "02:14")
        }
        static var idleArtist: String { tr("media.idle_artist", "暂无正在播放的内容") }
        static var unknownArtist: String { tr("media.unknown_artist", "未知艺术家") }

        static var playA11y: String { tr("media.a11y.play", "播放") }
        static var pauseA11y: String { tr("media.a11y.pause", "暂停") }
        static var previousA11y: String { tr("media.a11y.previous", "上一曲") }
        static var nextA11y: String { tr("media.a11y.next", "下一曲") }
        static var shuffleA11y: String { tr("media.a11y.shuffle", "随机播放") }
        static var repeatA11y: String { tr("media.a11y.repeat", "循环播放") }
        static var queueA11y: String { tr("media.a11y.queue", "播放列表") }
        static var routeA11y: String { tr("media.a11y.route", "播放设备") }
        static var openSourceA11y: String { tr("media.a11y.open_source", "打开播放源应用") }
        static var queueEmpty: String { tr("media.queue.empty", "暂无可读的播放列表") }
        static var queueUnsupported: String {
            tr("media.queue.unsupported", "当前播放源不支持读取列表")
        }
        static var routeEmpty: String { tr("media.route.empty", "未发现可用输出设备") }
    }

    // MARK: - Projects（控制台：端口 / 进程按项目释放）

    enum Projects {
        static var deckTitle: String { tr("projects.deck.title", "项目释放") }
        static var widgetSummary: String {
            tr("projects.widget.summary", "监视项目进程占用，结束后经岛内通知提示")
        }
        static var emptyState: String {
            tr("projects.deck.empty", "未发现占用中的项目进程。可在设置中添加项目根目录。")
        }
        static var previewProjectName: String { tr("projects.preview.project_name", "Ridge") }
        static var previewCommandBuild: String { tr("projects.preview.command_build", "xcodebuild") }
        static var previewCommandDev: String { tr("projects.preview.command_dev", "vite") }
        static var previewContainerDB: String { tr("projects.preview.container_db", "postgres") }
        static var previewContainerCache: String { tr("projects.preview.container_cache", "redis") }
        static var runningTitle: String { tr("projects.deck.running", "运行中进程") }
        static var watchingTitle: String { tr("projects.deck.watching", "监视中进程") }
        static var containersTitle: String { tr("projects.deck.containers", "容器 Docker") }
        static var watchingEmpty: String {
            tr("projects.deck.watching_empty", "在左侧点「监视」，进程结束后会在刘海处提示。")
        }
        static var watchAction: String { tr("projects.deck.watch_action", "监视") }
        static var watchingActionOn: String { tr("projects.deck.watching_action_on", "监视中") }
        static var releaseHelp: String {
            tr("projects.deck.release_help", "结束该项目下可释放的进程与容器")
        }
        static var releaseItemHelp: String {
            tr("projects.deck.release_item_help", "结束该命令进程")
        }
        static var cancelWatch: String { tr("projects.deck.cancel_watch", "取消监视") }
        static var expandDetails: String { tr("projects.deck.expand_details", "展开更多") }
        static var treeStreamLabel: String { tr("projects.deck.tree_stream", "TREE STREAM") }
        static var watchingActiveLabel: String { tr("projects.deck.watching_active_label", "ACTIVE") }
        static var durationLabel: String { tr("projects.deck.duration_label", "持续时长") }
        static var cpuUsageLabel: String { tr("projects.deck.cpu_usage", "CPU 占用") }
        static var memoryUsageLabel: String { tr("projects.deck.memory_usage", "物理内存") }
        static var cpuLimitSuffix: String { tr("projects.deck.cpu_limit_suffix", "/ 限额 100%") }
        static var autoNotifyOn: String {
            tr("projects.deck.auto_notify_on", "异常自动通知已开启")
        }
        static func runningStats(_ projects: Int, _ processes: Int) -> String {
            String(
                format: tr("projects.deck.running_stats_format", "%d 工程 · %d 进程"),
                projects,
                processes
            )
        }
        static func watchingActiveCount(_ count: Int) -> String {
            String(format: tr("projects.deck.watching_active_count_format", "%d 活跃"), count)
        }
        static func commandCount(_ count: Int) -> String {
            String(format: tr("projects.deck.command_count_format", "%d 命令"), count)
        }
        static func projectCPU(_ percent: Double) -> String {
            String(format: tr("projects.deck.project_cpu_format", "∑ CPU %.1f%%"), percent)
        }
        static func processMeta(_ pid: Int32, _ cpu: Double, _ mem: String) -> String {
            String(
                format: tr("projects.deck.process_meta_format", "PID %d · CPU %.1f%% · %@"),
                pid,
                cpu,
                mem
            )
        }
        static func memoryPeakInline(_ text: String) -> String {
            String(format: tr("projects.deck.memory_peak_inline_format", "(峰值 %@)"), text)
        }
        static func containersRunningBadge(_ count: Int) -> String {
            String(format: tr("projects.deck.containers_running_badge_format", "%d 运行中"), count)
        }
        static var containerRestart: String { tr("projects.deck.container_restart", "重启") }
        static var containerStop: String { tr("projects.deck.container_stop", "停止") }
        static var containerRestarting: String {
            tr("projects.deck.container_restarting", "正在重启容器…")
        }
        static func containerRestartDone(_ name: String) -> String {
            String(format: tr("projects.deck.container_restart_done_format", "已重启 %@"), name)
        }
        static func containerRestartFailed(_ name: String) -> String {
            String(format: tr("projects.deck.container_restart_failed_format", "重启 %@ 失败"), name)
        }
        static func containerPortBadge(_ ports: [Int]) -> String {
            guard let first = ports.first else { return "" }
            if ports.count == 1 {
                return String(format: tr("projects.deck.container_port_badge_format", "%d"), first)
            }
            let text = ports.prefix(2).map(String.init).joined(separator: "/")
            return text
        }
        static func containerResourceLine(_ cpu: Double, _ mem: String) -> String {
            String(
                format: tr("projects.deck.container_resource_format", "%.1f%% · %@"),
                cpu,
                mem
            )
        }
        static func releaseDone(_ project: String) -> String {
            String(format: tr("projects.deck.release_done_format", "已释放 %@"), project)
        }
        static func releasePartial(_ project: String, _ alive: Int) -> String {
            String(
                format: tr("projects.deck.release_partial_format", "%@ 仍有 %d 个进程未结束"),
                project,
                alive
            )
        }
        static var containersEmpty: String {
            tr("projects.deck.containers_empty", "当前没有运行中的容器。")
        }
        static var watchingHint: String {
            tr("projects.deck.watching_hint", "计时从进程启动算起；结束后会提示成功或失败")
        }
        static func watchingCommand(_ command: String, _ project: String) -> String {
            String(
                format: tr("projects.deck.watching_command_format", "%@ · %@"),
                command,
                project
            )
        }
        static var openLog: String { tr("projects.deck.open_log", "日志") }
        static var viewLog: String { tr("projects.deck.view_log", "查看日志") }
        static var logNotFound: String {
            tr("projects.deck.log_not_found", "未找到该进程的日志文件")
        }
        static var logOpenFailed: String {
            tr("projects.deck.log_open_failed", "无法打开日志文件")
        }
        static var watchOutcomeSuccess: String {
            tr("projects.deck.watch_outcome_success", "执行成功")
        }
        static func watchOutcomeFailed(_ code: Int32) -> String {
            String(format: tr("projects.deck.watch_outcome_failed_format", "执行失败（退出码 %d）"), code)
        }
        static func watchOutcomeSignaled(_ signal: Int32) -> String {
            String(format: tr("projects.deck.watch_outcome_signaled_format", "被信号终止（%@）"), signalName(signal))
        }
        static var watchOutcomeUnknown: String {
            tr("projects.deck.watch_outcome_unknown", "已结束")
        }
        private static func knownSignalName(_ signal: Int32) -> String? {
            switch signal {
            case 2: return "SIGINT"
            case 9: return "SIGKILL"
            case 15: return "SIGTERM"
            default: return nil
            }
        }

        private static func signalName(_ signal: Int32) -> String {
            knownSignalName(signal) ?? "\(signal)"
        }
        static func resourceMemCPU(_ mem: String, _ cpu: String) -> String {
            String(format: tr("projects.deck.resource_mem_cpu_format", "%@ · %@"), mem, cpu)
        }
        static func resourceMemCPUPorts(_ mem: String, _ cpu: String, _ ports: String) -> String {
            String(
                format: tr("projects.deck.resource_mem_cpu_ports_format", "%@ · %@ · %@"),
                mem,
                cpu,
                ports
            )
        }
        static func containersSummary(_ count: Int, _ mem: String) -> String {
            String(
                format: tr("projects.deck.containers_summary_format", "%d 个运行中 · 占用 %@"),
                count,
                mem
            )
        }
        static func containersCountOnly(_ count: Int) -> String {
            String(format: tr("projects.deck.containers_count_format", "%d 个运行中"), count)
        }
        static func groupCount(_ count: Int) -> String {
            String(format: tr("projects.deck.group_count_format", "%d 组"), count)
        }
        static var refresh: String { tr("projects.deck.refresh", "刷新") }
        static var release: String { tr("projects.deck.release", "释放") }
        static var pause: String { tr("projects.deck.pause", "暂停") }
        static var stop: String { tr("projects.deck.stop", "停止") }
        static var show: String { tr("projects.deck.show", "查看") }
        static var hide: String { tr("projects.deck.hide", "收起") }
        static var releasing: String { tr("projects.deck.releasing", "释放中") }
        static var unattributed: String { tr("projects.deck.unattributed", "未归属") }
        static var viewOnly: String { tr("projects.deck.view_only", "仅查看") }
        static var watchHelp: String { tr("projects.deck.watch_help", "结束后在灵动岛提示") }
        static var watchNotificationTitle: String {
            tr("projects.watch.notification_title", "开发进程已结束")
        }
        static var watchEndedTitle: String { tr("projects.deck.watch_ended_title", "已结束") }
        static var watchEndedHeadline: String {
            tr("projects.deck.watch_ended_headline", "进程已结束")
        }
        static var watchEndedDismiss: String { tr("projects.deck.watch_ended_dismiss", "知道了") }
        static func watchEnded(_ project: String, _ label: String) -> String {
            String(
                format: tr("projects.watch.ended_format", "%@ · %@ 已结束"),
                project,
                label
            )
        }
        static func watchEndedMessage(
            _ project: String,
            _ label: String,
            _ outcome: ProjectWatchOutcome,
            peakMemoryBytes: UInt64 = 0,
            durationSeconds: TimeInterval = 0
        ) -> String {
            let parts = [
                "\(project) / \(label)",
                outcomeText(outcome),
                durationSeconds > 0 ? durationText(durationSeconds) : nil,
                peakMemoryBytes > 0 ? memoryPeak(peakMemoryBytes) : nil
            ].compactMap { $0 }
            return parts.joined(separator: " · ")
        }
        static func outcomeText(_ outcome: ProjectWatchOutcome) -> String {
            switch outcome {
            case .succeeded: return watchOutcomeSuccess
            case .failed(let code): return watchOutcomeFailed(code)
            case .signaled(let signal): return watchOutcomeSignaled(signal)
            case .unknown: return watchOutcomeUnknown
            }
        }
        static func memoryPeak(_ bytes: UInt64) -> String {
            let text = ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .memory)
            return String(format: tr("projects.deck.memory_peak_format", "峰值 %@"), text)
        }
        static func memoryUsed(_ bytes: UInt64) -> String {
            let text = ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .memory)
            return String(format: tr("projects.deck.memory_used_format", "内存 %@"), text)
        }
        static func durationText(_ seconds: TimeInterval) -> String {
            let text: String
            if seconds >= 60 {
                let m = Int(seconds) / 60
                let s = seconds.truncatingRemainder(dividingBy: 60)
                text = String(format: "%d:%05.2f", m, s)
            } else {
                text = String(format: "%.2fs", seconds)
            }
            return String(format: tr("projects.deck.duration_format", "耗时 %@"), text)
        }
        /// 进程结束 tip 右翼紧凑耗时（稿 `6m12s`）。
        static func tipDuration(_ seconds: TimeInterval) -> String {
            let total = max(0, Int(seconds.rounded()))
            if total >= 3600 {
                let h = total / 3600
                let m = (total % 3600) / 60
                return "\(h)h\(m)m"
            }
            if total >= 60 {
                let m = total / 60
                let s = total % 60
                return String(format: "%dm%02ds", m, s)
            }
            return "\(total)s"
        }
        /// 岛 tip 右翼短徽标：`exit 0` / `exit 1` / `SIGTERM`；勿用控制台长句。
        static func exitTag(_ outcome: ProjectWatchOutcome) -> String {
            switch outcome {
            case .succeeded:
                return tr("projects.deck.exit_tag_ok", "exit 0")
            case .failed(let code):
                return String(format: tr("projects.deck.exit_tag_code_format", "exit %d"), code)
            case .signaled(let signal):
                if let name = knownSignalName(signal) {
                    return name
                }
                return String(format: tr("projects.deck.exit_tag_sig_format", "sig %d"), signal)
            case .unknown:
                return tr("projects.deck.exit_tag_ended", "ended")
            }
        }
        static func statusBadge(_ outcome: ProjectWatchOutcome) -> String {
            switch outcome {
            case .succeeded:
                return tr("projects.deck.status_badge_success", "成功")
            case .failed, .signaled:
                return tr("projects.deck.status_badge_failed", "失败")
            case .unknown:
                return tr("projects.deck.status_badge_ended", "已结束")
            }
        }
        static func endedTitleCommand(_ label: String) -> String {
            // 岛上标题只展示命令本身，不再追加「进程已结束」。
            label
        }
        static func moreItems(_ count: Int) -> String {
            String(format: tr("projects.deck.more_items_format", "另有 %d 项"), count)
        }
        static func processCount(_ count: Int) -> String {
            String(format: tr("projects.deck.process_count_format", "%d 个进程"), count)
        }
        static func ports(_ ports: [Int]) -> String {
            let text = ports.prefix(5).map(String.init).joined(separator: "、")
            return String(format: tr("projects.deck.ports_format", "端口 %@"), text)
        }
        static var unknownProcess: String { tr("projects.deck.unknown_process", "未知进程") }
        static var unknownContainer: String { tr("projects.deck.unknown_container", "未命名容器") }
        static var imageLabel: String { tr("projects.deck.image_label", "镜像") }
        static var rootsTitle: String { tr("projects.settings.roots_title", "项目扫描目录") }
        static var rootsIntro: String {
            tr(
                "projects.settings.roots_intro",
                "点「重新索引」可自动发现本机工程目录，也可手动添加。"
            )
        }
        static var rootsEmpty: String {
            tr(
                "projects.settings.roots_empty",
                "暂无扫描目录。可点「重新索引」或手动添加。"
            )
        }
        static var addRoot: String { tr("projects.settings.add_root", "添加目录…") }
        static var reindexRoots: String { tr("projects.settings.reindex_roots", "重新索引") }
        static var reindexRunning: String {
            tr("projects.settings.reindex_running", "正在索引…")
        }
        static func reindexDone(added: Int, roots: Int, projects: Int) -> String {
            if roots == 0 {
                return tr(
                    "projects.settings.reindex_done_empty",
                    "未发现可识别工程。可手动添加代码所在的父目录。"
                )
            }
            return String(
                format: tr(
                    "projects.settings.reindex_done_format",
                    "索引完成：新增 %d 个目录，共 %d 个目录 · %d 个工程"
                ),
                added,
                roots,
                projects
            )
        }
        static var revealInFinder: String {
            tr("projects.settings.reveal_in_finder", "在访达中定位")
        }
        static var removeRootA11y: String {
            tr("projects.settings.remove_root_a11y", "移除此目录")
        }
        static func activeRootsBadge(_ count: Int) -> String {
            String(format: tr("projects.settings.active_roots_badge_format", "%d 个生效目录"), count)
        }
        static func rootDetected(_ projects: Int) -> String {
            String(format: tr("projects.settings.root_detected_format", "已检测到 %d 个工程"), projects)
        }
        static func rootDetectedWithRunning(_ projects: Int, _ processes: Int) -> String {
            String(
                format: tr(
                    "projects.settings.root_detected_running_format",
                    "已检测到 %d 个工程 · %d 个关联进程正在运行"
                ),
                projects,
                processes
            )
        }
        static func rootDetectedKinds(_ projects: Int, _ kindsLabel: String) -> String {
            String(
                format: tr("projects.settings.root_detected_kinds_format", "已检测到 %d 个 %@"),
                projects,
                kindsLabel
            )
        }
        static var rootMissing: String {
            tr("projects.settings.root_missing", "目录不存在或无法访问")
        }
        static var rootNoProjects: String {
            tr("projects.settings.root_no_projects", "尚未检测到可识别的工程")
        }
        static var kindXcode: String { tr("projects.settings.kind_xcode", "Xcode") }
        static var kindNodeRust: String { tr("projects.settings.kind_node_rust", "Node / Rust 模块") }
        static var kindGenericRepos: String { tr("projects.settings.kind_generic", "通用仓库") }
    }

    // MARK: - HotKey / Capture widgets

    enum HotKey {
        static var recording: String { tr("hotkey.recording", "按下快捷键…") }
        static var recordingHelp: String { tr("hotkey.recording_help", "再点取消，或按 Esc") }
        static var recordHelp: String { tr("hotkey.record_help", "点击后按下新的快捷键组合") }
        /// 录制时按了无修饰键的组合（日志 / 旧调用；UI 只闪红不展示）。
        static var needModifiers: String {
            tr("hotkey.need_modifiers", "须含 ⌘ / ⌥ / ⌃ / ⇧ 之一，未保存")
        }
        /// 当前已存组合与其它功能冲突（日志 / 旧调用；UI 只闪红不展示）。
        static func conflictWith(_ feature: String) -> String {
            String(format: tr("hotkey.conflict_with", "与「%@」快捷键冲突，请更换"), feature)
        }
        /// 刚录到的组合已被占用（日志 / 旧调用；UI 只闪红不展示）。
        static func conflictRejected(_ feature: String) -> String {
            String(format: tr("hotkey.conflict_rejected", "与「%@」冲突，未保存，请换一组"), feature)
        }
    }

    enum ColorPick {
        static var widgetName: String { tr("color_pick.widget_name", "取色器") }
        static var widgetSummary: String {
            tr("color_pick.widget_summary", "快捷键唤起取色，色值写入剪贴板")
        }
        static var librarySummaryPrefix: String {
            tr("color_pick.library_summary_prefix", "使用快捷键")
        }
        static var librarySummaryTrailing: String {
            tr("color_pick.library_summary_trailing", "色值写入剪贴板")
        }
        /// 纯文本兜底（无障碍等）；库卡 UI 用 `CaptureHotKeySummaryLabel` 强调快捷键。
        static func librarySummary(chord: String) -> String {
            "\(librarySummaryPrefix)\(chord) · \(librarySummaryTrailing)"
        }
        static var hotKeyTitle: String { tr("color_pick.hotkey_title", "取色") }
        static var hotKeySubtitle: String {
            tr("color_pick.hotkey_subtitle", "全局生效；需至少包含 ⌘ / ⌥ / ⌃ / ⇧ 之一")
        }
        static var saveToHistoryTitle: String {
            tr("color_pick.save_to_history_title", "取色后写入历史粘贴板")
        }
        static var saveToHistorySubtitle: String {
            tr(
                "color_pick.save_to_history_subtitle",
                "开启后同步到灵动岛剪贴板历史；关闭则仅写入系统剪贴板"
            )
        }
    }

    enum OCRSelect {
        static var widgetName: String { tr("ocr_select.widget_name", "框选文字提取") }
        static var widgetSummary: String {
            tr("ocr_select.widget_summary", "快捷键唤起框选，识别屏幕文字并复制")
        }
        static var librarySummaryPrefix: String {
            tr("ocr_select.library_summary_prefix", "使用快捷键")
        }
        static var librarySummaryTrailing: String {
            tr("ocr_select.library_summary_trailing", "识别屏幕文字并复制")
        }
        /// 纯文本兜底；库卡 UI 用 `CaptureHotKeySummaryLabel` 强调快捷键。
        static func librarySummary(chord: String) -> String {
            "\(librarySummaryPrefix)\(chord) · \(librarySummaryTrailing)"
        }
        static var previewStageTitle: String { tr("ocr_select.preview_stage_title", "框选") }
        static var previewStageBadge: String { tr("ocr_select.preview_stage_badge", "引导") }
        static var hotKeyTitle: String { tr("ocr_select.hotkey_title", "框选文字") }
        static var hotKeySubtitle: String {
            tr("ocr_select.hotkey_subtitle", "全局生效；需至少包含 ⌘ / ⌥ / ⌃ / ⇧ 之一")
        }
        static var saveToHistoryTitle: String {
            tr("ocr_select.save_to_history_title", "提取后写入历史粘贴板")
        }
        static var saveToHistorySubtitle: String {
            tr(
                "ocr_select.save_to_history_subtitle",
                "开启后同步到灵动岛剪贴板历史；关闭则仅写入系统剪贴板"
            )
        }
    }

    enum Screenshot {
        static var widgetName: String { tr("screenshot.widget_name", "截屏") }
        static var widgetSummary: String {
            tr("screenshot.widget_summary", "快捷键唤起截屏 / 长截屏，选区框选或吸窗")
        }
        static var librarySummaryPrefix: String {
            tr("screenshot.library_summary_prefix", "使用快捷键")
        }
        static var librarySummaryTrailing: String {
            tr("screenshot.library_summary_trailing", "截屏或长截屏")
        }
        static func librarySummary(chord: String) -> String {
            "\(librarySummaryPrefix)\(chord) · \(librarySummaryTrailing)"
        }
        static var previewStageTitle: String { tr("screenshot.preview_stage_title", "截屏") }
        static var previewStageBadge: String { tr("screenshot.preview_stage_badge", "引导") }
        static var shortHotKeyTitle: String { tr("screenshot.short_hotkey_title", "截屏") }
        static var shortHotKeySubtitle: String {
            tr("screenshot.short_hotkey_subtitle", "默认 ⌥⌘S；进入截屏选区")
        }
        static var longHotKeyTitle: String { tr("screenshot.long_hotkey_title", "长截屏") }
        static var longHotKeySubtitle: String {
            tr("screenshot.long_hotkey_subtitle", "默认 ⌥⌘L；进入长截屏选区（需辅助功能）")
        }
    }

    enum ScreenRecord {
        static var widgetName: String { tr("screen_record.widget_name", "录屏") }
        static var widgetSummary: String {
            tr("screen_record.widget_summary", "快捷键唤起选区录屏，成片写入下载")
        }
        static var librarySummaryPrefix: String {
            tr("screen_record.library_summary_prefix", "使用快捷键")
        }
        static var librarySummaryTrailing: String {
            tr("screen_record.library_summary_trailing", "选区开录")
        }
        static func librarySummary(chord: String) -> String {
            "\(librarySummaryPrefix)\(chord) · \(librarySummaryTrailing)"
        }
        static var previewStageTitle: String { tr("screen_record.preview_stage_title", "录屏") }
        static var previewStageBadge: String { tr("screen_record.preview_stage_badge", "引导") }
        static var hotKeyTitle: String { tr("screen_record.hotkey_title", "录屏") }
        static var hotKeySubtitle: String {
            tr("screen_record.hotkey_subtitle", "默认 ⌥⌘R；进入录屏选区")
        }
    }

    // MARK: - Shelf + Clipboard（控制台）

    enum Shelf {
        static var deckTitle: String { tr("shelf.deck.title", "剪贴板历史") }
        static var shelfTitle: String { tr("shelf.title", "剪贴板历史") }
        static var clipboardTitle: String { tr("shelf.clipboard.title", "剪贴板历史") }
        static var dropHint: String {
            tr("shelf.drop_hint", "拖至此处暂存")
        }
        static var dropHintDetail: String {
            tr("shelf.drop_hint_detail", "任意文件均可暂存 · 悬停即存")
        }
        static var dropRamBadge: String {
            tr("shelf.drop_ram_badge", "RAM 内存驻留 · 零磁盘磨损")
        }
        static var dropActiveHint: String {
            tr("shelf.drop_active_hint", "释放即可暂存入舱")
        }
        static var dropActiveDetail: String {
            tr("shelf.drop_active_detail", "已识别拖拽对象 · 准备自动就绪")
        }
        static var dropAirDropHint: String {
            tr("shelf.drop_airdrop_hint", "隔空传送")
        }
        static var dropAirDropDetail: String {
            tr("shelf.drop_airdrop_detail", "松手后选择附近设备")
        }
        /// 货架设置：双舱磁吸（拖文件接近区开/关相同）。
        static var magneticDropToggle: String {
            tr("shelf.magnetic_drop.toggle", "磁吸隔空传送")
        }
        static var magneticDropToggleSubtitle: String {
            tr(
                "shelf.magnetic_drop.toggle_subtitle",
                "开启后，将文件拖近灵动岛即可隔空传送；关闭后不弹出投放面"
            )
        }
        static var dropMore: String { tr("shelf.drop_more", "继续拖入可追加") }
        static var kindFile: String { tr("shelf.kind.file", "文件") }
        static var kindFolder: String { tr("shelf.kind.folder", "文件夹") }
        static var kindDocument: String { tr("shelf.kind.document", "文档") }
        static var kindImage: String { tr("shelf.kind.image", "图片") }
        static var kindVideo: String { tr("shelf.kind.video", "视频") }
        static var kindAudio: String { tr("shelf.kind.audio", "音频") }
        static var kindSource: String { tr("shelf.kind.source", "源码") }
        static var kindArchive: String { tr("shelf.kind.archive", "压缩归档") }
        static var kindVector: String { tr("shelf.kind.vector", "矢量素材") }
        static var showInFinder: String { tr("shelf.show_in_finder", "在 Finder 中显示") }
        static var clearShelf: String { tr("shelf.clear", "清空货架") }
        static var clearClipboard: String { tr("shelf.clipboard.clear", "清空历史") }
        static var removeItem: String { tr("shelf.remove_item", "移出货架") }
        static var clipboardEmpty: String {
            tr("shelf.clipboard.empty", "复制文字、链接、颜色或截图后会出现在这里")
        }
        static var clipboardSearchPlaceholder: String {
            tr("shelf.clipboard.search_placeholder", "搜索")
        }
        static var colorPickHelp: String {
            tr("shelf.clipboard.color_pick_help", "屏幕取色：点选像素，复制为色值")
        }
        /// 取色引导无障碍 / 旧文案兜底。
        static var colorPickFirstTip: String {
            tr("shelf.clipboard.color_pick_first_tip", "左键取色 · Esc 取消")
        }
        static var colorPickTipLeft: String {
            tr("shelf.clipboard.color_pick_tip_left", "左键取色")
        }
        static var colorPickTipEsc: String {
            tr("shelf.clipboard.color_pick_tip_esc", "Esc 取消")
        }
        static var previewStageTitle: String {
            tr("shelf.preview.stage_title", "岛上预览")
        }
        static var previewStageShelf: String {
            tr("shelf.preview.stage_shelf", "货架")
        }
        static var previewStageShelfBadge: String {
            tr("shelf.preview.stage_shelf_badge", "主面板")
        }
        static var previewStageColorPick: String {
            tr("shelf.preview.stage_color_pick", "取色")
        }
        static var previewStageColorPickBadge: String {
            tr("shelf.preview.stage_color_pick_badge", "引导")
        }
        static var previewStageCopied: String {
            tr("shelf.preview.stage_copied", "已复制")
        }
        static var previewStageCopiedBadge: String {
            tr("shelf.preview.stage_copied_badge", "提示")
        }
        static var copiedNoticeToggle: String {
            tr("shelf.copied_notice.toggle", "复制后提示")
        }
        static var copiedNoticeToggleSubtitle: String {
            tr("shelf.copied_notice.toggle_subtitle", "复制成功时在灵动岛显示「已复制」")
        }
        static func colorPickDone(_ hex: String) -> String {
            String(
                format: String(
                    localized: "shelf.clipboard.color_pick_done",
                    defaultValue: "已复制 %@",
                    bundle: .main
                ),
                locale: .current,
                hex
            )
        }
        static var colorPickNeedScreenCapture: String {
            tr(
                "shelf.clipboard.color_pick_need_screen_capture",
                "屏幕取色需要「屏幕录制」权限，请在系统设置中允许 Ridge"
            )
        }
        static var ocrHelp: String {
            tr("shelf.clipboard.ocr_help", "屏幕取词：框选后只识别文字并复制，图案不会进剪贴板")
        }
        static func ocrDone(_ preview: String) -> String {
            String(
                format: String(
                    localized: "shelf.clipboard.ocr_done",
                    defaultValue: "已复制「%@」",
                    bundle: .main
                ),
                locale: .current,
                preview
            )
        }
        static var ocrDragHint: String {
            tr("shelf.clipboard.ocr_drag_hint", "拖拽框选文字 · Esc 取消")
        }
        /// OCR 框选岛引导左侧文案。
        static var ocrSelectTipLeft: String {
            tr("shelf.clipboard.ocr_select_tip_left", "左键框选文字")
        }
        /// OCR 框选岛引导无障碍。
        static var ocrSelectTipA11y: String {
            tr("shelf.clipboard.ocr_select_tip_a11y", "左键框选文字，按 Esc 取消")
        }
        static var ocrNeedScreenCapture: String {
            tr(
                "shelf.clipboard.ocr_need_screen_capture",
                "屏幕取词需要「屏幕录制」权限，请在系统设置中允许 Ridge"
            )
        }
        static var ocrEmpty: String {
            tr("shelf.clipboard.ocr_empty", "选区内未识别到文字")
        }
        static var ocrCaptureFailed: String {
            tr("shelf.clipboard.ocr_capture_failed", "截取选区失败，请重试")
        }
        static var ocrFailed: String {
            tr("shelf.clipboard.ocr_failed", "文字识别失败，请重试")
        }
        static var clipboardSearchClear: String {
            tr("shelf.clipboard.search_clear", "清除搜索")
        }
        static var clipboardSearchEmpty: String {
            tr("shelf.clipboard.search_empty", "无匹配内容")
        }
        static var clipboardFilterA11y: String {
            tr("shelf.clipboard.filter_a11y", "按类型筛选")
        }
        static var clipboardImagePreview: String { tr("shelf.clipboard.image_preview", "图片") }
        static var previewFilePDF: String { tr("shelf.preview.file_pdf", "设计规范.pdf") }
        static var previewFileFolder: String { tr("shelf.preview.file_folder", "Assets") }
        static var previewFilePNG: String { tr("shelf.preview.file_png", "封面草稿.png") }
        static var previewClipText: String {
            tr("shelf.preview.clip_text", "下周评审改到周四 15:00")
        }
        static var previewClipLink: String {
            tr("shelf.preview.clip_link", "https://github.com/ridge/app")
        }
        static var previewClipColor: String { tr("shelf.preview.clip_color", "#0071E3") }
        static var previewClipTimeRecent: String { tr("shelf.preview.clip_time_recent", "2 分钟前") }
        static var previewClipTimeMid: String { tr("shelf.preview.clip_time_mid", "5 分钟前") }
        static var previewClipTimeOlder: String { tr("shelf.preview.clip_time_older", "12 分钟前") }
        static var copied: String { tr("shelf.copied", "已复制") }
        static var justCopied: String { tr("shelf.just_copied", "● 刚刚复制") }

        /// 任意复制上岛短提示。
        static func copiedNotice(for item: ClipboardHistoryItem) -> String {
            let preview = clippedPreview(item.preview, limit: 28)
            switch item.category {
            case .color:
                return colorPickDone(item.preview)
            case .link:
                return String(
                    format: String(
                        localized: "shelf.clipboard.copied_link",
                        defaultValue: "已复制链接 %@",
                        bundle: .main
                    ),
                    locale: .current,
                    preview
                )
            case .image:
                return tr("shelf.clipboard.copied_image", "已复制图片")
            case .screenshot:
                return tr("shelf.clipboard.copied_screenshot", "已复制截图")
            case .code, .text, .all:
                return String(
                    format: String(
                        localized: "shelf.clipboard.copied_text",
                        defaultValue: "已复制「%@」",
                        bundle: .main
                    ),
                    locale: .current,
                    preview
                )
            }
        }

        private static func clippedPreview(_ raw: String, limit: Int) -> String {
            let trimmed = raw
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.count > limit else { return trimmed }
            return String(trimmed.prefix(limit)) + "…"
        }
        static var pasteDirect: String { tr("shelf.paste_direct", "直贴") }
        static var copyAgain: String { tr("shelf.copy_again", "再次复制") }
        static var pin: String { tr("shelf.pin", "置顶") }
        static var unpin: String { tr("shelf.unpin", "取消置顶") }

        static var tabAll: String { tr("shelf.tab.all", "全部") }
        static var tabText: String { tr("shelf.tab.text", "文本") }
        static var tabLink: String { tr("shelf.tab.link", "链接") }
        static var tabColor: String { tr("shelf.tab.color", "颜色") }
        static var tabImage: String { tr("shelf.tab.image", "图片") }
        static var tabScreenshot: String { tr("shelf.tab.screenshot", "截图") }
        static var tabCode: String { tr("shelf.tab.code", "代码") }
    }

    // MARK: - Meeting

    enum Meeting {
        static var widgetName: String { tr("meeting.widget.name", "下一场会议") }
        static var widgetSummary: String {
            tr("meeting.widget.summary", "开会前 5 分钟自动顶栏常驻并在入会后收起")
        }

        static var calendarAccess: String { tr("meeting.calendar.access", "系统日历访问权限") }
        static var calendarAuthorized: String { tr("meeting.calendar.authorized", "已授权") }
        static var calendarAllow: String { tr("meeting.calendar.allow", "允许访问系统日历") }
        static var calendarDesc: String {
            tr(
                "meeting.calendar.desc",
                "用于读取本地日历、iCloud、Exchange 与同步会议日程"
            )
        }
        static var calendarDeniedDesc: String {
            tr("meeting.calendar.denied_desc", "日历权限未开启，请在系统设置中允许 Ridge 访问")
        }
        static var calendarDeniedShort: String { tr("meeting.calendar.denied_short", "未授予日历权限") }
        static var calendarNeedAuth: String { tr("meeting.calendar.need_auth", "需要日历权限") }
        static var calendarRequestFailed: String {
            tr("meeting.calendar.request_failed", "无法请求日历权限")
        }

        static var leadTitle: String { tr("meeting.lead.title", "提前提醒时间") }
        /// 随下方所选提前分钟变化。
        static func leadSubtitle(_ minutes: Int) -> String {
            String(
                format: tr("meeting.lead.subtitle_format", "会议开始前 %d 分钟在灵动岛显示入会按钮"),
                minutes
            )
        }
        static func leadBadge(_ minutes: Int) -> String {
            String(format: tr("meeting.lead.badge_format", "提前 %d 分钟"), minutes)
        }
        static func minutes(_ n: Int) -> String {
            String(format: tr("meeting.lead.minutes_format", "%d 分钟"), n)
        }
        static func minutesRecommended(_ n: Int) -> String {
            String(format: tr("meeting.lead.minutes_recommended_format", "%d 分钟 (推荐)"), n)
        }

        static var tipDismissTitle: String { tr("meeting.tip_dismiss.title", "开始后保留提示") }
        /// 随下方所选策略变化。
        static func tipDismissSubtitle(_ mode: MeetingTipDismissMode, minutes: Int) -> String {
            switch mode {
            case .atStart:
                return tr(
                    "meeting.tip_dismiss.subtitle_at_start",
                    "会议一开始即收起灵动岛入会提示"
                )
            case .untilEnd:
                return tr(
                    "meeting.tip_dismiss.subtitle_until_end",
                    "会议开始后一直保留，直到日程结束"
                )
            case .afterMinutes:
                return String(
                    format: tr(
                        "meeting.tip_dismiss.subtitle_minutes_format",
                        "会议开始后保留 %d 分钟再收起入会提示"
                    ),
                    minutes
                )
            }
        }
        static var tipDismissAtStart: String { tr("meeting.tip_dismiss.at_start", "开始即关") }
        static var tipDismissUntilEnd: String { tr("meeting.tip_dismiss.until_end", "直到结束") }
        static func tipDismissBadge(_ mode: MeetingTipDismissMode, minutes: Int) -> String {
            switch mode {
            case .atStart:
                return tr("meeting.tip_dismiss.badge_at_start", "开始即关")
            case .untilEnd:
                return tr("meeting.tip_dismiss.badge_until_end", "直到结束")
            case .afterMinutes:
                return String(
                    format: tr("meeting.tip_dismiss.badge_minutes_format", "开始后 %d 分钟"),
                    minutes
                )
            }
        }

        static var platformsTitle: String { tr("meeting.platforms.title", "支持的会议平台") }
        static var platformsSubtitle: String {
            tr("meeting.platforms.subtitle", "自动从日程详情中识别入会链接，轻点即可调起客户端")
        }
        static var platformsAllSupported: String {
            tr("meeting.platforms.all_supported", "全部已支持")
        }

        static var customTitle: String { tr("meeting.custom.title", "自定义会议应用与链接") }
        static var customSubtitle: String {
            tr(
                "meeting.custom.subtitle",
                "添加会议名称与完整会议链接；将按域名识别后续日程，加入时打开日历中的链接。"
            )
        }
        static var customNamePlaceholder: String {
            tr("meeting.custom.name_placeholder", "会议名称（例如：Jitsi Meet）")
        }
        static var customLinkPlaceholder: String {
            tr("meeting.custom.link_placeholder", "完整会议链接（例如：meet.jit.si/…）")
        }
        static var customNameRequired: String {
            tr("meeting.custom.error_name_required", "请填写会议名称")
        }
        static var customBadLink: String {
            tr("meeting.custom.error_bad_link", "无法从链接解析域名，请检查格式")
        }
        static func customDomainInUse(domain: String, name: String) -> String {
            String(
                format: tr("meeting.custom.error_domain_in_use_format", "域名 %@ 已用于「%@」"),
                domain,
                name
            )
        }

        static var previewSampleTitle: String {
            tr("meeting.preview.sample_title", "周度产研协同同步会")
        }
        static var previewSampleTitleRelaxed: String {
            tr("meeting.preview.sample_title_relaxed", "周度产研协同")
        }
        static var previewSampleTitleWarning: String {
            tr("meeting.preview.sample_title_warning", "产研评审会")
        }
        static var previewSampleTitleCritical: String {
            tr("meeting.preview.sample_title_critical", "全员同步大会")
        }
        static func previewMinutesAhead(_ minutes: Int) -> String {
            String(format: tr("meeting.preview.minutes_ahead_format", "%d 分钟后开始"), minutes)
        }
        static var joinMeeting: String { tr("meeting.join", "进入会议") }
        static var joinA11y: String { tr("meeting.join_a11y", "加入会议") }
        static var joinShort: String { tr("meeting.join_short", "进入") }
        /// 充裕 / 临近态右翼按钮。
        static var joinEnter: String { tr("meeting.join_enter", "入会") }
        /// 紧急态右翼按钮。
        static var joinEnterNow: String { tr("meeting.join_enter_now", "立即进入") }
        static var urgencyRelaxed: String { tr("meeting.urgency.relaxed", "充裕状态") }
        static var urgencyWarning: String { tr("meeting.urgency.warning", "临近提醒") }
        static var urgencyCritical: String { tr("meeting.urgency.critical", "紧急冲刺") }
        static var urgencyRelaxedBadge: String { tr("meeting.urgency.relaxed_badge", "> 5 MIN") }
        static var urgencyWarningBadge: String { tr("meeting.urgency.warning_badge", "3 ~ 5 MIN") }
        static var urgencyCriticalBadge: String { tr("meeting.urgency.critical_badge", "< 2 MIN") }
        static var inProgress: String { tr("meeting.in_progress", "进行中") }
        static var ended: String { tr("meeting.ended", "已结束") }
        static var noUpcoming: String { tr("meeting.no_upcoming", "暂无即将开始的日程") }
        static var countdownTitle: String { tr("meeting.countdown_title", "会议倒计时") }
        static var untitled: String { tr("meeting.untitled", "未命名会议") }

        static var platformZoom: String { tr("meeting.platform.zoom", "Zoom") }
        static var platformGoogleMeet: String { tr("meeting.platform.google_meet", "Google Meet") }
        static var platformTeams: String { tr("meeting.platform.teams", "Microsoft Teams") }
        static var platformTeamsShort: String { tr("meeting.platform.teams_short", "MS Teams") }
        static var platformWebex: String { tr("meeting.platform.webex", "Webex") }
        static var platformFaceTime: String { tr("meeting.platform.facetime", "FaceTime") }
        static var platformTencent: String { tr("meeting.platform.tencent", "腾讯会议") }
        static var platformLark: String { tr("meeting.platform.lark", "飞书会议") }
        static var platformDingTalk: String { tr("meeting.platform.dingtalk", "钉钉会议") }
        static var platformCustom: String { tr("meeting.platform.custom", "自定义") }
        static var platformGeneric: String { tr("meeting.platform.generic", "浏览器") }
    }

    // MARK: - Info.plist usage（与 InfoPlist.xcstrings 对齐）

    enum InfoPlist {
        static var calendarsUsage: String {
            tr(
                "NSCalendarsUsageDescription",
                "Ridge 需要读取日历，以便在灵动岛显示即将开始的会议倒计时，并提供一键入会。"
            )
        }
        static var calendarsFullAccessUsage: String {
            tr(
                "NSCalendarsFullAccessUsageDescription",
                "Ridge 需要读取日历，以便在灵动岛显示即将开始的会议倒计时，并提供一键入会。日历数据仅在本机处理。"
            )
        }
        static var screenCaptureUsage: String {
            tr(
                "NSScreenCaptureUsageDescription",
                "Ridge 需要屏幕录制权限以通过系统音频接口调节其它 App 的音量；不会录制或保存屏幕画面。"
            )
        }
        static var bluetoothAlwaysUsage: String {
            tr(
                "NSBluetoothAlwaysUsageDescription",
                "Ridge 需要蓝牙权限以读取附近 iPhone / iPad、已连接耳机与键鼠等设备的电量，并在控制台中显示。"
            )
        }
        static var locationWhenInUseUsage: String {
            tr(
                "NSLocationWhenInUseUsageDescription",
                "Ridge 需要定位权限以读取当前 Wi‑Fi 名称并显示在灵动岛提示中；不会用于追踪位置。"
            )
        }
    }

    // MARK: - Battery（控制台电量与外设）

    enum Battery {
        static var liveConfigIntro: String {
            tr(
                "battery.live_config.intro",
                "有已连接外设时直接上岛显示电量。低电、满电与接入提示请在「外设提示」中配置。"
            )
        }

        static var sortPrioritySection: String {
            tr("battery.sort_priority.section", "排序与优先级")
        }
        static var sortLogicTitle: String {
            tr("battery.sort_logic.title", "外设排序逻辑")
        }
        static var sortLogicSubtitle: String {
            tr(
                "battery.sort_logic.subtitle",
                "决定多外设同时在线时的排布先后顺序。"
            )
        }
        static var sortRecentActivity: String {
            tr("battery.sort_logic.recent_activity", "按最近使用活跃度")
        }
        static var sortBatteryLowToHigh: String {
            tr("battery.sort_logic.battery_low_to_high", "按剩余电量从低到高")
        }
        static var sortConnectionOrder: String {
            tr("battery.sort_logic.connection_order", "按设备连接顺序")
        }
        static func sortStrategyHint(_ mode: BatteryPeripheralSortMode) -> String {
            switch mode {
            case .recentActivity:
                return tr(
                    "battery.sort_logic.hint.recent_activity",
                    "当前策略：优先前置当前正在发送输入信号或音频播放的外接硬件。"
                )
            case .batteryLowToHigh:
                return tr(
                    "battery.sort_logic.hint.battery_low_to_high",
                    "当前策略：电量越低越靠前，方便优先关注需充电的设备。"
                )
            case .connectionOrder:
                return tr(
                    "battery.sort_logic.hint.connection_order",
                    "当前策略：按外设接入先后固定排布，新接入的排在后面。"
                )
            }
        }

        static var clickActionTitle: String {
            tr("battery.click_action.title", "点击设备按钮操作")
        }
        static var clickActionSubtitle: String {
            tr(
                "battery.click_action.subtitle",
                "在控制中心单击外设按钮（及灵动岛设备卡片）时触发的行为。"
            )
        }
        static var clickOpenBluetooth: String {
            tr("battery.click_action.open_bluetooth", "打开蓝牙偏好设置")
        }
        static var clickRefreshOnly: String {
            tr("battery.click_action.refresh_only", "仅刷新电量")
        }

        static var emptyTitle: String { tr("battery.empty.title", "暂无外设电量") }
        static var emptyHint: String {
            tr(
                "battery.empty.hint",
                "附近的 iPhone / iPad，或已连接的蓝牙键盘、鼠标、耳机将显示在此"
            )
        }
        static var statusCharging: String { tr("battery.status.charging", "充电中") }
        static var statusCritical: String { tr("battery.status.critical", "电量过低") }
        static var statusHealthy: String { tr("battery.status.healthy", "电量充足") }
        static var statusModerate: String { tr("battery.status.moderate", "电量一般") }
        static var statusConnected: String { tr("battery.status.connected", "已连接") }
        static var statusUnknownBattery: String { tr("battery.status.unknown_battery", "电量不可用") }
        static var badgeCharging: String { tr("battery.badge.charging", "充电") }
        static var badgeNeedCharge: String { tr("battery.badge.need_charge", "需充电") }
        static var leftBud: String { tr("battery.bud.left", "左耳") }
        static var rightBud: String { tr("battery.bud.right", "右耳") }
        static var caseBud: String { tr("battery.bud.case", "耳机盒") }

        static var listeningOff: String { tr("battery.listening.off", "关闭") }
        static var listeningNoiseCancellation: String {
            tr("battery.listening.noise_cancellation", "降噪")
        }
        static var listeningTransparency: String {
            tr("battery.listening.transparency", "通透")
        }
        static var listeningAdaptive: String {
            tr("battery.listening.adaptive", "自适应")
        }

        static func listeningModeTitle(_ mode: BatteryListeningMode) -> String {
            switch mode {
            case .off: return listeningOff
            case .noiseCancellation: return listeningNoiseCancellation
            case .transparency: return listeningTransparency
            case .adaptive: return listeningAdaptive
            }
        }

        static var alertsTitle: String { tr("battery.alerts.title", "电量告警") }
        static var alertsIntro: String {
            tr(
                "battery.alerts.intro",
                "开启后可在灵动岛查看已连接外设电量。低电与满电经瞬时通知提示，约三秒后自动收起。"
            )
        }
        static var forceExpandTitle: String {
            tr("battery.alerts.force_expand_title", "低电量强提醒")
        }
        static var forceExpandSubtitle: String {
            tr(
                "battery.alerts.force_expand_subtitle",
                "当外设低于设定电量时展开灵动岛预警"
            )
        }
        static var lowAlertToggle: String { tr("battery.alerts.low_toggle", "低电量提醒") }
        static var lowThreshold: String { tr("battery.alerts.low_threshold", "预警触发阈值") }
        static var lowThresholdSubtitle: String {
            tr(
                "battery.alerts.low_threshold_subtitle",
                "当外设电量低于此设定值时展开灵动岛预警"
            )
        }
        /// 与会议「提前 N 分钟」同款短徽章。
        static func lowThresholdBadge(_ percent: Int) -> String {
            String(
                format: String(
                    localized: "battery.alerts.low_threshold_badge_format",
                    defaultValue: "≤ %d%%"
                ),
                percent
            )
        }
        static func lowThresholdHint(_ percent: Int) -> String {
            String(
                format: String(
                    localized: "battery.alerts.low_threshold_hint_format",
                    defaultValue: "电量 ≤ %d%% 且未在充电时提醒"
                ),
                percent
            )
        }
        /// 阈值分段标签：仅 15% 带「(推荐)」，文案格式对齐会议分钟档。
        static func lowThresholdPresetLabel(_ percent: Int) -> String {
            if percent == 15 {
                return String(
                    format: String(
                        localized: "battery.alerts.low_threshold_preset_recommended_format",
                        defaultValue: "%d%% (推荐)"
                    ),
                    percent
                )
            }
            return String(
                format: String(
                    localized: "battery.alerts.low_threshold_preset_format",
                    defaultValue: "%d%%"
                ),
                percent
            )
        }
        static var fullAlertToggle: String {
            tr("battery.alerts.full_toggle", "充满电提醒 (防过充)")
        }
        static var fullAlertHint: String {
            tr(
                "battery.alerts.full_hint",
                "达到 100% 满电时提示拔除充电线"
            )
        }
        static var snoozeHint: String {
            tr("battery.alerts.snooze_hint", "提示卡上「稍后提醒」：该设备低电免打扰 30 分钟")
        }
        static var tipSectionTitle: String {
            tr("battery.tip.section_title", "独立告警灵动岛展示")
        }
        static var tipSectionSubtitle: String {
            tr(
                "battery.tip.section_subtitle",
                "低电量告警与满电防过充小提示；约三秒后自动收起，悬停时保持展示"
            )
        }
        static var tipSampleMouse: String { tr("battery.tip.sample_mouse", "妙控鼠标 2") }
        static var tipSampleKeyboard: String { tr("battery.tip.sample_keyboard", "妙控键盘") }
        static func tipSampleLowDetail(_ threshold: Int) -> String {
            String(
                format: String(
                    localized: "battery.tip.sample_low_detail_format",
                    defaultValue: "已低于预设 %d%% 告警阈值"
                ),
                threshold
            )
        }
        static func tipSampleLowFooter(_ percent: Int) -> String {
            tipSampleLowDetail(percent)
        }
        static var tipSampleFullDetail: String {
            tr("battery.tip.sample_full_detail", "电池已充满 · 建议拔除充电线缆")
        }
        static var tipSampleFullFooter: String {
            tr("battery.tip.sample_full_footer", "已达满电状态")
        }
        /// 低电 / 满电右翼 pill 只显示百分比，不再附「电量低」「满电」。
        static func tipPercentBadge(_ percent: Int) -> String {
            String(
                format: String(
                    localized: "battery.tip.percent_badge_format",
                    defaultValue: "%d%%"
                ),
                percent
            )
        }
        /// 无障碍：仍说明低电 / 满电语义。
        static func tipLowAccessibility(_ percent: Int) -> String {
            String(
                format: String(
                    localized: "battery.tip.low_a11y_format",
                    defaultValue: "%d%% 电量低"
                ),
                percent
            )
        }
        static func tipFullAccessibility(_ percent: Int = 100) -> String {
            String(
                format: String(
                    localized: "battery.tip.full_a11y_format",
                    defaultValue: "%d%% 满电"
                ),
                percent
            )
        }
        static var previewLowNotice: String { tr("battery.tip.preview_low", "预览低电提示") }
        static var previewFullNotice: String { tr("battery.tip.preview_full", "预览满电提示") }
        static var snoozeAction: String { tr("battery.tip.snooze_action", "稍后提醒") }

        static func lowNoticeTitle(_ name: String) -> String {
            String(
                format: String(
                    localized: "battery.notice.low_title_format",
                    defaultValue: "%@ 电量过低"
                ),
                name
            )
        }
        static func lowNoticeDetail(_ percent: Int, _ threshold: Int) -> String {
            // percent 保留入参，便于调用点不变；副标题只展示阈值，不做剩余时长估算。
            _ = percent
            return tipSampleLowDetail(threshold)
        }
        static func fullNoticeTitle(_ name: String) -> String {
            String(
                format: String(
                    localized: "battery.notice.full_title_format",
                    defaultValue: "%@ 已充满"
                ),
                name
            )
        }
        static var fullNoticeDetail: String {
            tr("battery.notice.full_detail", "电池已充满 · 建议拔除充电线缆")
        }
    }

    // MARK: - Peripheral tip（外设低电 / 满电 / 接入瞬时提示）

    enum PeripheralTip {
        static var widgetName: String { tr("peripheral_tip.widget.name", "外设提示") }
        static var widgetSummary: String {
            tr(
                "peripheral_tip.widget.summary",
                "低电、满电与接入经瞬时通知提示"
            )
        }

        static var lowToggle: String { tr("peripheral_tip.low.toggle", "低电量强提醒") }
        static var lowSubtitle: String {
            tr("peripheral_tip.low.subtitle", "当外设低于设定电量时展开灵动岛预警")
        }
        static var fullToggle: String { tr("peripheral_tip.full.toggle", "充满电提醒 (防过充)") }
        static var fullSubtitle: String {
            tr("peripheral_tip.full.subtitle", "达到 100% 满电时提示拔除充电线")
        }
        static var connectToggle: String { tr("peripheral_tip.connect.toggle", "接入提醒") }
        static var connectSubtitle: String {
            tr("peripheral_tip.connect.subtitle", "外设新连接时在灵动岛短暂提示")
        }

        static var previewLow: String { tr("peripheral_tip.preview.low", "低电") }
        static var previewFull: String { tr("peripheral_tip.preview.full", "满电") }
        static var previewConnect: String { tr("peripheral_tip.preview.connect", "接入") }
        static var previewConnectBadge: String {
            tr("peripheral_tip.preview.connect_badge", "已连接")
        }
        static var connectBadge: String { tr("peripheral_tip.connect.badge", "已连接") }
        static var tipSampleHeadphones: String {
            tr("peripheral_tip.sample.headphones", "AirPods Pro")
        }
        static var connectNoticeDetail: String {
            tr("peripheral_tip.connect.notice_detail", "设备已连接 · 点此查看电量")
        }
    }

    // MARK: - Mac battery tip（本机笔记本电池瞬时提示；与外设分通道）

    enum MacBattery {
        static var widgetName: String { tr("mac_battery.widget.name", "本机电池") }
        static var widgetSummary: String {
            tr(
                "mac_battery.widget.summary",
                "插电、满电、低电与拔电经瞬时通知提示；台式无内置电池时静默"
            )
        }

        static var lowThreshold: String { tr("mac_battery.low.threshold", "低电阈值") }
        static var lowThresholdSubtitle: String {
            tr("mac_battery.low.threshold_subtitle", "电量 ≤ 该百分比且未接电时提醒")
        }
        static var chargingTitle: String { tr("mac_battery.tip.charging_title", "充电中") }
        static var lowTitle: String { tr("mac_battery.tip.low_title", "电池电量低") }
        static var fullTitle: String { tr("mac_battery.tip.full_title", "已充满") }
        static var unplugTitle: String { tr("mac_battery.tip.unplug_title", "已拔掉电源") }
        static var chargingDetail: String {
            tr("mac_battery.tip.charging_detail", "本机电池开始充电")
        }
        static func lowDetail(_ percent: Int, _ threshold: Int) -> String {
            String(
                format: tr(
                    "mac_battery.tip.low_detail_format",
                    "本机电量 %d%%，已低于 %d%%"
                ),
                percent,
                threshold
            )
        }
        static var fullDetail: String {
            tr("mac_battery.tip.full_detail", "本机电池已充满")
        }
        static var unplugDetail: String {
            tr("mac_battery.tip.unplug_detail", "已改由电池供电")
        }

        static var previewCharging: String { tr("mac_battery.preview.charging", "插电") }
        static var previewFull: String { tr("mac_battery.preview.full", "满电") }
        static var previewLow: String { tr("mac_battery.preview.low", "低电") }
        static var previewUnplug: String { tr("mac_battery.preview.unplug", "拔电") }

        static var noBatteryTitle: String {
            tr("mac_battery.no_battery.title", "未检测到内置电池")
        }
        static var noBatterySubtitle: String {
            tr(
                "mac_battery.no_battery.subtitle",
                "台式 Mac 通常无内置电池，本项保持静默，不会上岛提示。"
            )
        }

    }

    // MARK: - Download complete（浏览器下载完成常驻）

    enum DownloadComplete {
        static var widgetName: String { tr("download_complete.widget.name", "浏览器下载") }
        static var widgetSummary: String {
            tr(
                "download_complete.widget.summary",
                "主流浏览器下载中上岛显示进度；完成后点按打开或在 Finder 中显示"
            )
        }
        static var doneBadge: String { tr("download_complete.badge.done", "下载完成") }
        static var openBadge: String { tr("download_complete.badge.open", "打开") }
        static var downloadingBadge: String {
            tr("download_complete.badge.downloading", "下载中")
        }
        /// 全岛/半岛进行中无可读文件名时的主文案（稿面英文 Download）。
        static var downloadingLabel: String {
            tr("download_complete.label.download", "Download")
        }
        /// 设置预览 Tab：并排半翼半岛样张。
        static var peninsulaPreviewStage: String {
            tr("download_complete.preview.peninsula", "半岛")
        }
        static var downloadingPlaceholderName: String {
            tr("download_complete.name.placeholder", "正在下载")
        }
        static var tapHint: String {
            tr("download_complete.a11y.tap_hint", "打开文件或在 Finder 中显示")
        }
        static var tapHintDownloading: String {
            tr("download_complete.a11y.tap_hint_downloading", "在 Finder 中显示下载中的文件")
        }
        static var quickActionsTitle: String {
            tr("download_complete.settings.quick_actions_title", "完成后的快速动作")
        }
        static var clickActionTitle: String {
            tr("download_complete.settings.click_title", "完成后的点按操作")
        }
        static var clickActionSubtitle: String {
            tr(
                "download_complete.settings.click_subtitle",
                "点击灵动岛通知胶囊主体时立即执行的默认指令"
            )
        }
        static var openDefaultApp: String {
            tr("download_complete.settings.open_default", "用默认 App 打开")
        }
        static var revealInFinder: String {
            tr("download_complete.settings.reveal_finder", "在 Finder 中显示")
        }
        /// 快捷键页行标题（无分区、无开关）。
        static var hotKeyTitle: String {
            tr("download_complete.hotkey_title", "打开下载")
        }
        static var shortcutTitle: String {
            tr("download_complete.settings.shortcut_title", "快捷键直达")
        }
        static var shortcutSubtitle: String {
            tr(
                "download_complete.settings.shortcut_subtitle",
                "下载完成 tip 驻留时可全局触发打开"
            )
        }
        static var shortcutChordTitle: String {
            tr("download_complete.settings.shortcut_chord_title", "按键组合")
        }
        static var shortcutChordSubtitle: String {
            tr(
                "download_complete.settings.shortcut_chord_subtitle",
                "点按后按下新的快捷键；需含 ⌘ / ⌥ / ⌃ / ⇧；驻留期间占用该组合"
            )
        }
    }

    // MARK: - System Focus tip（系统 Focus / 勿扰；与专注计时无关）

    enum SystemFocus {
        static var widgetName: String { tr("system_focus.widget.name", "系统专注模式") }
        static var widgetSummary: String {
            tr(
                "system_focus.widget.summary",
                "Focus / 勿扰开、关或切换时瞬时提示；与专注计时无关"
            )
        }

        static var openedBadge: String { tr("system_focus.badge.opened", "已打开") }
        static var closedBadge: String { tr("system_focus.badge.closed", "已关闭") }
        static func untilTime(_ time: String) -> String {
            String(format: tr("system_focus.badge.until_format", "直到 %@"), time)
        }

        static var previewOnUntil: String { tr("system_focus.preview.on_until", "已开（有结束）") }
        static var previewOnOpened: String { tr("system_focus.preview.on_opened", "已开（无结束）") }
        static var previewOff: String { tr("system_focus.preview.off", "已关闭") }

        static var fallbackDoNotDisturb: String {
            tr("system_focus.fallback.dnd", "勿扰模式")
        }
        static var fallbackWork: String { tr("system_focus.fallback.work", "工作") }
        static var fallbackPersonal: String { tr("system_focus.fallback.personal", "个人") }
        static var fallbackSleep: String { tr("system_focus.fallback.sleep", "睡眠") }
        static var fallbackDriving: String { tr("system_focus.fallback.driving", "驾驶") }
        static var fallbackFitness: String { tr("system_focus.fallback.fitness", "健身") }
        static var fallbackGaming: String { tr("system_focus.fallback.gaming", "游戏") }
        static var fallbackMindfulness: String { tr("system_focus.fallback.mindfulness", "正念") }
        static var fallbackReading: String { tr("system_focus.fallback.reading", "阅读") }
        static var fallbackGeneric: String { tr("system_focus.fallback.generic", "专注模式") }

        static var diskAccessTitle: String {
            tr("system_focus.disk.title", "完全磁盘访问")
        }
        static var diskAccessDesc: String {
            tr(
                "system_focus.disk.desc",
                "系统将 Focus 状态存在受保护目录。授权后 Ridge 才能读取模式名称、图标与结束时间。"
            )
        }
        static var diskAccessGrantedDesc: String {
            tr("system_focus.disk.granted", "已可读取系统 Focus 状态。")
        }
        static var diskAccessAllow: String {
            tr("system_focus.disk.allow", "打开完全磁盘访问")
        }
    }

    // MARK: - AirDrop 接收 tip（文件完成；D 档瞬时）

    // MARK: - Network / VPN tip（主路径与 VPN；非常驻网速页）

    enum NetworkLink {
        static var widgetName: String { tr("network_link.widget.name", "网络与 VPN") }
        static var widgetSummary: String {
            tr(
                "network_link.widget.summary",
                "Wi‑Fi / 以太网 / VPN 通断经瞬时通知提示；切换时抑制中间断开"
            )
        }

        static var wifiConnected: String { tr("network_link.tip.wifi_connected", "已连接 Wi‑Fi") }
        static func wifiConnectedNamed(_ ssid: String) -> String {
            String(
                format: tr("network_link.tip.wifi_connected_named_format", "已连接 Wi‑Fi · %@"),
                ssid
            )
        }
        static var wiredConnected: String { tr("network_link.tip.wired_connected", "已连接以太网") }
        static var vpnConnected: String { tr("network_link.tip.vpn_connected", "已连接 VPN") }
        static var wifiDisconnected: String { tr("network_link.tip.wifi_disconnected", "Wi‑Fi 已断开") }
        static var vpnDisconnected: String { tr("network_link.tip.vpn_disconnected", "VPN 已断开") }

        static var wifiShort: String { tr("network_link.short.wifi", "Wi‑Fi") }
        /// 稿面有线左翼标题（系统设置同款「以太网」）。
        static var wiredShort: String { tr("network_link.short.wired", "以太网") }
        /// 稿面 Wi‑Fi 断开左翼标题。
        static var offlineTitle: String { tr("network_link.short.offline", "离线") }
        static var vpnShort: String { tr("network_link.short.vpn", "VPN") }
        static var connectedBadge: String { tr("network_link.badge.connected", "已连接") }
        /// 稿面右翼断开文案（短）。
        static var disconnectedBadge: String { tr("network_link.badge.disconnected", "断开") }

        static var previewWifiConnected: String {
            tr("network_link.preview.wifi_connected", "已连 Wi‑Fi")
        }
        static var previewWiredConnected: String {
            tr("network_link.preview.wired_connected", "已连以太网")
        }
        static var previewVPNConnected: String {
            tr("network_link.preview.vpn_connected", "已连 VPN")
        }
        static var previewWifiDisconnected: String {
            tr("network_link.preview.wifi_disconnected", "Wi‑Fi 断开")
        }
        static var previewVPNDisconnected: String {
            tr("network_link.preview.vpn_disconnected", "VPN 断开")
        }

        static var locationAccessTitle: String {
            tr("network_link.location.title", "定位权限（Wi‑Fi 名称）")
        }
        static var locationAccessDesc: String {
            tr(
                "network_link.location.desc",
                "系统要求授权定位后才能读取当前 Wi‑Fi 名称；Ridge 不会用于追踪位置。"
            )
        }
        static var locationAccessDeniedDesc: String {
            tr(
                "network_link.location.denied_desc",
                "定位权限未开启，请在系统设置中允许 Ridge，以便显示 Wi‑Fi 名称。"
            )
        }
        static var locationAccessAllow: String {
            tr("network_link.location.allow", "允许定位并读取名称")
        }
    }

    // MARK: - Copied notice（复制成功瞬时提示）

    enum CopiedNotice {
        static var widgetName: String { tr("copied_notice.widget.name", "已复制") }
        static var widgetSummary: String {
            tr("copied_notice.widget.summary", "复制成功时在刘海右侧显示圆形微岛")
        }
        static var hapticTitle: String {
            tr("copied_notice.haptic.title", "触感反馈")
        }
        static var hapticSubtitle: String {
            tr(
                "copied_notice.haptic.subtitle",
                "灵动岛弹出「已复制」提示时，触控板提供轻微震动反馈"
            )
        }
    }

    // MARK: - Island notice（隐性瞬时通知，不进库）

    enum IslandNotice {
        static var widgetName: String { tr("island_notice.widget.name", "岛内通知") }
        static var widgetSummary: String {
            tr("island_notice.widget.summary", "通用瞬时通知（如监视结束），约三秒后收起")
        }
        static var endedHeadline: String { tr("island_notice.ended.headline", "进程已结束") }
        static var endedSuccessHeadline: String {
            tr("island_notice.ended.success_headline", "执行成功")
        }
        static var endedFailedHeadline: String {
            tr("island_notice.ended.failed_headline", "执行失败")
        }
        static func headline(for outcome: ProjectWatchOutcome) -> String {
            switch outcome {
            case .succeeded: return endedSuccessHeadline
            case .failed, .signaled: return endedFailedHeadline
            case .unknown: return endedHeadline
            }
        }
        static func accessibilityLabel(_ notice: ProjectWatchEndedNotice) -> String {
            notice.message
        }
    }

    // MARK: - Resource monitor

    enum ResourceMonitor {
        static var pageTitle: String { tr("resource_monitor.page_title", "RAM 监控与进程树") }
        static var pageSubtitle: String {
            tr(
                "resource_monitor.page_subtitle",
                "按 App 折叠子进程 · 高压时经岛内瞬时通知提示"
            )
        }
        static var sampleInterval: String { tr("resource_monitor.sample_interval", "指标 2s · 进程树 6s") }
        static var liveDispatch: String { tr("resource_monitor.live_dispatch", "Live Dispatch: 60 FPS") }
        static var criticalOverload: String {
            tr("resource_monitor.critical_overload", "严重超标")
        }
        static var engineReady: String { tr("resource_monitor.engine_ready", "引擎就绪") }
        /// 岛内 / 设置页：同一动作、同一文案。
        static var muteAlert: String { tr("resource_monitor.mute_alert", "免打扰（30m）") }
        /// 岛 tip 悬停：免打扰图标无障碍标签。
        static var muteTip: String { tr("resource_monitor.mute_tip", "免打扰") }
        static var mutedBanner: String { tr("resource_monitor.muted_banner", "已免打扰 30 分钟") }
        /// 岛 tip 左翼单位标签。
        static var ramTipLabel: String { tr("resource_monitor.ram_tip_label", "RAM") }
        static var requestPermission: String {
            tr("resource_monitor.request_permission", "申请权限")
        }
        static var permissionAccess: String {
            tr("resource_monitor.permission_access", "输入监控权限")
        }
        static var permissionAccessDesc: String {
            tr(
                "resource_monitor.permission_access_desc",
                "用于统计击键次数与专注活跃度"
            )
        }
        static var permissionGranted: String {
            tr("resource_monitor.permission_granted", "已授权")
        }
        static var permissionGrantedBanner: String {
            tr("resource_monitor.permission_granted_banner", "输入监控已授权，开始统计击键")
        }
        static var purgeButton: String { tr("resource_monitor.purge_button", "强制回收内存") }
        static var purgeShort: String { tr("resource_monitor.purge_short", "一键释放") }
        /// 岛 tip 悬停主按钮：打开进程树，由用户自选结束（禁止一键杀进程）。
        static var manageTip: String { tr("resource_monitor.manage_tip", "打开进程树") }
        static var purging: String { tr("resource_monitor.purging", "正在尽力回收内存…") }
        static var purgeNoChange: String {
            tr("resource_monitor.purge_no_change", "已尝试回收，用量未见明显下降")
        }
        static var purgeFailed: String {
            tr("resource_monitor.purge_failed", "回收失败（可能需要更高权限）")
        }
        static func purgeDone(_ bytes: UInt64) -> String {
            String(
                format: String(localized: "resource_monitor.purge_done_format", defaultValue: "已尽力回收约 %@"),
                byteString(bytes)
            )
        }

        static var ramCard: String { tr("resource_monitor.ram_card", "物理 RAM 占用") }
        static var swapCard: String { tr("resource_monitor.swap_card", "交换分区 Swap") }
        static var cpuCard: String { tr("resource_monitor.cpu_card", "CPU 总负载") }
        static var keystrokeCard: String { tr("resource_monitor.keystroke_card", "今日打字击键") }
        static var switchCard: String { tr("resource_monitor.switch_card", "窗口焦点切换") }
        static var keysUnit: String { tr("resource_monitor.keys_unit", "Keys") }
        static var switchesUnit: String { tr("resource_monitor.switches_unit", "次") }
        /// 焦点切换卡片右上角：标明主数字为今日累计。
        static var todayCumulative: String {
            tr("resource_monitor.today_cumulative", "今日累计")
        }
        static var highPressure: String { tr("resource_monitor.high_pressure", "内存高压") }
        static func thresholdHint(_ percent: Int) -> String {
            String(
                format: String(localized: "resource_monitor.threshold_hint_format", defaultValue: "危险阈值: %d%%"),
                percent
            )
        }
        static var swapPressureLow: String { tr("resource_monitor.swap_pressure_low", "交换压力较低") }
        /// Swap 落在 SSD 上，脚注按交换用量映射为 SSD 读写压力。
        static var ssdPressureLow: String {
            tr("resource_monitor.ssd_pressure_low", "SSD 读写压力: 较低")
        }
        static var ssdPressureMid: String {
            tr("resource_monitor.ssd_pressure_mid", "SSD 读写压力: 中等")
        }
        static var ssdPressureHigh: String {
            tr("resource_monitor.ssd_pressure_high", "SSD 读写压力: 偏高")
        }
        static func performanceCores(_ n: Int) -> String {
            String(
                format: String(localized: "resource_monitor.perf_cores_format", defaultValue: "%d核性能核心"),
                n
            )
        }
        static func chipTemp(_ chip: String, _ celsius: Double) -> String {
            String(
                format: String(
                    localized: "resource_monitor.chip_temp_format",
                    defaultValue: "%@ (%.0f℃)"
                ),
                chip,
                celsius
            )
        }
        static var keystrokePeakPlaceholder: String {
            tr("resource_monitor.keystroke_peak_placeholder", "峰值时段: —")
        }
        static func keystrokePeak(_ range: String) -> String {
            String(
                format: String(
                    localized: "resource_monitor.keystroke_peak_format",
                    defaultValue: "峰值时段: %@"
                ),
                range
            )
        }
        /// 焦点切换：0～80 良好，81～180 中等，>180 高频（次/小时）。
        static var focusLevelGood: String {
            tr("resource_monitor.focus_level_good", "专注良好")
        }
        static var focusLevelMid: String {
            tr("resource_monitor.focus_level_mid", "专注中等")
        }
        static var focusLevelBusy: String {
            tr("resource_monitor.focus_level_busy", "高频切换")
        }
        static func focusSwitchFootnote(_ perHour: Int, _ level: String) -> String {
            String(
                format: String(
                    localized: "resource_monitor.focus_switch_footnote_format",
                    defaultValue: "平均每小时 %d 次 · %@"
                ),
                perHour,
                level
            )
        }
        static var topAppsTitle: String { tr("resource_monitor.top_apps_title", "Top 5 吃 RAM 巨无霸") }
        /// 收起 Top App 下已展开的子进程树。
        static var collapseHierarchy: String {
            tr("resource_monitor.collapse_hierarchy", "折叠层级视图")
        }
        static var sortByRSS: String {
            tr("resource_monitor.sort_by_rss", "排序: 物理内存占用 (RSS)")
        }
        static func childCount(_ n: Int) -> String {
            String(
                format: String(localized: "resource_monitor.child_count_format", defaultValue: "%d 个子进程"),
                n
            )
        }
        static var kill: String { tr("resource_monitor.kill", "结束") }
        static var killNotFound: String { tr("resource_monitor.kill_not_found", "进程已不存在") }
        static var killProtected: String {
            tr("resource_monitor.kill_protected", "受保护进程，无法结束")
        }
        static var killPermissionDenied: String {
            tr("resource_monitor.kill_permission_denied", "权限不足，无法结束该进程")
        }
        static func killOther(_ detail: String) -> String {
            String(
                format: String(localized: "resource_monitor.kill_other_format", defaultValue: "结束失败：%@"),
                detail
            )
        }
        static func killedBanner(_ name: String) -> String {
            String(
                format: String(localized: "resource_monitor.killed_banner_format", defaultValue: "已结束 %@"),
                name
            )
        }
        static var unknownApp: String { tr("resource_monitor.unknown_app", "未知应用") }
        static var emptyTop: String { tr("resource_monitor.empty_top", "暂无第三方 App 占用数据") }
        static var behaviorTitle: String { tr("resource_monitor.behavior_title", "24 小时专注时间线") }
        static var behaviorHint: String {
            tr(
                "resource_monitor.behavior_hint",
                "全天候无感记录应用驻留专注度、人机交互空闲节拍与击键脉冲。"
            )
        }
        static var focusDistribution: String {
            tr("resource_monitor.focus_distribution", "24h 工作专注/空闲时序带")
        }
        static func focusWindowRange(_ start: Date) -> String {
            String(
                format: String(
                    localized: "resource_monitor.focus_window_range_format",
                    defaultValue: "%@ - 现在"
                ),
                focusClock(start)
            )
        }
        static var focusTickNow: String { tr("resource_monitor.focus_tick_now", "现在") }
        static func focusClock(_ date: Date) -> String {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "HH:mm"
            return f.string(from: date)
        }
        static var focusRankTitle: String {
            tr("resource_monitor.focus_rank_title", "应用聚焦驻留排行")
        }
        static var focusRankBadge: String {
            tr("resource_monitor.focus_rank_badge", "系统级真实事件")
        }
        static var focusTodayTotalLabel: String {
            tr("resource_monitor.focus_today_total_label", "今日专注累计: ")
        }
        static func focusSharePercent(_ percent: Double) -> String {
            String(
                format: String(localized: "resource_monitor.focus_share_format", defaultValue: "%.0f%% 驻留"),
                percent
            )
        }
        static var focusMetricKeys: String { tr("resource_monitor.focus_metric_keys", "击键") }
        static var focusMetricSwitches: String { tr("resource_monitor.focus_metric_switches", "切换") }
        static var focusMetricAverage: String { tr("resource_monitor.focus_metric_average", "平均单次") }
        static var focusMetricLongest: String { tr("resource_monitor.focus_metric_longest", "最长连续") }
        static func focusKeystrokeCount(_ n: Int) -> String {
            let f = NumberFormatter()
            f.numberStyle = .decimal
            let body = f.string(from: NSNumber(value: n)) ?? "\(n)"
            return String(
                format: String(localized: "resource_monitor.focus_keys_count_format", defaultValue: "%@ 次"),
                body
            )
        }
        static func focusSwitchCount(_ n: Int) -> String {
            String(
                format: String(localized: "resource_monitor.focus_switch_count_format", defaultValue: "%d 次"),
                n
            )
        }
        /// 平均单次：分钟一位小数，如 `5.0 分`。
        static func focusAverageMinutes(_ seconds: TimeInterval) -> String {
            let minutes = max(0, seconds / 60.0)
            return String(
                format: String(localized: "resource_monitor.focus_avg_min_format", defaultValue: "%.1f 分"),
                minutes
            )
        }
        static var focusCategoryBrowser: String {
            tr("resource_monitor.focus_category_browser", "网页浏览器")
        }
        static var focusCategoryIDE: String {
            tr("resource_monitor.focus_category_ide", "开发工具")
        }
        static var focusCategoryTerminal: String {
            tr("resource_monitor.focus_category_terminal", "终端命令行")
        }
        static var focusCategoryOther: String {
            tr("resource_monitor.focus_category_other", "其他应用")
        }
        static var focusCategorySystemIdle: String {
            tr("resource_monitor.focus_category_system_idle", "系统空闲")
        }
        /// `loginwindow`：合盖 / 锁屏 / 登录界面。
        static var focusNameLoginWindow: String {
            tr("resource_monitor.focus_name_loginwindow", "锁屏与待机")
        }
        static var focusNameScreenSaver: String {
            tr("resource_monitor.focus_name_screensaver", "屏幕保护程序")
        }
        static var focusNameDock: String {
            tr("resource_monitor.focus_name_dock", "程序坞")
        }
        static var focusNameSystemUI: String {
            tr("resource_monitor.focus_name_system_ui", "系统菜单栏")
        }
        static var focusNameSystemProcess: String {
            tr("resource_monitor.focus_name_system_process", "系统进程")
        }
        static var focusEmptyRank: String {
            tr("resource_monitor.focus_empty_rank", "今日尚无应用驻留记录")
        }
        static var heatmapTitle: String {
            tr("resource_monitor.heatmap_title", "本年研发击键热力")
        }
        /// 热力格悬停：`11月3日`。
        static func heatmapDayLabel(month: Int, day: Int) -> String {
            String(
                format: String(localized: "resource_monitor.heatmap_day_format", defaultValue: "%d月%d日"),
                month,
                day
            )
        }
        /// 年累计紧凑数：≥1B → `1.2B`；≥1M → `4.2M`（含远超百万）；≥1K → `12.3K`；否则原数。
        static func yearKeys(_ n: Int) -> String {
            let compact: String
            if n >= 1_000_000_000 {
                compact = String(format: "%.1fB", Double(n) / 1_000_000_000.0)
            } else if n >= 1_000_000 {
                compact = String(format: "%.1fM", Double(n) / 1_000_000.0)
            } else if n >= 1_000 {
                compact = String(format: "%.1fK", Double(n) / 1_000.0)
            } else {
                compact = "\(n)"
            }
            return String(
                format: String(localized: "resource_monitor.year_keys_format", defaultValue: "年累计 %@ 键"),
                compact
            )
        }
        static func activeStreak(_ days: Int) -> String {
            String(
                format: String(localized: "resource_monitor.active_streak_format", defaultValue: "连续活跃: %d 天"),
                days
            )
        }
        static var heatLow: String { tr("resource_monitor.heat_low", "低活跃") }
        static var heatHigh: String { tr("resource_monitor.heat_high", "高负荷") }
        static var alertPolicyTitle: String {
            tr("resource_monitor.alert_policy_title", "自动化告警策略：RAM 过载")
        }
        static var alertActive: String { tr("resource_monitor.alert_active", "已开启") }
        static var alertInactive: String { tr("resource_monitor.alert_inactive", "已关闭") }
        static var alertPolicyBeforeThreshold: String {
            tr("resource_monitor.alert_policy_before_threshold", "当 RAM 超过")
        }
        static func alertPolicyAfterThreshold(_ gb: Double) -> String {
            String(
                format: String(
                    localized: "resource_monitor.alert_policy_after_threshold_format",
                    defaultValue: "%% 时，经岛内瞬时通知提示，并点名占用最高的 App（参考单 App %.0f GB）。"
                ),
                gb
            )
        }
        static var ramThresholdField: String {
            tr("resource_monitor.ram_threshold_field", "RAM 告警阈值")
        }
        static var alertToggle: String { tr("resource_monitor.alert_toggle", "启用自动化告警") }
        static var keystrokeNeedPermission: String {
            tr("resource_monitor.keystroke_need_permission", "未获输入监控权限，击键暂为 0")
        }
        static func noticeTitle(_ usedBytes: UInt64) -> String {
            String(
                format: String(localized: "resource_monitor.notice_title_format", defaultValue: "RAM 警告: %@"),
                byteString(usedBytes)
            )
        }
        static func noticeSubtitle(_ app: String, _ bytes: UInt64) -> String {
            String(
                format: String(
                    localized: "resource_monitor.notice_subtitle_format",
                    defaultValue: "%@ 占用 %@"
                ),
                app,
                byteString(bytes)
            )
        }
        static func processesMonitored(_ monitored: Int, _ kernelHosted: Int) -> String {
            String(
                format: String(
                    localized: "resource_monitor.processes_monitored_format",
                    defaultValue: "已监控进程总量: %d / 系统内核托管 %d"
                ),
                monitored,
                kernelHosted
            )
        }
        /// 焦点驻留展示：按分钟四舍五入；有驻留但不足 0.5 分钟仍显示 1m，避免长期「0m」。
        static func durationHours(_ seconds: TimeInterval) -> String {
            guard seconds > 0 else {
                return String(
                    format: String(localized: "resource_monitor.duration_m_format", defaultValue: "%dm"),
                    0
                )
            }
            var minutes = Int((seconds / 60.0).rounded())
            if minutes == 0 { minutes = 1 }
            let h = minutes / 60
            let m = minutes % 60
            if h > 0 {
                return String(
                    format: String(localized: "resource_monitor.duration_hm_format", defaultValue: "%dh %dm"),
                    h,
                    m
                )
            }
            return String(
                format: String(localized: "resource_monitor.duration_m_format", defaultValue: "%dm"),
                m
            )
        }

        private static func byteString(_ bytes: UInt64) -> String {
            ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .memory)
        }

        /// 岛 tip 右翼紧凑用量：`4.1G` / `512M`。
        static func tipMemory(_ bytes: UInt64) -> String {
            let gb = Double(bytes) / (1024 * 1024 * 1024)
            if gb >= 1 {
                return String(format: "%.1fG", gb)
            }
            let mb = Double(bytes) / (1024 * 1024)
            return String(format: "%.0fM", max(mb, 1))
        }

        static func tipPercent(_ percent: Double) -> String {
            String(format: "%.0f%%", percent.rounded())
        }
    }

    // MARK: - Focus Timer（专注计时）

    enum FocusTimer {
        static var widgetName: String { tr("focus_timer.widget.name", "专注计时") }
        static var widgetSummary: String {
            tr("focus_timer.widget.summary", "选时起钟、计时待命与加时收拢，常驻灵动岛")
        }

        static var phaseStandby: String { tr("focus_timer.phase.standby", "待命") }
        static var phasePicking: String { tr("focus_timer.phase.picking", "选时") }
        static var phaseRunning: String { tr("focus_timer.phase.running", "计时中") }
        static var phaseOvertime: String { tr("focus_timer.phase.overtime", "加时中") }
        static var phaseCountUp: String { tr("focus_timer.phase.count_up", "正计时") }
        static var phaseCompleted: String { tr("focus_timer.phase.completed", "完成") }
        static var tabBadgeCustom: String { tr("focus_timer.tab.badge_custom", "自选") }
        static var tabBadgeSummary: String { tr("focus_timer.tab.badge_summary", "总结") }

        static var focusing: String { tr("focus_timer.focusing", "专注中") }
        static var overtimeBadge: String { tr("focus_timer.overtime_badge", "加时中") }
        static var pickingTitle: String {
            tr("focus_timer.picking.title", "设定专注时长并起钟")
        }
        static var pickingHint: String {
            tr("focus_timer.picking.hint", "快捷预设 或 自选分钟")
        }
        static var start: String { tr("focus_timer.start", "开始计时") }
        /// 选时态：自定义起钟一侧标注。
        static var countdownMode: String { tr("focus_timer.mode.countdown", "倒计时") }
        /// 选时态：正计时入口按钮。
        static var countUpMode: String { tr("focus_timer.mode.count_up", "正计时") }
        static var countUpSessionTitle: String {
            tr("focus_timer.count_up_session_title", "正计时专注")
        }
        static var pause: String { tr("focus_timer.pause", "暂停") }
        static var resume: String { tr("focus_timer.resume", "继续") }
        static var paused: String { tr("focus_timer.paused", "已暂停") }
        static var remaining: String { tr("focus_timer.remaining", "剩余") }
        static var finishEarly: String { tr("focus_timer.finish_early", "结束") }
        static var finishDone: String { tr("focus_timer.finish_done", "完成收工") }
        /// 终局按钮：把用户填入的标题写回已入库记录。
        static var saveRecord: String { tr("focus_timer.save_record", "完成命名") }
        static var completedTitle: String {
            tr("focus_timer.completed.title", "计时完成")
        }
        static var autoArchivedBadge: String {
            tr("focus_timer.auto_archived_badge", "已自动归档")
        }
        static var notePlaceholder: String {
            tr("focus_timer.note_placeholder", "添加备注…")
        }
        /// 终局加时旁注，如 `(+1m)`。
        static func completedOvertimeParen(_ minutes: Int) -> String {
            String(format: tr("focus_timer.completed_overtime_paren_format", "(+%dm)"), minutes)
        }
        static var defaultTimeNameHint: String {
            tr("focus_timer.default_time_name_hint", "默认按时间命名")
        }
        static var customSessionTitle: String {
            tr("focus_timer.custom_session_title", "自定义专注")
        }
        static var previewNote: String {
            tr("focus_timer.preview_note", "排查异步死锁并重构")
        }

        static func presetChip(minutes: Int, title: String) -> String {
            String(format: tr("focus_timer.preset_chip_format", "%dm %@"), minutes, title)
        }
        static func presetMinutesChip(_ minutes: Int) -> String {
            String(format: tr("focus_timer.preset_minutes_chip_format", "%dm"), minutes)
        }
        static var minutesAbbrev: String {
            tr("focus_timer.minutes_abbrev", "m")
        }
        static func plannedLabel(_ minutes: Int) -> String {
            String(format: tr("focus_timer.planned_format", "总设 %dm"), minutes)
        }
        static func elapsedLabel(_ clock: String) -> String {
            String(format: tr("focus_timer.elapsed_format", "已过 %@"), clock)
        }
        static func extendChip(_ minutes: Int) -> String {
            String(format: tr("focus_timer.extend_chip_format", "+%dm"), minutes)
        }
        static func extendAgain(_ minutes: Int) -> String {
            String(format: tr("focus_timer.extend_again_format", "微调 +%dm"), minutes)
        }
        static func overtimeAdded(_ minutes: Int) -> String {
            String(format: tr("focus_timer.overtime_added_format", "+%dm 顺延"), minutes)
        }
        static func totalPlanned(_ minutes: Int) -> String {
            String(format: tr("focus_timer.total_planned_format", "总计 %dm"), minutes)
        }
        static func baseMinutes(_ minutes: Int) -> String {
            String(format: tr("focus_timer.base_minutes_format", "基础 %dm"), minutes)
        }
        static func overtimeMinutesLabel(_ minutes: Int) -> String {
            String(format: tr("focus_timer.overtime_minutes_format", "顺延 %dm"), minutes)
        }
        static func totalFocus(_ minutes: Int) -> String {
            String(format: tr("focus_timer.total_focus_format", "总专注 %dm"), minutes)
        }

        static var presetSprint: String { tr("focus_timer.preset.sprint", "短时冲刺") }
        static var presetSprintHint: String { tr("focus_timer.preset.sprint_hint", "快速同步与收口") }
        static var presetTomato: String { tr("focus_timer.preset.tomato", "标准专注") }
        static var presetTomatoHint: String { tr("focus_timer.preset.tomato_hint", "半小时专注块") }
        static var presetDeep: String { tr("focus_timer.preset.deep", "深度专注") }
        static var presetDeepHint: String { tr("focus_timer.preset.deep_hint", "沉浸编码攻关") }
        static var presetLong: String { tr("focus_timer.preset.long", "长跑冲刺") }
        static var presetLongHint: String { tr("focus_timer.preset.long_hint", "大块心流时段") }
        static var presetBreak: String { tr("focus_timer.preset.break", "短息调养") }
        static var presetBreakHint: String { tr("focus_timer.preset.break_hint", "远眺补水拉伸") }

        static var overviewTitle: String {
            tr("focus_timer.overview.title", "今日专注概览")
        }
        static var overviewTodayStats: String {
            tr("focus_timer.overview.today_stats", "今日统计")
        }
        static var overviewTodayTotal: String {
            tr("focus_timer.overview.today_total", "今日累计")
        }
        static var overviewTimesUnit: String {
            tr("focus_timer.overview.times_unit", "次")
        }
        static var overviewFocusHours: String {
            tr("focus_timer.overview.focus_hours", "今日专注工时")
        }
        static var overviewMinutesUnit: String {
            tr("focus_timer.overview.minutes_unit", "分钟")
        }
        static var overviewFocusHint: String {
            tr("focus_timer.overview.focus_hint", "专注时长核心聚焦")
        }
        static var overviewOvertimeSprint: String {
            tr("focus_timer.overview.overtime_sprint", "顺延冲刺")
        }
        static var overviewFooterHint: String {
            tr("focus_timer.overview.footer_hint", "专注数据随计时实时更新")
        }
        static var overviewFocusMode: String {
            tr("focus_timer.overview.focus_mode", "专注模式")
        }
        static var presetsResetDefaults: String {
            tr("focus_timer.presets.reset_defaults", "重置默认")
        }

        static var colPreset: String { tr("focus_timer.col.preset", "预设标准倒计时") }
        static var colCustom: String { tr("focus_timer.col.custom", "自定义自由倒计时") }
        static var colOvertime: String { tr("focus_timer.col.overtime", "深度加时与顺延冲刺") }
        static func todayCompletedCount(_ count: Int) -> String {
            String(format: tr("focus_timer.col.today_completed_format", "今日已完成 %d 次"), count)
        }
        /// 三栏角标（对齐稿面：N 轮记录 / 自由输入 N 轮 / N 轮顺延）。
        static func colPresetBadge(_ count: Int) -> String {
            String(format: tr("focus_timer.col.preset_badge_format", "%d 轮记录"), count)
        }
        static func colCustomBadge(_ count: Int) -> String {
            String(format: tr("focus_timer.col.custom_badge_format", "自由输入 %d 轮"), count)
        }
        static func colOvertimeBadge(_ count: Int) -> String {
            String(format: tr("focus_timer.col.overtime_badge_format", "%d 轮顺延"), count)
        }
        /// 设置看板：左倒计时 / 右正计时。
        static var historyCountdownTitle: String {
            tr("focus_timer.history.countdown_title", "倒计时")
        }
        static func historyCountdownBadge(_ count: Int) -> String {
            String(format: tr("focus_timer.history.countdown_badge_format", "%d 条"), count)
        }
        static var historyCountUpTitle: String {
            tr("focus_timer.history.count_up_title", "正计时")
        }
        static func historyCountUpBadge(_ count: Int) -> String {
            String(format: tr("focus_timer.history.count_up_badge_format", "共 %d 轮"), count)
        }
        static var historyCountUpStopwatchBadge: String {
            tr("focus_timer.history.count_up_stopwatch_badge", "秒表")
        }
        static var historyEmptyCountdownTitle: String {
            tr("focus_timer.history_empty.countdown_title", "今日暂无倒计时记录")
        }
        static var historyEmptyCountdownHint: String {
            tr("focus_timer.history_empty.countdown_hint", "完成一次计时后自动在此归档")
        }
        static var historyEmptyCountUpTitle: String {
            tr("focus_timer.history_empty.count_up_title", "今日暂无正计时记录")
        }
        static var historyEmptyCountUpHint: String {
            tr("focus_timer.history_empty.count_up_hint", "点选时岛「正计时」起钟后在此归档")
        }
        static var historyEmptyPresetTitle: String {
            tr("focus_timer.history_empty.preset_title", "今日暂无预设倒计时记录")
        }
        static var historyEmptyPresetHint: String {
            tr("focus_timer.history_empty.preset_hint", "开始倒计时后自动在此归档")
        }
        static var historyEmptyCustomTitle: String {
            tr("focus_timer.history_empty.custom_title", "今日暂无自由倒计时记录")
        }
        static var historyEmptyCustomHint: String {
            tr("focus_timer.history_empty.custom_hint", "单次自定义时长记录将展示在此")
        }
        static var historyEmptyOvertimeTitle: String {
            tr("focus_timer.history_empty.overtime_title", "今日尚未产生顺延加时")
        }
        static var historyEmptyOvertimeHint: String {
            tr("focus_timer.history_empty.overtime_hint", "计时结束后的专注顺延时长将在此统计")
        }
        static var onTime: String { tr("focus_timer.on_time", "准时扣响") }
        static var customPrecision: String {
            tr("focus_timer.custom_precision", "自定精度 ±0s")
        }
        static func achievePercent(_ value: Int) -> String {
            String(format: tr("focus_timer.achieve_percent_format", "达成 %d%%"), value)
        }
        /// 看板左上角：用户开钟时点选的计划时长（如 05m / 25m）。
        static func badgePlannedMinutes(_ minutes: Int) -> String {
            String(format: tr("focus_timer.badge.planned_minutes_format", "%02dm"), minutes)
        }
        /// 顺延栏左下角加时（如 +10m）。
        static func overtimePlusMinutes(_ minutes: Int) -> String {
            String(format: tr("focus_timer.overtime_plus_format", "+%dm"), minutes)
        }
        static func badgeTomato(_ n: Int) -> String {
            String(format: tr("focus_timer.badge.tomato_format", "专注 #%02d"), n)
        }
        static func badgeBreak(_ n: Int) -> String {
            String(format: tr("focus_timer.badge.break_format", "短息 #%02d"), n)
        }
        static func badgeLong(_ n: Int) -> String {
            String(format: tr("focus_timer.badge.long_format", "长跑 #%02d"), n)
        }
        static func badgeCustom(_ minutes: Int) -> String {
            String(format: tr("focus_timer.badge.custom_format", "键入 %dm"), minutes)
        }
        static func badgeOvertime(_ minutes: Int) -> String {
            String(format: tr("focus_timer.badge.overtime_format", "+%dm 顺延"), minutes)
        }
        static func overtimeBreakdown(planned: Int, overtime: Int) -> String {
            String(
                format: tr("focus_timer.overtime_breakdown_format", "原定 %dm + 顺延 %dm"),
                planned,
                overtime
            )
        }
        static func baseline(_ minutes: Int) -> String {
            String(format: tr("focus_timer.baseline_format", "基准线 (%dm)"), minutes)
        }
        static func flowExtend(_ minutes: Int) -> String {
            String(format: tr("focus_timer.flow_extend_format", "+%dm (心流延伸)"), minutes)
        }
        static var untitled: String { tr("focus_timer.untitled", "未命名专注") }
        static var fillTitleAction: String {
            tr("focus_timer.fill_title_action", "+ 补填事项名称")
        }
        static var fillTitlePlaceholder: String {
            tr("focus_timer.fill_title_placeholder", "输入事项名称…")
        }
        static var saveTitle: String { tr("focus_timer.save_title", "保存") }
        static var statusPendingFill: String {
            tr("focus_timer.status_pending_fill", "状态 A 待填")
        }
        static var endedEarlyStatus: String {
            tr("focus_timer.ended_early_status", "提前结束")
        }
        static var finishedOnTimeStatus: String {
            tr("focus_timer.finished_on_time_status", "准时结束")
        }
        static var statusEditing: String {
            tr("focus_timer.status_editing", "状态 B: 输入保存中")
        }
        static var quickTagReview: String { tr("focus_timer.quick_tag.review", "需求评审") }
        static var quickTagBug: String { tr("focus_timer.quick_tag.bug", "排查Bug") }
        static var quickTagDeep: String { tr("focus_timer.quick_tag.deep", "技术攻关") }
        static var escToClose: String {
            tr("focus_timer.esc_to_close", "支持 Esc 键原位关闭")
        }
        static func timeRange(_ start: String, _ end: String) -> String {
            String(format: tr("focus_timer.time_range_format", "开始: %@ - 结束: %@"), start, end)
        }
        static var presetsTitle: String {
            tr("focus_timer.presets.title", "预设标准倒计时配置")
        }
        static var presetsSubtitle: String {
            tr("focus_timer.presets.subtitle", "维护灵动岛快捷选择与标准轮次的默认档位")
        }
        static func presetsSlotCount(_ count: Int) -> String {
            String(format: tr("focus_timer.presets.slot_count_format", "%d 档位"), count)
        }
        static var extendStep: String {
            tr("focus_timer.extend_step", "每次加时步长")
        }
        static var extendStepShort: String {
            tr("focus_timer.extend_step_short", "顺延步长")
        }
        static func extendStepChip(_ minutes: Int) -> String {
            String(format: tr("focus_timer.extend_step_chip_format", "+%dm"), minutes)
        }
        static func presetAdjustMinus(_ step: Int) -> String {
            String(format: tr("focus_timer.preset_adjust_minus_format", "-%d"), step)
        }
        static func presetAdjustPlus(_ step: Int) -> String {
            String(format: tr("focus_timer.preset_adjust_plus_format", "+%d"), step)
        }
    }

    // MARK: - Island Test Lab（DEBUG 文案；Release 侧栏无入口，字符串可留）

    enum TestLab {
        static var sidebarTitle: String { tr("test_lab.sidebar", "岛测试台") }
        static var pageTitle: String { tr("test_lab.page_title", "岛测试台") }
        static var pageSubtitle: String {
            tr(
                "test_lab.page_subtitle",
                "仅本地 DEBUG 可见。按组件分卡：样张与调试操作同卡；点击样张投真岛。正式包无此页。"
            )
        }

        static var sectionStates: String { tr("test_lab.section.states", "上岛状态") }
        static var sectionTools: String { tr("test_lab.section.tools", "调试工具") }

        static var aiTitle: String { tr("test_lab.ai.title", "AI 额度") }
        static var aiSubtitle: String {
            tr("test_lab.ai.subtitle", "三阶额度 tip；与设置阈值同款形态。")
        }
        static var moveTitle: String { tr("test_lab.move.title", "久坐提醒") }
        static var moveSubtitle: String {
            tr("test_lab.move.subtitle", "触阈后的起身 tip，直接投递样张。")
        }
        static var ramTitle: String { tr("test_lab.ram.title", "RAM 高压") }
        static var ramSubtitle: String {
            tr("test_lab.ram.subtitle", "内存压力 tip（双翼 flush）。")
        }
        static var captureTitle: String { tr("test_lab.capture.title", "取色 / OCR / 已复制") }
        static var captureSubtitle: String {
            tr("test_lab.capture.subtitle", "引导 tip 与「已复制」圆岛；取色 / OCR 需手动收。")
        }
        static var worldStocksTitle: String { tr("test_lab.world_stocks.title", "世界时钟 / 股价") }
        static var worldStocksSubtitle: String {
            tr("test_lab.world_stocks.subtitle", "展开对应内容面板。")
        }

        static var meetingSampleTip: String { tr("test_lab.meeting.sample_tip", "样张上岛（不写日历）") }
        static var processTipSignal: String { tr("test_lab.process.tip_signal", "直接投递信号 tip") }
        static var focusEnterPicking: String { tr("test_lab.focus.enter_picking", "进入选时") }
        static var tipMove: String { tr("test_lab.tip.move", "久坐 tip") }
        static var tipRAM: String { tr("test_lab.tip.ram", "RAM tip") }
        static var tipDismissManual: String { tr("test_lab.tip.dismiss_manual", "收起取色/OCR") }
        static var galleryTapHint: String {
            tr("test_lab.gallery.tap_hint", "点击样张即可投递到真岛。")
        }

        static var clearAllTitle: String { tr("test_lab.clear_all.title", "清除测试数据") }
        static var clearAllSubtitle: String {
            tr(
                "test_lab.clear_all.subtitle",
                "撤掉岛上 tip、假媒体、外设注入、进程监视、测试日历会议，并复位专注与 tip 时长覆盖。"
            )
        }
        static var clearAllAction: String { tr("test_lab.clear_all.action", "一键清除全部测试数据") }
        static var statusClearedAll: String {
            tr("test_lab.status.cleared_all", "已清除测试数据")
        }

        static var tipDurationTitle: String { tr("test_lab.tip.title", "提示停留时间") }
        static var tipDurationSubtitle: String {
            tr(
                "test_lab.tip.subtitle",
                "仅覆盖瞬时 D tip 默认约 3 秒；不影响浏览器下载常驻、会议与已复制。"
            )
        }
        static var tipOverrideSwitch: String { tr("test_lab.tip.override", "启用时长覆盖") }
        static var tipOverrideHint: String {
            tr(
                "test_lab.tip.override_hint",
                "关闭后恢复默认 3 秒；下载完成态仍固定约 3 秒，不受此项影响。"
            )
        }
        static var tipSecondsLabel: String { tr("test_lab.tip.seconds", "停留秒数") }
        static var tipReset: String { tr("test_lab.tip.reset", "恢复默认 3 秒") }

        static var mediaTitle: String { tr("test_lab.media.title", "媒体") }
        static var mediaSubtitle: String {
            tr("test_lab.media.subtitle", "待命 / 展开两态上岛；可开关假「正在播放」。")
        }
        static var mediaFakeOn: String { tr("test_lab.media.on", "开启假播放") }
        static var mediaFakeOff: String { tr("test_lab.media.off", "关闭假播放") }

        static var focusTitle: String { tr("test_lab.focus.title", "专注") }
        static var focusSubtitle: String {
            tr(
                "test_lab.focus.subtitle",
                "倒计时与正计时分开测；各自可加分/加时快进。"
            )
        }
        static var focusSharedSection: String {
            tr("test_lab.focus.shared_section", "共用")
        }
        static var focusCountdownSection: String {
            tr("test_lab.focus.countdown_section", "倒计时")
        }
        static var focusCountdownTools: String {
            tr("test_lab.focus.countdown_tools", "倒计时 · 加时工具")
        }
        static var focusCountUpSection: String {
            tr("test_lab.focus.count_up_section", "正计时")
        }
        static var focusCountUpTools: String {
            tr("test_lab.focus.count_up_tools", "正计时 · 加时工具")
        }
        static var focusEnterRunning: String { tr("test_lab.focus.enter_running", "进入计时 25m") }
        static var focusEnterOvertime: String { tr("test_lab.focus.enter_overtime", "进入加时") }
        static var focusEnterCompleted: String { tr("test_lab.focus.enter_completed", "进入终局") }
        static var focusAdvance1m: String { tr("test_lab.focus.advance_1m", "快进 +1 分") }
        static var focusAdvance5m: String { tr("test_lab.focus.advance_5m", "快进 +5 分") }
        static var focusRemain1m: String { tr("test_lab.focus.remain_1m", "跳到还剩 1 分") }
        static var focusJumpEnd: String { tr("test_lab.focus.jump_end", "跳到结束") }
        static var focusJumpOvertime: String { tr("test_lab.focus.jump_overtime", "跳进加时") }
        static var focusCountUpEnterZero: String {
            tr("test_lab.focus.count_up_enter_zero", "正计时 · 从 0")
        }
        static var focusCountUpEnterMMSS: String {
            tr("test_lab.focus.count_up_enter_mmss", "正计时 · 分秒档")
        }
        static var focusCountUpEnterHHMMSS: String {
            tr("test_lab.focus.count_up_enter_hhmmss", "正计时 · 时分秒档")
        }
        static var focusCountUpAdvance1m: String {
            tr("test_lab.focus.count_up_advance_1m", "正计时 +1 分")
        }
        static var focusCountUpAdvance5m: String {
            tr("test_lab.focus.count_up_advance_5m", "正计时 +5 分")
        }
        static var focusCountUpAdvance1h: String {
            tr("test_lab.focus.count_up_advance_1h", "正计时 +1 时")
        }
        static var focusCountUpPause: String {
            tr("test_lab.focus.count_up_pause", "暂停 / 继续")
        }
        static var focusCountUpFinish: String {
            tr("test_lab.focus.count_up_finish", "结束正计时")
        }

        static func statusFocusRunning(_ minutes: Int) -> String {
            String(format: tr("test_lab.status.focus_running_format", "专注：已进入计时 %d 分"), minutes)
        }
        static var statusFocusOvertime: String { tr("test_lab.status.focus_overtime", "专注：已进入加时") }
        static var statusFocusCompleted: String { tr("test_lab.status.focus_completed", "专注：已进入终局") }
        static func statusFocusAdvance(_ minutes: Int) -> String {
            String(format: tr("test_lab.status.focus_advance_format", "专注：快进 %d 分"), minutes)
        }
        static func statusFocusRemain(_ seconds: Int) -> String {
            String(format: tr("test_lab.status.focus_remain_format", "专注：跳到还剩 %d 秒"), seconds)
        }
        static var statusFocusEnded: String { tr("test_lab.status.focus_ended", "专注：已跳到结束") }
        static var statusFocusPicking: String { tr("test_lab.status.focus_picking", "专注：已进入选时") }
        static var statusFocusStandby: String { tr("test_lab.status.focus_standby", "专注：已进入待命（收起）") }
        static var statusFocusCountUp: String {
            tr("test_lab.status.focus_count_up", "专注：已进入正计时")
        }
        static func statusFocusCountUpAdvance(_ minutes: Int) -> String {
            String(
                format: tr("test_lab.status.focus_count_up_advance_format", "正计时：加 %d 分"),
                minutes
            )
        }
        static func statusFocusCountUpAdvanceHours(_ hours: Int) -> String {
            String(
                format: tr("test_lab.status.focus_count_up_advance_hours_format", "正计时：加 %d 时"),
                hours
            )
        }
        static var statusFocusCountUpPaused: String {
            tr("test_lab.status.focus_count_up_paused", "正计时：已暂停")
        }
        static var statusFocusCountUpResumed: String {
            tr("test_lab.status.focus_count_up_resumed", "正计时：已继续")
        }

        static var meetingTitle: String { tr("test_lab.meeting.title", "会议") }
        static var meetingSubtitle: String {
            tr(
                "test_lab.meeting.subtitle",
                "三态样张直接上岛；也可写入系统日历真实事件（标题带 [Ridge Lab]）后清理。"
            )
        }
        static var meetingNeedAuth: String { tr("test_lab.meeting.need_auth", "需要日历权限") }
        static var meetingAuthHint: String {
            tr("test_lab.meeting.auth_hint", "授权后才能创建 / 删除测试会议。")
        }
        static var meetingNoCalendar: String {
            tr("test_lab.meeting.no_calendar", "没有可写入的日历")
        }
        static var meetingPlatform: String { tr("test_lab.meeting.platform", "平台") }
        static var meetingUrgency: String { tr("test_lab.meeting.urgency", "紧迫度") }
        static var meetingCreate: String { tr("test_lab.meeting.create", "创建测试会议") }
        static var meetingCleanup: String { tr("test_lab.meeting.cleanup", "清理测试会议") }
        static func statusMeetingCreated(_ platform: String, _ urgency: String) -> String {
            String(
                format: tr("test_lab.status.meeting_created_format", "会议：已创建 %@ · %@"),
                platform,
                urgency
            )
        }
        static func statusMeetingCleaned(_ count: Int) -> String {
            String(format: tr("test_lab.status.meeting_cleaned_format", "会议：已删除 %d 条测试事件"), count)
        }

        static var processTitle: String { tr("test_lab.process.title", "进程结束") }
        static var processSubtitle: String {
            tr(
                "test_lab.process.subtitle",
                "一键拉起短生命周期进程并开始监视；结束后上岛 tip。也可直接投递成功 / 失败 tip。"
            )
        }
        static var processLaunchSleep: String { tr("test_lab.process.launch_sleep", "启动 sleep 并监视") }
        static var processLaunchDocker: String {
            tr("test_lab.process.launch_docker", "启动 Docker sleep 并监视")
        }
        static var processDockerMissing: String {
            tr("test_lab.process.docker_missing", "未找到 docker 可执行文件")
        }
        static var processTipOK: String { tr("test_lab.process.tip_ok", "直接投递成功 tip") }
        static var processTipFail: String { tr("test_lab.process.tip_fail", "直接投递失败 tip") }
        static var processEndedSuccess: String {
            tr("test_lab.process.ended_success", "测试进程已正常退出")
        }
        static var processEndedFailure: String {
            tr("test_lab.process.ended_failure", "测试进程异常退出")
        }
        static func processLastPID(_ pid: Int) -> String {
            String(format: tr("test_lab.process.last_pid_format", "最近启动 PID：%d"), pid)
        }
        static func statusProcessWatching(_ pid: Int, _ seconds: Int) -> String {
            String(
                format: tr("test_lab.status.process_watching_format", "进程：已监视 PID %d（约 %d 秒后结束）"),
                pid,
                seconds
            )
        }
        static var statusProcessTipOK: String {
            tr("test_lab.status.process_tip_ok", "进程：已投递成功结束 tip")
        }
        static var statusProcessTipFail: String {
            tr("test_lab.status.process_tip_fail", "进程：已投递失败结束 tip")
        }
        static func statusProcessTip(_ label: String) -> String {
            String(format: tr("test_lab.status.process_tip_format", "进程：已投递 %@ tip"), label)
        }
        static func statusMeetingTip(_ urgency: String) -> String {
            String(format: tr("test_lab.status.meeting_tip_format", "会议：已投递 %@ 样张 tip"), urgency)
        }
        static func statusAITip(_ stage: String) -> String {
            String(format: tr("test_lab.status.ai_tip_format", "AI：已投递 %@ tip"), stage)
        }
        static var statusMoveTip: String { tr("test_lab.status.move_tip", "久坐：已投递 tip") }
        static var statusRAMTip: String { tr("test_lab.status.ram_tip", "RAM：已投递高压 tip") }
        static var statusCopiedTip: String { tr("test_lab.status.copied_tip", "已复制：已投递圆岛 tip") }
        static var statusColorPickTip: String { tr("test_lab.status.color_pick_tip", "取色：已投递引导 tip") }
        static var statusOCRTip: String { tr("test_lab.status.ocr_tip", "OCR：已投递引导 tip") }
        static var statusManualTipsDismissed: String {
            tr("test_lab.status.manual_tips_dismissed", "已收起取色 / OCR tip")
        }
        static func statusPanelOpened(_ title: String) -> String {
            String(format: tr("test_lab.status.panel_opened_format", "面板：已打开 %@"), title)
        }
        static var statusMediaStandby: String { tr("test_lab.status.media_standby", "媒体：假播放待命（收起）") }
        static var statusMediaExpanded: String { tr("test_lab.status.media_expanded", "媒体：假播放展开") }

        static var peripheralTitle: String { tr("test_lab.peripheral.title", "外设") }
        static var peripheralSubtitle: String {
            tr(
                "test_lab.peripheral.subtitle",
                "注入假外设到电量磁贴，或直接投递低电 / 满电 / 接入 tip（标明为调试）。"
            )
        }
        static var peripheralInjectMouse: String {
            tr("test_lab.peripheral.inject_mouse", "注入低电鼠标")
        }
        static var peripheralInjectHeadphones: String {
            tr("test_lab.peripheral.inject_headphones", "注入耳机")
        }
        static var peripheralInjectKeyboard: String {
            tr("test_lab.peripheral.inject_keyboard", "注入满电键盘")
        }
        static var peripheralClear: String { tr("test_lab.peripheral.clear", "清空注入外设") }
        static var peripheralTipLow: String { tr("test_lab.peripheral.tip_low", "低电 tip") }
        static var peripheralTipFull: String { tr("test_lab.peripheral.tip_full", "满电 tip") }
        static var peripheralTipConnect: String {
            tr("test_lab.peripheral.tip_connect", "接入 tip")
        }
        static func statusPeripheralInjected(_ kind: String, _ percent: Int) -> String {
            String(
                format: tr("test_lab.status.peripheral_injected_format", "外设：已注入 %@（%d%%）"),
                kind,
                percent
            )
        }
        static var statusPeripheralCleared: String {
            tr("test_lab.status.peripheral_cleared", "外设：已清空注入")
        }
        static func statusPeripheralTip(_ style: String) -> String {
            String(format: tr("test_lab.status.peripheral_tip_format", "外设：已投递 %@ tip"), style)
        }

        static var macBatteryTitle: String { tr("test_lab.mac_battery.title", "本机电池") }
        static var macBatterySubtitle: String {
            tr(
                "test_lab.mac_battery.subtitle",
                "直接投递插电 / 满电 / 低电 / 拔电 tip（与外设分通道；标明为调试）。"
            )
        }
        static var macBatteryTipCharging: String {
            tr("test_lab.mac_battery.tip_charging", "插电 tip")
        }
        static var macBatteryTipFull: String {
            tr("test_lab.mac_battery.tip_full", "满电 tip")
        }
        static var macBatteryTipLow: String {
            tr("test_lab.mac_battery.tip_low", "低电 tip")
        }
        static var macBatteryTipUnplug: String {
            tr("test_lab.mac_battery.tip_unplug", "拔电 tip")
        }
        static func statusMacBatteryTip(_ kind: String) -> String {
            String(
                format: tr("test_lab.status.mac_battery_tip_format", "本机电池：已投递 %@ tip"),
                kind
            )
        }

        static var networkLinkTitle: String { tr("test_lab.network_link.title", "网络与 VPN") }
        static var networkLinkSubtitle: String {
            tr(
                "test_lab.network_link.subtitle",
                "直接投递五态 tip（切换合并策略请用真机通断验证）。"
            )
        }
        static var networkLinkTipWifiOn: String {
            tr("test_lab.network_link.tip_wifi_on", "已连 Wi‑Fi")
        }
        static var networkLinkTipWiredOn: String {
            tr("test_lab.network_link.tip_wired_on", "已连以太网")
        }
        static var networkLinkTipVPNOn: String {
            tr("test_lab.network_link.tip_vpn_on", "已连 VPN")
        }
        static var networkLinkTipWifiOff: String {
            tr("test_lab.network_link.tip_wifi_off", "Wi‑Fi 断开")
        }
        static var networkLinkTipVPNOff: String {
            tr("test_lab.network_link.tip_vpn_off", "VPN 断开")
        }
        static func statusNetworkLinkTip(_ kind: String) -> String {
            String(
                format: tr("test_lab.status.network_link_tip_format", "网络：已投递 %@ tip"),
                kind
            )
        }

        static var downloadCompleteTitle: String {
            tr("test_lab.download_complete.title", "浏览器下载")
        }
        static var downloadCompleteSubtitle: String {
            tr(
                "test_lab.download_complete.subtitle",
                "挂进行中（估速）或完成样张；完成后点按按设置打开或 Reveal。"
            )
        }
        static var downloadCompletePresent: String {
            tr("test_lab.download_complete.present", "挂完成")
        }
        static var downloadCompletePresentDownloading: String {
            tr("test_lab.download_complete.present_downloading", "挂下载中")
        }
        static var downloadCompleteForceComplete: String {
            tr("test_lab.download_complete.force_complete", "切完成态")
        }
        static var downloadCompleteClear: String {
            tr("test_lab.download_complete.clear", "撤常驻")
        }
        static var statusDownloadComplete: String {
            tr("test_lab.status.download_complete", "下载：已挂完成样张常驻")
        }
        static var statusDownloadDownloading: String {
            tr("test_lab.status.download_downloading", "下载：已挂进行中样张常驻")
        }
        static var statusDownloadCleared: String {
            tr("test_lab.status.download_cleared", "下载：已撤常驻")
        }

        static var systemFocusTitle: String { tr("test_lab.system_focus.title", "系统专注模式") }
        static var systemFocusSubtitle: String {
            tr(
                "test_lab.system_focus.subtitle",
                "直接投递开/关 tip（真机需完全磁盘访问才能读名与结束时间）。"
            )
        }
        static var systemFocusTipOn: String { tr("test_lab.system_focus.tip_on", "已打开（有结束）") }
        static var systemFocusTipOff: String { tr("test_lab.system_focus.tip_off", "已关闭") }
        static func statusSystemFocusTip(_ kind: String) -> String {
            String(
                format: tr("test_lab.status.system_focus_tip_format", "系统 Focus：已投递 %@ tip"),
                kind
            )
        }

        static var deckTitle: String { tr("test_lab.deck.title", "控制台") }
        static var deckSubtitle: String {
            tr("test_lab.deck.subtitle", "开启对应磁贴并展开控制台页。")
        }
        static func statusDeckOpened(_ pane: String) -> String {
            String(format: tr("test_lab.status.deck_opened_format", "控制台：已打开 %@"), pane)
        }

        static var comboTitle: String { tr("test_lab.combo.title", "组合剧本") }
        static var comboSubtitle: String {
            tr(
                "test_lab.combo.subtitle",
                "半岛五员：会议 / 下载 / 计时 / 音乐 / 已复制。一键叠左右翼，或再盖一层其它 tip。"
            )
        }
        static var comboMediaFocus: String {
            tr("test_lab.combo.media_focus", "半岛：音乐 + 计时")
        }
        static var comboMeetingMedia: String {
            tr("test_lab.combo.meeting_media", "半岛：会议 + 音乐")
        }
        static var comboDownloadFocus: String {
            tr("test_lab.combo.download_focus", "半岛：下载 + 计时")
        }
        static var comboMediaCopied: String {
            tr("test_lab.combo.media_copied", "半岛：音乐 + 已复制")
        }
        static var comboMediaFocusC: String {
            tr("test_lab.combo.media_focus_c", "音乐 + 计时 + 进程 tip")
        }
        static var statusComboMediaFocus: String {
            tr("test_lab.status.combo_media_focus", "半岛：假播放 + 专注")
        }
        static var statusComboMediaFocusC: String {
            tr("test_lab.status.combo_media_focus_c", "组合：假播放 + 专注 + C tip")
        }
        static var statusPeninsulaMeetingMedia: String {
            tr("test_lab.status.peninsula_meeting_media", "半岛：会议 + 音乐")
        }
        static var statusPeninsulaDownloadFocus: String {
            tr("test_lab.status.peninsula_download_focus", "半岛：下载 + 计时")
        }
        static var statusPeninsulaMediaCopied: String {
            tr("test_lab.status.peninsula_media_copied", "半岛：音乐 + 已复制")
        }
        static var galleryMediaPeninsula: String {
            tr("test_lab.gallery.media_peninsula", "待命 · 半岛")
        }
        static var galleryFocusPeninsula: String {
            tr("test_lab.gallery.focus_peninsula", "计时 · 半岛")
        }
        static var galleryCopiedPeninsula: String {
            tr("test_lab.gallery.copied_peninsula", "已复制 · 半岛右圆")
        }

        static var statusFakeMediaOn: String { tr("test_lab.status.fake_media_on", "媒体：假播放已开") }
        static var statusFakeMediaOff: String {
            tr("test_lab.status.fake_media_off", "媒体：假播放已关")
        }

        // MARK: Style gallery（测试台下方真样式图鉴）

        static var galleryTitle: String { tr("test_lab.gallery.title", "样式图鉴") }
        static var gallerySubtitle: String {
            tr(
                "test_lab.gallery.subtitle",
                "按组件分卡展出真样式（与设置预览同款假数据）；仅会议/下载/计时/音乐/已复制与整岛并排半岛半翼，点半岛投真实双翼。点击样张可投到真岛。"
            )
        }

        static func galleryLabelFull(_ name: String) -> String {
            String(format: tr("test_lab.gallery.label_full_format", "%@ · 整岛"), name)
        }
        static func galleryLabelHalf(_ name: String) -> String {
            String(format: tr("test_lab.gallery.label_half_format", "%@ · 半岛"), name)
        }

        static var galleryMeeting: String { tr("test_lab.gallery.meeting", "会议") }
        static var galleryPeripheral: String { tr("test_lab.gallery.peripheral", "外设电量") }
        static var galleryPeripheralFull: String { tr("test_lab.gallery.peripheral_full", "满电") }
        static var galleryPeripheralLow: String { tr("test_lab.gallery.peripheral_low", "低电") }
        static var galleryMacBattery: String { tr("test_lab.gallery.mac_battery", "本机电池") }
        static var galleryMacBatteryCharging: String {
            tr("test_lab.gallery.mac_battery_charging", "充电中")
        }
        static var galleryMacBatteryFull: String {
            tr("test_lab.gallery.mac_battery_full", "充满")
        }
        static var galleryMacBatteryLow: String {
            tr("test_lab.gallery.mac_battery_low", "低电")
        }
        static var galleryMacBatteryUnplug: String {
            tr("test_lab.gallery.mac_battery_unplug", "拔电")
        }
        static var gallerySystemFocus: String {
            tr("test_lab.gallery.system_focus", "系统专注")
        }
        static var gallerySystemFocusOn: String {
            tr("test_lab.gallery.system_focus_on", "已打开")
        }
        static var gallerySystemFocusOff: String {
            tr("test_lab.gallery.system_focus_off", "已关闭")
        }
        static var galleryDownloadComplete: String {
            tr("test_lab.gallery.download_complete", "下载完成")
        }
        static var galleryDownloadDownloading: String {
            tr("test_lab.gallery.download_downloading", "下载中")
        }
        static var galleryAI: String { tr("test_lab.gallery.ai", "AI 额度") }
        static var galleryProcess: String { tr("test_lab.gallery.process", "进程结束") }
        static var galleryProcessOK: String { tr("test_lab.gallery.process_ok", "成功") }
        static var galleryProcessFail: String { tr("test_lab.gallery.process_fail", "失败") }
        static var galleryProcessSignal: String { tr("test_lab.gallery.process_signal", "信号终止") }
        static var galleryMove: String { tr("test_lab.gallery.move", "久坐提醒") }
        static var galleryRAM: String { tr("test_lab.gallery.ram", "RAM 高压") }
        static var galleryCapture: String { tr("test_lab.gallery.capture", "取色 / OCR / 已复制") }
        static var galleryColorPick: String { tr("test_lab.gallery.color_pick", "取色") }
        static var galleryOCR: String { tr("test_lab.gallery.ocr", "OCR") }
        static var galleryCopied: String { tr("test_lab.gallery.copied", "已复制") }

        static var galleryMedia: String { tr("test_lab.gallery.media", "媒体") }
        static var galleryMediaStandby: String { tr("test_lab.gallery.media_standby", "待命") }
        static var galleryMediaExpanded: String { tr("test_lab.gallery.media_expanded", "展开") }
        static var galleryFocus: String { tr("test_lab.gallery.focus", "专注") }
        static var galleryWorldStocks: String { tr("test_lab.gallery.world_stocks", "世界时钟 / 股价") }
        static var galleryWorldClock: String { tr("test_lab.gallery.world_clock", "世界时钟") }
        static var galleryStocks: String { tr("test_lab.gallery.stocks", "股价") }

        static var galleryDeck: String { tr("test_lab.gallery.deck", "控制台") }
        static var galleryDeckBattery: String { tr("test_lab.gallery.deck_battery", "电量") }
        static var galleryDeckVolume: String { tr("test_lab.gallery.deck_volume", "音量") }
        static var galleryDeckProjects: String { tr("test_lab.gallery.deck_projects", "项目") }
        static var galleryDeckShelf: String { tr("test_lab.gallery.deck_shelf", "货架") }
    }

    // MARK: - Menu control center

    enum ControlCenter {
        static var panelAccessibility: String { tr("control_center.panel_a11y", "Ridge 控制中心") }
        static var ocrSelect: String { tr("control_center.ocr_select", "框选文字") }
        static var colorPick: String { tr("control_center.color_pick", "取色") }
        static var screenshot: String { tr("control_center.screenshot", "截屏") }
        static var screenRecord: String { tr("control_center.screen_record", "录屏") }
        static var countUp: String { tr("control_center.count_up", "正计时") }
        static var countdown: String { tr("control_center.countdown", "倒计时") }
        static var shelf: String { tr("control_center.shelf", "剪贴板历史") }
        static var stocks: String { tr("control_center.stocks", "股票行情") }
        static var volume: String { tr("control_center.volume", "输出音量") }
        static var projects: String { tr("control_center.projects", "项目释放") }
        static var worldClockSection: String { tr("control_center.world_clock_section", "世界时钟") }
        static var peripheralsSection: String {
            tr("control_center.peripherals_section", "外设电量")
        }
        static var macBattery: String { tr("control_center.mac_battery", "本机") }
        static var noPeripherals: String { tr("control_center.no_peripherals", "暂无外设") }
        static var noWorldClocks: String { tr("control_center.no_world_clocks", "未添加城市") }
        static var editControls: String { tr("control_center.edit_controls", "编辑控制") }
        static var editDone: String { tr("control_center.edit_done", "完成") }
        static var editHiddenSection: String {
            tr("control_center.edit_hidden_section", "未显示")
        }
        static var editHiddenEmpty: String {
            tr("control_center.edit_hidden_empty", "全部已显示")
        }
        static var editHideTile: String { tr("control_center.edit_hide_tile", "从控制中心移除") }
        static var editShowTile: String { tr("control_center.edit_show_tile", "添加到控制中心") }
        static var countdownPick: String { tr("control_center.countdown_pick", "倒计时") }
        static var minutesUnit: String { tr("control_center.minutes_unit", "分钟") }
        static var customMinutesPlaceholder: String {
            tr("control_center.custom_minutes_placeholder", "自定义")
        }
        static var customCountdownStart: String {
            tr("control_center.custom_countdown_start", "开始")
        }
        static var screenshotTipLeft: String { tr("control_center.screenshot_tip_left", "框选截屏") }
        static var screenshotTipCancel: String { tr("control_center.screenshot_tip_cancel", "取消") }
        static var screenshotModeShort: String { tr("control_center.screenshot_mode_short", "截屏") }
        static var screenshotModeLong: String { tr("control_center.screenshot_mode_long", "长截屏") }
        /// 岛上对侧 Tab 钮：按 / 点即可切到另一模式。
        static var screenshotModeToggleHint: String {
            tr("control_center.screenshot_mode_toggle_hint", "Tab")
        }
        static var screenshotCopied: String { tr("control_center.screenshot_copied", "已复制截图") }
        static var screenshotNeedScreenCapture: String {
            tr(
                "control_center.screenshot_need_screen_capture",
                "截屏需要「屏幕录制」权限，请在系统设置中允许 Ridge"
            )
        }
        static var screenshotNeedAccessibility: String {
            tr(
                "control_center.screenshot_need_accessibility",
                "长截屏需要「辅助功能」权限，请在系统设置中允许 Ridge"
            )
        }
        static var screenRecordTipLeft: String { tr("control_center.screen_record_tip_left", "录屏") }
        static var screenRecordTipStop: String { tr("control_center.screen_record_tip_stop", "结束") }
        static var screenRecordSaved: String {
            tr("control_center.screen_record_saved", "录屏已保存到下载")
        }
        static func minutesLabel(_ minutes: Int) -> String {
            String(format: tr("control_center.minutes_format", "%d 分钟"), minutes)
        }
    }

    // MARK: - Helpers

    private static func tr(_ key: StaticString, _ defaultValue: String.LocalizationValue) -> String {
        String(localized: key, defaultValue: defaultValue)
    }
}
