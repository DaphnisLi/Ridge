import Combine
import Foundation

/// 控制中心快捷磁贴 + 底栏常驻显隐 / 顺序（PRODUCT §6.1 编辑控制）。
@MainActor
final class ControlCenterLayoutStore: ObservableObject {
    static let shared = ControlCenterLayoutStore()

    static let defaultVisibleOrder: [MenuControlCenterTileID] = [
        .ocrSelect, .colorPick,
        .screenshot, .screenRecord,
        .countUp, .countdown,
        .shelf, .stocks,
        .volume
    ]

    /// 默认：世界时钟在上、外设在下。
    static let defaultResidentOrder: [ControlCenterResidentID] = [
        .worldClock, .peripherals
    ]

    private enum Key {
        static let visible = "controlCenter.tileVisibleOrder.v1"
        static let hidden = "controlCenter.tileHiddenOrder.v1"
        static let showsPeripherals = "controlCenter.showsPeripherals.v1"
        static let showsWorldClock = "controlCenter.showsWorldClock.v1"
        static let residentOrder = "controlCenter.residentOrder.v1"
    }

    @Published private(set) var visibleOrder: [MenuControlCenterTileID]
    @Published private(set) var hiddenOrder: [MenuControlCenterTileID]
    /// 底栏常驻纵向顺序（含已隐藏项；渲染时再按显隐过滤）。
    @Published private(set) var residentOrder: [ControlCenterResidentID]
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
        residentOrder = loaded.residentOrder
        showsPeripherals = loaded.showsPeripherals
        showsWorldClock = loaded.showsWorldClock
        AppLog.debug("ControlCenter", "磁贴布局已加载", [
            "visible": visibleOrder.count,
            "hidden": hiddenOrder.count,
            "residents": residentOrder.map(\.rawValue).joined(separator: ","),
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

    /// 底栏显示中的常驻（按 `residentOrder`）。
    var visibleResidents: [ControlCenterResidentID] {
        residentOrder.filter { isResidentVisible($0) }
    }

    /// 底栏未显示的常驻（编辑态未显示区；按 `residentOrder`）。
    var hiddenResidents: [ControlCenterResidentID] {
        residentOrder.filter { !isResidentVisible($0) }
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
    /// - Parameter persistNow: 拖动过程中的即时让位传 `false`，松手再 `persistPendingLayout()`。
    @discardableResult
    func move(
        dragged: MenuControlCenterTileID,
        onto target: MenuControlCenterTileID,
        persistNow: Bool = true
    ) -> Bool {
        if let from = visibleOrder.firstIndex(of: dragged),
           let to = visibleOrder.firstIndex(of: target),
           from != to
        {
            visibleOrder.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
            if persistNow { persist() }
            AppLog.info("ControlCenter", "显示区重排", [
                "id": dragged.rawValue,
                "onto": target.rawValue,
                "live": persistNow ? 0 : 1
            ])
            return true
        }
        if let from = hiddenOrder.firstIndex(of: dragged),
           let to = hiddenOrder.firstIndex(of: target),
           from != to
        {
            hiddenOrder.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
            if persistNow { persist() }
            AppLog.info("ControlCenter", "隐藏区重排", [
                "id": dragged.rawValue,
                "onto": target.rawValue,
                "live": persistNow ? 0 : 1
            ])
            return true
        }
        return false
    }

    /// 底栏常驻同区拖排（显示↔显示 / 隐藏↔隐藏）；不与磁贴混排。
    @discardableResult
    func moveResident(
        dragged: ControlCenterResidentID,
        onto target: ControlCenterResidentID,
        persistNow: Bool = true
    ) -> Bool {
        guard dragged != target else { return false }
        let draggedVisible = isResidentVisible(dragged)
        let targetVisible = isResidentVisible(target)
        guard draggedVisible == targetVisible else {
            AppLog.debug("ControlCenter", "拒绝跨区拖拽常驻", [
                "id": dragged.rawValue,
                "onto": target.rawValue
            ])
            return false
        }
        guard let from = residentOrder.firstIndex(of: dragged),
              let to = residentOrder.firstIndex(of: target),
              from != to
        else { return false }
        residentOrder.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
        if persistNow {
            persist()
            ControlCenterPanelController.shared.relayoutMainIfPresented(reason: "moveResident")
        }
        AppLog.info("ControlCenter", "常驻重排", [
            "id": dragged.rawValue,
            "onto": target.rawValue,
            "order": residentOrder.map(\.rawValue).joined(separator: ","),
            "live": persistNow ? 0 : 1
        ])
        return true
    }

    /// 拖排松手：写入顺序；常驻高度可能变，顺带重测面板。
    func persistPendingLayout(reason: String) {
        persist()
        ControlCenterPanelController.shared.relayoutMainIfPresented(reason: reason)
        AppLog.debug("ControlCenter", "拖排已落盘", ["reason": reason])
    }

    func restoreDefaults() {
        visibleOrder = Self.defaultVisibleOrder
        hiddenOrder = []
        residentOrder = Self.defaultResidentOrder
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
        UserDefaults.standard.set(residentOrder.map(\.rawValue), forKey: Key.residentOrder)
        UserDefaults.standard.set(showsPeripherals, forKey: Key.showsPeripherals)
        UserDefaults.standard.set(showsWorldClock, forKey: Key.showsWorldClock)
    }

    private static func load() -> (
        visible: [MenuControlCenterTileID],
        hidden: [MenuControlCenterTileID],
        residentOrder: [ControlCenterResidentID],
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
        let residents = sanitizeResidentOrder(
            (UserDefaults.standard.array(forKey: Key.residentOrder) as? [String]) ?? []
        )

        if storedVisible.isEmpty, storedHidden.isEmpty {
            return (defaultVisibleOrder, [], residents, peripherals, worldClock)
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
        return (visible, hidden, residents, peripherals, worldClock)
    }

    /// 校验常驻顺序：去重、补缺、剔废；空则默认。
    static func sanitizeResidentOrder(_ raw: [String]) -> [ControlCenterResidentID] {
        let all = ControlCenterResidentID.allCases
        var order = raw.compactMap(ControlCenterResidentID.init(rawValue:))
        var seen = Set<ControlCenterResidentID>()
        order = order.filter { seen.insert($0).inserted }
        for id in all where !seen.contains(id) {
            order.append(id)
            seen.insert(id)
        }
        order = order.filter { all.contains($0) }
        return order.isEmpty ? defaultResidentOrder : order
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
