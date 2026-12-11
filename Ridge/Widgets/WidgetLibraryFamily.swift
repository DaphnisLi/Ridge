import Foundation

/// 设置「小组件」库扁平展示顺序（不再分提示/实况/面板段）。
/// 上岛闸门仍用 `WidgetLibraryFamily`；本枚举只定库卡先后。
/// 「开发者小组件」仅 UI 沉底分区；`defaultFlatDisplayOrder` 保持原序不改。
enum WidgetLibraryLayout {
    /// 开发者向：AI 额度（归入被动提示段内底部小标题）。
    static let developerWidgetIDs: [WidgetID] = [
        "builtin.aiUsage",
    ]

    /// 主动工具：库卡无主开关、始终可唤起（取色 / 框选 / 截屏 / 录屏）。
    static let activeToolWidgetIDs: Set<WidgetID> = [
        "builtin.colorPick",
        "builtin.ocrSelect",
        "builtin.screenshot",
        "builtin.screenRecord",
    ]

    /// 控制中心底栏专属：不进小组件库、日常不上岛（§5.4 / §6）。
    static let bottomPresentationOnlyIDs: Set<WidgetID> = [
        "builtin.worldClock",
        "builtin.stocks",
        "system.controlDeck.shelf",
        "system.controlDeck.volume",
        "system.controlDeck.projects",
        "system.controlDeck.battery",
    ]

    static func isDeveloperWidget(_ widgetID: WidgetID) -> Bool {
        developerWidgetIDs.contains(widgetID)
    }

    static func isActiveTool(_ widgetID: WidgetID) -> Bool {
        activeToolWidgetIDs.contains(widgetID)
    }

    /// 库卡是否显示右下主开关（主动工具无开关）。
    static func showsLibraryMasterSwitch(_ widgetID: WidgetID) -> Bool {
        !isActiveTool(widgetID)
    }

    static func isBottomPresentationOnly(_ widgetID: WidgetID) -> Bool {
        bottomPresentationOnlyIDs.contains(widgetID)
    }

    /// 是否出现在「小组件」库卡网格。
    static func showsInWidgetLibrary(_ widgetID: WidgetID) -> Bool {
        !isBottomPresentationOnly(widgetID)
    }

    /// 库页默认顺序：被动提示在前；主动工具置底；底栏专属 id 仍占序位（深链/测试），但不进库卡。
    static let defaultFlatDisplayOrder: [WidgetID] = [
        "builtin.copiedNotice",
        "builtin.meeting",
        "builtin.aiUsage",
        "builtin.moveReminder",
        "builtin.peripheralTip",
        "builtin.macBatteryTip",
        "builtin.networkLinkTip",
        "builtin.systemFocusTip",
        "builtin.downloadComplete",
        "builtin.media",
        "builtin.focusTimer",
        "system.controlDeck.shelf",
        "system.controlDeck.battery",
        "builtin.worldClock",
        "builtin.stocks",
        "system.controlDeck.volume",
        "system.controlDeck.projects",
        "builtin.colorPick",
        "builtin.ocrSelect",
        "builtin.screenshot",
        "builtin.screenRecord",
    ]

    /// 内容型默认序（不含控制台磁贴；写入 `WidgetSettings.order`）。
    static var defaultContentOrder: [WidgetID] {
        defaultFlatDisplayOrder.filter { !$0.hasPrefix("system.controlDeck.") }
    }

    static func rank(of widgetID: WidgetID) -> Int {
        defaultFlatDisplayOrder.firstIndex(of: widgetID) ?? Int.max
    }
}

/// 上岛闸门分类：提示 / 实况 / 面板（不再驱动设置库分段 UI）。
enum WidgetLibraryFamily: String, CaseIterable, Identifiable, Hashable {
    /// 瞬时提示：触阈/事件冒一下。
    case tip
    /// 有状态时直接上岛（如电量、正在播放）；不再先冒「打开」邀请 tip。
    case live
    /// 常驻操作面板，不靠提示冒出。
    case panel

    var id: String { rawValue }

    /// 历史三段顺序（闸门/测试用；库页已扁平不再按此分段）。
    static let displayOrder: [WidgetLibraryFamily] = [.tip, .live, .panel]

    static func family(for widgetID: WidgetID) -> WidgetLibraryFamily? {
        switch widgetID {
        case "builtin.meeting",
             "builtin.aiUsage",
             "builtin.moveReminder",
             "builtin.colorPick",
             "builtin.ocrSelect",
             "builtin.screenshot",
             "builtin.screenRecord",
             "builtin.peripheralTip",
             "builtin.macBatteryTip",
             "builtin.networkLinkTip",
             "builtin.systemFocusTip",
             "builtin.downloadComplete",
             "builtin.copiedNotice":
            return .tip
        case "builtin.media":
            return .live
        case "system.controlDeck.volume",
             "system.controlDeck.projects",
             "system.controlDeck.shelf",
             "system.controlDeck.battery",
             "builtin.focusTimer",
             "builtin.worldClock",
             "builtin.stocks":
            return .panel
        default:
            return nil
        }
    }

    static func family(forDeckModuleID id: String) -> WidgetLibraryFamily? {
        family(for: "system.controlDeck.\(id)")
    }

    /// 开启后可直接占岛分页（仅面板类）。
    var placesContentDirectlyOnIsland: Bool {
        self == .panel
    }

    /// 该 id 当前是否允许作为内容页上岛。
    @MainActor
    static func allowsIslandContentPage(_ widgetID: WidgetID) -> Bool {
        // 底栏专属：日常不上岛；货架仅磁吸拖放强制时临时进分页。
        if WidgetLibraryLayout.isBottomPresentationOnly(widgetID) {
            if widgetID == ControlDeckSettings.Pane.shelf.pageID {
                return ControlDeckSettings.shared.shelfForcedForIslandDrop
            }
            return false
        }
        switch family(for: widgetID) {
        case .tip:
            return false
        case .live:
            return LiveIslandGate.shared.isOpened(widgetID)
        case .panel, .none:
            return true
        }
    }

    /// 控制台模块启用后是否立刻进分页（实况须已 admit；底栏专属除外）。
    @MainActor
    static func controlDeckPaneAppearsWhenEnabled(_ pane: ControlDeckSettings.Pane) -> Bool {
        allowsIslandContentPage(pane.pageID)
    }
}
