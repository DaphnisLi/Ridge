import AppKit
import CoreGraphics
import Foundation

/// 灵动岛可上屏的显示器选择：多选；默认全选在线物理屏。
/// 枚举用 `CGGetOnlineDisplayList`：镜像时 `NSScreen.screens` 往往只剩 1 块，物理屏仍应全部列出。
/// 有刘海 → 贴合刘海；无刘海 → 胶囊（系统 `safeAreaInsets` / `auxiliaryTop*Area` 判定）。
enum IslandDisplayPolicy {
    /// 连接中的屏（稳定 id + 可读名）。
    struct ScreenInfo: Equatable, Identifiable {
        var id: CGDirectDisplayID { displayID }
        let displayID: CGDirectDisplayID
        let name: String
        let isMain: Bool
        let isBuiltin: Bool
        let isMirrored: Bool
        let hasHardwareNotch: Bool
        /// 是否能单独挂 NSWindow（镜像从屏通常没有独立 `NSScreen`）。
        let canHostWindow: Bool
    }

    static func connectedScreens() -> [ScreenInfo] {
        let onlineIDs = onlineDisplayIDs()
        let mainID = CGMainDisplayID()
        return onlineIDs.map { id in
            let screen = nsScreen(for: id)
            let builtin = CGDisplayIsBuiltin(id) != 0
            let mirrored = CGDisplayIsInMirrorSet(id) != 0
            let notch: Bool = {
                if let screen {
                    return NotchGeometryResolver.hasHardwareNotch(screen: screen)
                }
                // 镜像从屏没有 NSScreen：内置屏按本机能力推断（扩展桌面下会走正式 API）。
                return builtin
            }()
            return ScreenInfo(
                displayID: id,
                name: displayName(for: id, screen: screen, isBuiltin: builtin),
                isMain: id == mainID,
                isBuiltin: builtin,
                isMirrored: mirrored,
                hasHardwareNotch: notch,
                canHostWindow: screen != nil
            )
        }
        .sorted { a, b in
            if a.isBuiltin != b.isBuiltin { return a.isBuiltin && !b.isBuiltin }
            if a.isMain != b.isMain { return a.isMain && !b.isMain }
            return a.displayID < b.displayID
        }
    }

    /// 在线物理屏 id（含镜像从屏）。
    static func onlineDisplayIDs() -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        let err = CGGetOnlineDisplayList(0, nil, &count)
        guard err == .success, count > 0 else {
            return NSScreen.screens.map(\.displayID)
        }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        let err2 = CGGetOnlineDisplayList(count, &ids, &count)
        guard err2 == .success else {
            return NSScreen.screens.map(\.displayID)
        }
        return Array(ids.prefix(Int(count)))
    }

    /// 默认：全部在线物理屏。
    static func defaultSelectedDisplayIDs() -> [CGDirectDisplayID] {
        onlineDisplayIDs()
    }

    static func displayName(for screen: NSScreen) -> String {
        if #available(macOS 10.15, *) {
            let localized = screen.localizedName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !localized.isEmpty { return localized }
        }
        return "显示器 \(screen.displayID)"
    }

    private static func displayName(
        for displayID: CGDirectDisplayID,
        screen: NSScreen?,
        isBuiltin: Bool
    ) -> String {
        if let screen {
            let name = displayName(for: screen)
            if !name.isEmpty { return name }
        }
        if isBuiltin {
            return L10n.Settings.displaysBuiltinName
        }
        return L10n.Settings.displaysExternalFallback
    }

    /// 把物理 displayID 映射到可挂窗的 `NSScreen`（镜像从屏 → 主镜像屏的 NSScreen）。
    static func placementScreen(for displayID: CGDirectDisplayID) -> NSScreen? {
        if let screen = NSScreen.screens.first(where: { $0.displayID == displayID }) {
            return screen
        }
        let master = CGDisplayMirrorsDisplay(displayID)
        if master != kCGNullDirectDisplay,
           let screen = NSScreen.screens.first(where: { $0.displayID == master })
        {
            return screen
        }
        if CGDisplayIsInMirrorSet(displayID) != 0 {
            return NSScreen.main ?? NSScreen.screens.first
        }
        return nil
    }

    /// 按勾选屏解析上岛目标。无刘海一律胶囊；空列表 = 不上岛。
    /// 镜像下多物理屏会去重到唯一 `NSScreen`。
    static func resolveTargets(
        selectedIDs: [CGDirectDisplayID]
    ) -> [(NSScreen, NotchGeometry)] {
        guard !selectedIDs.isEmpty else { return [] }

        var result: [(NSScreen, NotchGeometry)] = []
        var seenScreenIDs = Set<CGDirectDisplayID>()
        for id in selectedIDs {
            guard let screen = placementScreen(for: id) else { continue }
            let screenID = screen.displayID
            guard !seenScreenIDs.contains(screenID) else { continue }
            seenScreenIDs.insert(screenID)

            if let geometry = NotchGeometryResolver.resolve(screen: screen) {
                result.append((screen, geometry))
            } else {
                let geometry = IslandCapsulePresentation.makeGeometry(
                    screenID: screenID,
                    screenFrame: screen.frame
                )
                result.append((screen, geometry))
            }
        }
        return result
    }

    /// 规范化持久化列表：去重、去掉已断开。
    static func sanitizedSelection(
        _ ids: [CGDirectDisplayID],
        connected: [CGDirectDisplayID]
    ) -> [CGDirectDisplayID] {
        let connectedSet = Set(connected)
        var seen = Set<CGDirectDisplayID>()
        var out: [CGDirectDisplayID] = []
        for id in ids {
            guard connectedSet.contains(id), !seen.contains(id) else { continue }
            seen.insert(id)
            out.append(id)
        }
        return out
    }

    /// 切换勾选：可多选；取消时若会清空则保持原选（至少一块屏挂岛）。
    static func selectionAfterToggle(
        displayID: CGDirectDisplayID,
        current: [CGDirectDisplayID],
        connected: [CGDirectDisplayID]
    ) -> [CGDirectDisplayID] {
        var next = current
        if let idx = next.firstIndex(of: displayID) {
            guard next.count > 1 else { return sanitizedSelection(current, connected: connected) }
            next.remove(at: idx)
        } else {
            next.append(displayID)
        }
        return sanitizedSelection(next, connected: connected)
    }

    /// 各屏一起展开：仅瞬时 / 会议等 tip（`islandNotice` / `noticeSticky`）。
    /// 其余一律按屏独立——悬停、媒体大面板、`liveOpen`、控制台、货架、设置预览、终局等。
    /// 收起待命（音乐 / 下载 / 计时）内容本身跨屏共享，不依赖本判定。
    static func isSharedAcrossDisplaysExpandReason(_ reason: String) -> Bool {
        if reason.contains("islandNotice") { return true }
        if reason.hasPrefix("noticeSticky") { return true }
        if reason.hasPrefix("expandAlready:islandNotice") { return true }
        if reason.hasPrefix("expandAlready:noticeSticky") { return true }
        return false
    }

    /// 展开是否只针对指针所在屏（默认 true；仅 tip 为 false）。
    static func isPerDisplayExpandReason(_ reason: String) -> Bool {
        !isSharedAcrossDisplaysExpandReason(reason)
    }

    /// 悬停收起：已展开且指针不在该屏保展开区 → 应收（外接在内置上方时，焦点已切走也不得漏收）。
    static func shouldCollapseExpandedOverlayMissingPointer(
        isExpanded: Bool,
        pointerInRetention: Bool,
        keepsExpandedWithoutHover: Bool
    ) -> Bool {
        guard isExpanded, !keepsExpandedWithoutHover else { return false }
        return !pointerInRetention
    }

    /// 收起屏可否把待命尺寸写入共享 `viewModel.panelSize`。
    /// 它屏展开时禁止写入——否则外接待命会把内置媒体展开高压回刘海，音乐大面板碎掉。
    static func shouldWriteCompactSizeToSharedViewModel(
        overlayIsExpanded: Bool,
        anySharedExpanded: Bool
    ) -> Bool {
        !overlayIsExpanded && !anySharedExpanded
    }

    /// 新建胶囊浮层是否先藏空闲黑条。
    /// 已有 tip / 待命内容时禁止初始 `alpha=0`，否则勾选加回外接屏会「岛失踪」一截。
    static func shouldInitiallyHideCapsuleIdle(
        isCapsule: Bool,
        hasNotice: Bool,
        hasCompactResident: Bool
    ) -> Bool {
        isCapsule && !hasNotice && !hasCompactResident
    }

    /// 勾选变更必须同步 `applySelectedDisplays()`；禁止再挂 `$selectedDisplayIDs` Combine sink（会落后一拍乱套）。
    static let displaySelectionAppliesSynchronously = true

    /// `relayout` 是否还要对勾选做拔插 reconcile。勾选路径禁止，否则回写再挂窗连环建拆。
    static func shouldReconcileSelectedDisplays(onRelayoutReason reason: String) -> Bool {
        reason != "displaySelection"
    }

    /// 已有浮层是否因本次挂窗刷新 SwiftUI root。勾选且几何未变时跳过，减少闪一下。
    static func shouldRefreshExistingOverlayRoot(
        reason: String,
        geometryChanged: Bool
    ) -> Bool {
        geometryChanged || reason != "displaySelection"
    }

    /// 两份勾选是否等价（只认集合，忽略顺序）——避免顺序抖动触发无意义挂窗。
    static func selectionSetsEqual(
        _ a: [CGDirectDisplayID],
        _ b: [CGDirectDisplayID]
    ) -> Bool {
        Set(a) == Set(b)
    }

    /// tip 共享展开时，新加回的屏是否继承兄弟展开态。
    static func shouldInheritExpandedOnNewOverlay(
        hasNotice: Bool,
        anySiblingExpanded: Bool
    ) -> Bool {
        hasNotice && anySiblingExpanded
    }

    /// 拔插 reconcile 纯判定：顺序不同不写回；全空则回退全选。
    enum ReconcileSelectionResult: Equatable {
        case unchanged
        case replace([CGDirectDisplayID])
        case fallbackAllOnline([CGDirectDisplayID])
    }

    static func reconcileSelection(
        current: [CGDirectDisplayID],
        online: [CGDirectDisplayID]
    ) -> ReconcileSelectionResult {
        let sanitized = sanitizedSelection(current, connected: online)
        if sanitized.isEmpty, !online.isEmpty {
            return .fallbackAllOnline(online)
        }
        if !selectionSetsEqual(sanitized, current) {
            return .replace(sanitized)
        }
        return .unchanged
    }

    private static func nsScreen(for displayID: CGDirectDisplayID) -> NSScreen? {
        NSScreen.screens.first { $0.displayID == displayID }
    }
}
