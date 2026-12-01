import AppKit
import CoreGraphics
import Foundation

/// 灵动岛可上屏的显示器选择：多选；默认全选在线物理屏。
/// 枚举用 `CGGetOnlineDisplayList`：镜像时 `NSScreen.screens` 往往只剩 1 块，物理屏仍应全部列出。
/// 有刘海 → 贴合刘海；无刘海 → 胶囊（系统 `safeAreaInsets` / `auxiliaryTop*Area` 判定）。
///
/// **判决类契约**一律转发 `LockedInvariants.MultiDisplay`；本类型只做屏枚举 / 挂窗解析等 I/O 与壳。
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

    typealias ReconcileSelectionResult = LockedInvariants.MultiDisplay.ReconcileSelectionResult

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

    // MARK: - LockedInvariants.MultiDisplay 转发（禁止在此再抄判决）

    static func sanitizedSelection(
        _ ids: [CGDirectDisplayID],
        connected: [CGDirectDisplayID]
    ) -> [CGDirectDisplayID] {
        LockedInvariants.MultiDisplay.sanitizedSelection(ids, connected: connected)
    }

    static func selectionAfterToggle(
        displayID: CGDirectDisplayID,
        current: [CGDirectDisplayID],
        connected: [CGDirectDisplayID]
    ) -> [CGDirectDisplayID] {
        LockedInvariants.MultiDisplay.selectionAfterToggle(
            displayID: displayID,
            current: current,
            connected: connected
        )
    }

    static func isSharedAcrossDisplaysExpandReason(_ reason: String) -> Bool {
        LockedInvariants.MultiDisplay.isSharedAcrossDisplaysExpandReason(reason)
    }

    static func isPerDisplayExpandReason(_ reason: String) -> Bool {
        LockedInvariants.MultiDisplay.isPerDisplayExpandReason(reason)
    }

    static func shouldCollapseExpandedOverlayMissingPointer(
        isExpanded: Bool,
        pointerInRetention: Bool,
        keepsExpandedWithoutHover: Bool
    ) -> Bool {
        LockedInvariants.MultiDisplay.shouldCollapseExpandedOverlayMissingPointer(
            isExpanded: isExpanded,
            pointerInRetention: pointerInRetention,
            keepsExpandedWithoutHover: keepsExpandedWithoutHover
        )
    }

    static func shouldWriteCompactSizeToSharedViewModel(
        overlayIsExpanded: Bool,
        anySharedExpanded: Bool
    ) -> Bool {
        LockedInvariants.MultiDisplay.shouldWriteCompactSizeToSharedViewModel(
            overlayIsExpanded: overlayIsExpanded,
            anySharedExpanded: anySharedExpanded
        )
    }

    static func shouldInitiallyHideCapsuleIdle(
        isCapsule: Bool,
        hasNotice: Bool,
        hasCompactResident: Bool
    ) -> Bool {
        LockedInvariants.MultiDisplay.shouldInitiallyHideCapsuleIdle(
            isCapsule: isCapsule,
            hasNotice: hasNotice,
            hasCompactResident: hasCompactResident
        )
    }

    static var displaySelectionAppliesSynchronously: Bool {
        LockedInvariants.MultiDisplay.displaySelectionAppliesSynchronously
    }

    static func shouldReconcileSelectedDisplays(onRelayoutReason reason: String) -> Bool {
        LockedInvariants.MultiDisplay.shouldReconcileSelectedDisplays(onRelayoutReason: reason)
    }

    static func shouldRefreshExistingOverlayRoot(
        reason: String,
        geometryChanged: Bool
    ) -> Bool {
        LockedInvariants.MultiDisplay.shouldRefreshExistingOverlayRoot(
            reason: reason,
            geometryChanged: geometryChanged
        )
    }

    static func selectionSetsEqual(
        _ a: [CGDirectDisplayID],
        _ b: [CGDirectDisplayID]
    ) -> Bool {
        LockedInvariants.MultiDisplay.selectionSetsEqual(a, b)
    }

    static func shouldInheritExpandedOnNewOverlay(
        hasNotice: Bool,
        anySiblingExpanded: Bool
    ) -> Bool {
        LockedInvariants.MultiDisplay.shouldInheritExpandedOnNewOverlay(
            hasNotice: hasNotice,
            anySiblingExpanded: anySiblingExpanded
        )
    }

    static func reconcileSelection(
        current: [CGDirectDisplayID],
        online: [CGDirectDisplayID]
    ) -> ReconcileSelectionResult {
        LockedInvariants.MultiDisplay.reconcileSelection(current: current, online: online)
    }

    private static func nsScreen(for displayID: CGDirectDisplayID) -> NSScreen? {
        NSScreen.screens.first { $0.displayID == displayID }
    }
}
