import Combine
import Foundation

/// 控制中心快捷磁贴 + 底栏常驻显隐（PRODUCT §6.1 编辑控制）。
@MainActor
final class ControlCenterLayoutStore: ObservableObject {
    static let shared = ControlCenterLayoutStore()

    static let defaultVisibleOrder: [MenuControlCenterTileID] = [
        .ocrSelect, .colorPick,
        .screenshot, .screenRecord,
        .countUp, .countdown,
        .shelf, .stocks,
        .volume, .projects
    ]

    private enum Key {
        static let visible = "controlCenter.tileVisibleOrder.v1"
        static let hidden = "controlCenter.tileHiddenOrder.v1"
        static let showsPeripherals = "controlCenter.showsPeripherals.v1"
        static let showsWorldClock = "controlCenter.showsWorldClock.v1"
    }

    @Published private(set) var visibleOrder: [MenuControlCenterTileID]
    @Published private(set) var hiddenOrder: [MenuControlCenterTileID]
    /// 底栏外设电量区是否显示（默认开）。
    @Published private(set) var showsPeripherals: Bool
    /// 底栏世界时钟摘要是否显示（默认开）。
    @Published private(set) var showsWorldClock: Bool
    /// 编辑态：显示加减号与隐藏区；关面板不保留。
    @Published private(set) var isEditing = false

    private init() {
        let loaded = Self.load()
        visibleOrder = loaded.visible
        hiddenOrder = loaded.hidden
        showsPeripherals = loaded.showsPeripherals
        showsWorldClock = loaded.showsWorldClock
        AppLog.debug("ControlCenter", "磁贴布局已加载", [
            "visible": visibleOrder.count,
            "hidden": hiddenOrder.count,
            "peripherals": showsPeripherals ? 1 : 0,
            "worldClock": showsWorldClock ? 1 : 0
        ])
    }

    /// 显示区按两列切行；末行可单枚。
    var visibleRows: [[MenuControlCenterTileID]] {
        Self.chunk(visibleOrder, size: 2)
    }

    var hiddenRows: [[MenuControlCenterTileID]] {
        Self.chunk(hiddenOrder, size: 2)
    }

    /// 未显示区是否有内容（磁贴或常驻）。
    var hasHiddenItems: Bool {
        !hiddenOrder.isEmpty || !showsPeripherals || !showsWorldClock
    }

    func isResidentVisible(_ id: ControlCenterResidentID) -> Bool {
        switch id {
        case .peripherals: return showsPeripherals
        case .worldClock: return showsWorldClock
        }
    }

    func setEditing(_ editing: Bool) {
        guard isEditing != editing else { return }
        isEditing = editing
        AppLog.info("ControlCenter", "编辑控制", ["editing": isEditing])
        ControlCenterPanelController.shared.relayoutMainIfPresented(
            reason: editing ? "editOn" : "editOff"
        )
    }

    /// 关面板时清编辑态，勿再 relayout（窗已在拆）。
    func resetEditingOnDismiss() {
        guard isEditing else { return }
        isEditing = false
        AppLog.debug("ControlCenter", "关面板，退出编辑态")
    }

    func hide(_ id: MenuControlCenterTileID) {
        guard let index = visibleOrder.firstIndex(of: id) else { return }
        visibleOrder.remove(at: index)
        if !hiddenOrder.contains(id) {
            hiddenOrder.append(id)
        }
        persist()
        AppLog.info("ControlCenter", "磁贴隐藏", ["id": id.rawValue])
        ControlCenterPanelController.shared.relayoutMainIfPresented(reason: "hideTile")
    }

    func show(_ id: MenuControlCenterTileID) {
        guard let index = hiddenOrder.firstIndex(of: id) else { return }
        hiddenOrder.remove(at: index)
        if !visibleOrder.contains(id) {
            visibleOrder.append(id)
        }
        persist()
        AppLog.info("ControlCenter", "磁贴显示", ["id": id.rawValue])
        ControlCenterPanelController.shared.relayoutMainIfPresented(reason: "showTile")
    }

    func hideResident(_ id: ControlCenterResidentID) {
        switch id {
        case .peripherals:
            guard showsPeripherals else { return }
            showsPeripherals = false
        case .worldClock:
            guard showsWorldClock else { return }
            showsWorldClock = false
        }
        persist()
        AppLog.info("ControlCenter", "常驻隐藏", ["id": id.rawValue])
        ControlCenterPanelController.shared.relayoutMainIfPresented(reason: "hideResident")
    }

    func showResident(_ id: ControlCenterResidentID) {
        switch id {
        case .peripherals:
            guard !showsPeripherals else { return }
            showsPeripherals = true
        case .worldClock:
            guard !showsWorldClock else { return }
            showsWorldClock = true
        }
        persist()
        AppLog.info("ControlCenter", "常驻显示", ["id": id.rawValue])
        ControlCenterPanelController.shared.relayoutMainIfPresented(reason: "showResident")
    }

    /// 同区拖排：把 `dragged` 移到 `target` 位置。
    @discardableResult
    func move(dragged: MenuControlCenterTileID, onto target: MenuControlCenterTileID) -> Bool {
        if let from = visibleOrder.firstIndex(of: dragged),
           let to = visibleOrder.firstIndex(of: target),
           from != to
        {
            visibleOrder.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
            persist()
            AppLog.info("ControlCenter", "显示区重排", [
                "id": dragged.rawValue,
                "onto": target.rawValue
            ])
            return true
        }
        if let from = hiddenOrder.firstIndex(of: dragged),
           let to = hiddenOrder.firstIndex(of: target),
           from != to
        {
            hiddenOrder.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
            persist()
            AppLog.info("ControlCenter", "隐藏区重排", [
                "id": dragged.rawValue,
                "onto": target.rawValue
            ])
            return true
        }
        return false
    }

    func restoreDefaults() {
        visibleOrder = Self.defaultVisibleOrder
        hiddenOrder = []
        showsPeripherals = true
        showsWorldClock = true
        persist()
        AppLog.info("ControlCenter", "磁贴布局已恢复默认")
        ControlCenterPanelController.shared.relayoutMainIfPresented(reason: "restoreDefaults")
    }

    // MARK: - Persist

    private func persist() {
        UserDefaults.standard.set(visibleOrder.map(\.rawValue), forKey: Key.visible)
        UserDefaults.standard.set(hiddenOrder.map(\.rawValue), forKey: Key.hidden)
        UserDefaults.standard.set(showsPeripherals, forKey: Key.showsPeripherals)
        UserDefaults.standard.set(showsWorldClock, forKey: Key.showsWorldClock)
    }

    private static func load() -> (
        visible: [MenuControlCenterTileID],
        hidden: [MenuControlCenterTileID],
        showsPeripherals: Bool,
        showsWorldClock: Bool
    ) {
        let all = Set(MenuControlCenterTileID.allCases)
        let storedVisible = (UserDefaults.standard.array(forKey: Key.visible) as? [String]) ?? []
        let storedHidden = (UserDefaults.standard.array(forKey: Key.hidden) as? [String]) ?? []
        // 缺省 key → 默认显示（首次升级兼容）。
        let peripherals: Bool = {
            guard UserDefaults.standard.object(forKey: Key.showsPeripherals) != nil else { return true }
            return UserDefaults.standard.bool(forKey: Key.showsPeripherals)
        }()
        let worldClock: Bool = {
            guard UserDefaults.standard.object(forKey: Key.showsWorldClock) != nil else { return true }
            return UserDefaults.standard.bool(forKey: Key.showsWorldClock)
        }()

        if storedVisible.isEmpty, storedHidden.isEmpty {
            return (defaultVisibleOrder, [], peripherals, worldClock)
        }

        var visible = storedVisible.compactMap(MenuControlCenterTileID.init(rawValue:))
        var hidden = storedHidden.compactMap(MenuControlCenterTileID.init(rawValue:))
        // 去重：优先保留显示区。
        var seen = Set<MenuControlCenterTileID>()
        visible = visible.filter { seen.insert($0).inserted }
        hidden = hidden.filter { seen.insert($0).inserted }
        // 新磁贴补进显示区末尾。
        for id in defaultVisibleOrder where !seen.contains(id) {
            visible.append(id)
            seen.insert(id)
        }
        // 剔除已废弃 id。
        visible = visible.filter { all.contains($0) }
        hidden = hidden.filter { all.contains($0) }
        return (visible, hidden, peripherals, worldClock)
    }

    static func chunk(_ ids: [MenuControlCenterTileID], size: Int) -> [[MenuControlCenterTileID]] {
        guard size > 0, !ids.isEmpty else { return [] }
        var rows: [[MenuControlCenterTileID]] = []
        var index = 0
        while index < ids.count {
            let end = min(index + size, ids.count)
            rows.append(Array(ids[index..<end]))
            index = end
        }
        return rows
    }
}
