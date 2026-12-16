import Foundation

/// 岛展示四档（产品 A/B/C/D；高 → 低）见 `docs/PRODUCT.md` §3：
///
/// | 档 | 成员 | 本文件锚点 |
/// |---|---|---|
/// | **A** | 取色 / 框选 | `exclusive` |
/// | **B** | 会议 / 正在播放 | 会议 `primary`；`mediaResident` |
/// | **C** | 下载 / 计时 | `downloadResident`；`focusResident`（下载 > 计时） |
/// | **D** | 瞬时 tip（含系统专注） | `secondary` FIFO |
///
/// 形态摘要：
/// - A → 满岛独占（清 D 队列）
/// - 非复制 D → **满岛覆盖**常驻
/// - 半岛五员可同存：会议 > 下载 > 计时 > 音乐 > 已复制；按序取前两翼（高左次右）
/// - 已复制只居右，且不挤掉更高右翼；两翼已满则等空位或超时
/// - 例：会议+音乐 → 左会议右音乐；下载+音乐 → 左下载右音乐；计时+音乐 → 左计时右音乐
///
/// 多条 D：**FIFO**，同时只一条。凡 `.dual` 一律 **dualFlush**。
enum IslandNoticeDisplayLane: Int, Equatable, Comparable {
    /// 产品 **D**（瞬时 tip）
    case secondary = 0
    /// 产品 **B** 中的会议 tip
    case primary = 1
    /// 产品 **A**（取色 / 框选）
    case exclusive = 2

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// 解析后的展示方案（驱动壳层 / 卡片）。
enum IslandNoticeLayout: Equatable {
    case empty
    case fullNotice(IslandNoticePayload)
    case fullFocus
    case fullMedia
    case fullDownload
    case dual(left: IslandNoticeLayoutSide, right: IslandNoticeLayoutSide)
}

enum IslandNoticeLayoutSide: Equatable {
    case notice(IslandNoticePayload)
    case focus
    case media
    case download
}

/// 主 / 次 / 常驻旗标快照。
struct IslandNoticeSlots: Equatable {
    /// **B** 会议 tip 等；音乐不走 payload，见 `mediaResident`。
    var primary: IslandNoticePayload?
    /// 当前可见的 **D**（「已复制」半岛右翼；其它满岛覆盖常驻）。
    var secondary: IslandNoticePayload?
    /// 等待中的 D（FIFO）。
    var secondaryQueue: [IslandNoticePayload] = []
    /// **C** 计时进行中（半岛序第三；与更高员并排时居右或等右翼；被 D 满岛盖后 tip 撤再露）。
    var focusResident: Bool = false
    /// **B** 音乐播放中（半岛序第四；可与会议/下载/计时并排居右或等右翼；被 D 满岛盖后 tip 撤再露）。
    var mediaResident: Bool = false
    /// **C** 浏览器下载常驻（半岛序第二；高于计时/音乐；单独=全岛；被 D 满岛盖后 tip 撤再露）。
    var downloadResident: Bool = false

    var current: IslandNoticePayload? { primary ?? secondary }

    var isEmpty: Bool {
        primary == nil && secondary == nil && secondaryQueue.isEmpty
            && !focusResident && !mediaResident && !downloadResident
    }

    var hasNoticePayload: Bool {
        primary != nil || secondary != nil
    }

    /// 通知页需要上岛：有 tip，或 B 音乐与 C 并排。
    var needsNoticePage: Bool {
        hasNoticePayload
    }

    var ids: [String] {
        ([primary?.id, secondary?.id].compactMap { $0 }) + secondaryQueue.map(\.id)
    }

    func contains(id: String) -> Bool {
        primary?.id == id
            || secondary?.id == id
            || secondaryQueue.contains(where: { $0.id == id })
    }

    var anyKeepsExpandedWithoutHover: Bool {
        // 半岛（dual）：左右各一个小面板就是默认收起态，不允许任何 tip 钉住展开。
        // 全岛才有钉住展开的可能（外设接入/本机电量等大面板）。
        if case .dual = resolvedLayout { return false }
        return (primary?.keepsExpandedWithoutHover == true)
            || (secondary?.keepsExpandedWithoutHover == true)
    }

    /// 槽内是否有「设置会话中仍可程序展开」的瞬时 tip。
    var anyExpandsDuringSettingsSession: Bool {
        (primary?.expandsDuringSettingsSession == true)
            || (secondary?.expandsDuringSettingsSession == true)
    }

    var anyUsesNotchWingChrome: Bool {
        switch resolvedLayout {
        case .fullFocus, .fullMedia, .fullDownload, .dual, .empty:
            // 双槽一律左右 flush 小岛，勿抬会议双翼宽；单独专注/音乐不走翼 tip。
            return false
        case .fullNotice(let p):
            // 仅「满岛单 tip」（如只有会议 / 两 B 时只留会议）才用双翼壳。
            return p.usesNotchWingChrome
        }
    }

    /// 当前满岛翼 tip 是否外设窄翼（预备宽 / 可点区抬升须对齐，禁止再抬成会议翼）。
    var anyUsesCompactPeripheralWing: Bool {
        switch resolvedLayout {
        case .fullNotice(let p):
            return p.usesCompactPeripheralWing
        default:
            return false
        }
    }

    /// 当前满岛通知是否走展开态大面板（外设接入 / 本机电量）。
    var anyUsesExpandedNoticePanel: Bool {
        switch resolvedLayout {
        case .fullNotice(let p):
            return p.usesExpandedNoticePanel
        default:
            return false
        }
    }

    /// 当前满岛翼 tip 是否网络略收翼。
    var anyUsesNetworkLinkWing: Bool {
        switch resolvedLayout {
        case .fullNotice(let p):
            return p.usesNetworkLinkWing
        default:
            return false
        }
    }

    /// 当前翼 tip 预备单侧翼宽（按 tip 内容收窄，禁止一律会议翼）。
    var wingTipPreparedWingWidth: CGFloat {
        if anyUsesCompactPeripheralWing {
            return IslandChrome.preparedPeripheralWingWidth
        }
        if anyUsesNetworkLinkWing {
            return IslandChrome.preparedNetworkLinkWingWidth
        }
        if case .fullNotice(let payload) = resolvedLayout {
            switch payload {
            case .aiUsageAlert:
                return IslandChrome.preparedAIUsageWingWidth
            case .moveReminder:
                return IslandChrome.preparedMoveReminderWingWidth
            case .ramPressure:
                return IslandChrome.preparedRAMPressureWingWidth
            case .meetingLead:
                return IslandChrome.preparedMeetingWingWidth
            default:
                break
            }
        }
        return IslandChrome.preparedWingWidth
    }

    /// 仅真实无刘海胶囊才「hugs」；有刘海禁把额度/久坐/RAM 强行缩成贴摄像头小胶囊（内容进盲区）。
    /// 保留 API 供 Controller 查询；恒 false——胶囊态走 `geometry.isCapsulePresentation`。
    var wingTipHugsContentWidth: Bool { false }

    /// 任意 `.dual` 都走贴刘海左右 flush；单独进程结束等走 dualFlush 双翼。
    var usesDualFlushChrome: Bool {
        if case .dual = resolvedLayout { return true }
        if case .fullNotice(let payload) = resolvedLayout {
            return payload.usesDualFlushSoloChrome
        }
        return false
    }

    /// 双槽且右侧是「已复制」Ø32：左翼可加宽，右翼不要再铺整块黑底。
    var usesDualFlushWithRightOrb: Bool {
        guard usesDualFlushChrome,
              case .dual(_, let right) = resolvedLayout,
              case .notice(let payload) = right
        else { return false }
        return payload.usesNotchRightOrbChrome
    }

    /// 单独 tip 只要右翼半块时跳过左翼黑底；当前无此态（RAM 单独走整块翼）。
    var usesDualFlushTrailingOnly: Bool {
        guard case .fullNotice(let payload) = resolvedLayout else { return false }
        return payload.usesDualFlushTrailingOnlyChrome
    }

    /// 历史进程结束 tip 用过紧凑双翼；功能已撤，恒 false。
    var usesDualFlushCompactWings: Bool { false }

    var dualFlushWingWidth: CGFloat {
        usesDualFlushCompactWings
            ? IslandChrome.dualFlushCompactWingWidth
            : IslandChrome.dualFlushLeftWingWidth
    }

    var anyUsesNotchRightOrbChrome: Bool {
        // 「已复制」单独满岛用圆岛；与常驻 dual 时走右翼 Ø32（usesDualFlushWithRightOrb）。
        if case .fullNotice(let payload) = resolvedLayout {
            return payload.usesNotchRightOrbChrome
        }
        return false
    }

    var isDual: Bool {
        if case .dual = resolvedLayout { return true }
        return false
    }

    var resolvedLayout: IslandNoticeLayout {
        IslandNoticeSlotPolicy.resolvedLayout(self)
    }
}

/// 双槽投递 / 撤回 / 布局纯函数。
enum IslandNoticeSlotPolicy {
    static func applying(
        incoming: IslandNoticePayload,
        to slots: IslandNoticeSlots
    ) -> IslandNoticeSlots? {
        let lane = incoming.displayLane

        if lane == .exclusive {
            var next = slots
            next.primary = incoming
            next.secondary = nil
            next.secondaryQueue = []
            return next
        }

        if slots.primary?.displayLane == .exclusive {
            return nil
        }

        switch lane {
        case .exclusive:
            return nil

        case .primary:
            if let existing = slots.primary,
               existing.id != incoming.id,
               existing.displayLane == .primary,
               incoming.preemptionRank < existing.preemptionRank
            {
                return nil
            }
            var next = slots
            next.primary = incoming
            return next

        case .secondary:
            return applySecondary(incoming, to: slots)
        }
    }

    /// D：同时只展示一条；已有可见 D 时按出现顺序入队。
    private static func applySecondary(
        _ incoming: IslandNoticePayload,
        to slots: IslandNoticeSlots
    ) -> IslandNoticeSlots? {
        var next = slots
        if let existing = slots.secondary {
            if existing.id == incoming.id {
                next.secondary = incoming
                return next
            }
            if let idx = next.secondaryQueue.firstIndex(where: { $0.id == incoming.id }) {
                next.secondaryQueue[idx] = incoming
            } else {
                next.secondaryQueue.append(incoming)
            }
            return next
        }
        next.secondary = incoming
        return next
    }

    static func dismissing(id: String?, from slots: IslandNoticeSlots) -> IslandNoticeSlots {
        guard let id else {
            return IslandNoticeSlots(
                focusResident: slots.focusResident,
                mediaResident: slots.mediaResident,
                downloadResident: slots.downloadResident
            )
        }
        var next = slots
        if next.primary?.id == id {
            next.primary = nil
        }
        if next.secondary?.id == id {
            if next.secondaryQueue.isEmpty {
                next.secondary = nil
            } else {
                next.secondary = next.secondaryQueue.removeFirst()
            }
        } else {
            next.secondaryQueue.removeAll { $0.id == id }
        }
        return next
    }

    static func withFocusResident(_ enabled: Bool, slots: IslandNoticeSlots) -> IslandNoticeSlots {
        var next = slots
        next.focusResident = enabled
        return next
    }

    static func withMediaResident(_ enabled: Bool, slots: IslandNoticeSlots) -> IslandNoticeSlots {
        var next = slots
        next.mediaResident = enabled
        return next
    }

    static func withDownloadResident(_ enabled: Bool, slots: IslandNoticeSlots) -> IslandNoticeSlots {
        var next = slots
        next.downloadResident = enabled
        return next
    }

    /// 布局解析（A > 满岛非复制 D > 半岛；半岛内会议 > 下载 > 计时 > 音乐 > 已复制）。
    /// 契约在 `LockedInvariants.LayoutMatrix`（未授权禁改）。
    static func resolvedLayout(_ slots: IslandNoticeSlots) -> IslandNoticeLayout {
        LockedInvariants.LayoutMatrix.resolvedLayout(slots)
    }
}

extension IslandNoticePayload {
    var displayLane: IslandNoticeDisplayLane {
        switch self {
        case .colorPickTip, .ocrSelectTip, .screenCaptureTip, .screenRecordTip:
            return .exclusive
        case .meetingLead:
            return .primary
        case .clipboardCaptureHint, .moveReminder,
             .peripheralLowBattery, .peripheralFullCharge, .peripheralConnected,
             .macBatteryCharging, .macBatteryLow, .macBatteryFull, .macBatteryUnplugged,
             .networkWifiConnected, .networkWiredConnected, .networkVPNConnected,
             .networkWifiDisconnected, .networkVPNDisconnected,
             .systemFocusOn, .systemFocusOff,
             .aiUsageAlert, .ramPressure:
            // D（含系统专注 tip）：靠右半块 / 单独满岛；多条 FIFO。与 C 计时无关。
            return .secondary
        }
    }
}
