import AppKit
import SwiftUI

/// 会前提示紧迫度：三档统一白 / #C66963 / iOS 淡红。
enum MeetingLeadUrgency: String, CaseIterable, Identifiable, Hashable {
    case relaxed
    case warning
    case critical

    var id: String { rawValue }

    /// >5 分充裕；≤5 且 >2 分临近；≤2 分（含已开始）紧急。
    static func resolve(secondsToStart: TimeInterval) -> MeetingLeadUrgency {
        if secondsToStart > 5 * 60 { return .relaxed }
        if secondsToStart > 2 * 60 { return .warning }
        return .critical
    }

    /// 充裕白 / 临近 #C66963 / 紧急 iOS 淡红 #FF453A。
    var accent: Color {
        switch self {
        case .relaxed:
            return .white
        case .warning:
            return Color(red: 198.0/255, green: 105.0/255, blue: 99.0/255)
        case .critical:
            return Color(red: 1.0, green: 0.271, blue: 0.227)
        }
    }

    var settingsTint: Color { accent }

    /// 满岛 / 半岛左标：三档一律临近态视频（PRODUCT §5.1）；颜色仍跟紧迫度。
    var symbolName: String { "video.fill" }

    /// 半岛半块与满岛同标 `video.fill`（禁再切 calendar / 电波）。
    var flushSymbolName: String { symbolName }

    /// 半岛半块强调色：充裕用 info 蓝，临近/紧急跟满岛琥珀/红。
    var flushAccent: Color { flushSeverity.accent }

    var stageTitle: String {
        switch self {
        case .relaxed: return L10n.Meeting.urgencyRelaxed
        case .warning: return L10n.Meeting.urgencyWarning
        case .critical: return L10n.Meeting.urgencyCritical
        }
    }

    var stageBadge: String {
        switch self {
        case .relaxed: return L10n.Meeting.urgencyRelaxedBadge
        case .warning: return L10n.Meeting.urgencyWarningBadge
        case .critical: return L10n.Meeting.urgencyCriticalBadge
        }
    }

    var joinTitle: String {
        L10n.Meeting.joinEnter
    }

    /// 倒计时数字色：充裕白字，临近/紧急跟强调色。
    var timerColor: Color {
        switch self {
        case .relaxed: return .white
        case .warning, .critical: return accent
        }
    }

    /// 满岛 tip 入会钮字色（原样）。
    var joinForeground: Color {
        switch self {
        case .relaxed: return .black
        case .warning: return Color(red: 0.984, green: 0.749, blue: 0.141)
        case .critical: return .white
        }
    }

    /// 满岛 tip 入会钮底色（原样）。
    var joinBackground: Color {
        switch self {
        case .relaxed: return .white
        case .warning: return accent.opacity(0.25)
        case .critical: return accent
        }
    }

    var joinBorder: Color? {
        switch self {
        case .warning: return accent.opacity(0.40)
        case .relaxed, .critical: return nil
        }
    }

    /// 仅半块 flush 翼悬停 morph 底色；禁止拿去改满岛入会钮。
    var joinMorphBackground: Color {
        switch self {
        case .relaxed: return IslandFlushWingStyle.joinFill
        case .warning, .critical: return accent
        }
    }

    /// 仅半块 flush 档位映射；满岛仍用 `accent` 原色。
    var flushSeverity: IslandFlushWingStyle.Severity {
        switch self {
        case .relaxed: return .info
        case .warning: return .warning
        case .critical: return .danger
        }
    }
}

/// 会议岛 tip：满岛左图标+倒计时 / 右会议名，悬停 morph 入会；半岛半块仍倒计时悬停入会。
/// 壳层 `usesNotchWingChrome`；根视图禁止外圈 padding。
struct MeetingIslandCardView: View {
    let title: String
    let secondsToStart: TimeInterval
    let showJoin: Bool
    let showAuth: Bool
    var startDate: Date? = nil
    var compact: Bool = false
    /// 非 nil 时画单侧 flush 胶囊（双槽左/右），不再撑满双翼。
    var flushSide: IslandFlushWingStyle.Side? = nil
    /// 真岛双槽：只画内容，不套黑胶囊（对齐音乐左翼；壳层已铺 flush 黑底）。
    var bareWingContent: Bool = false
    var previewNotchWidth: CGFloat = 110
    var onJoin: (() -> Void)?
    var onRequestAuth: (() -> Void)?

    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandNotchHeight) private var envNotchHeight
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    /// 指针是否落在本屏岛上（展开态唯一入口）。
    @Environment(\.islandPointerInside) private var pointerInside
    /// 双翼半岛：指针所在侧。
    @Environment(\.islandHoverWingSide) private var hoverWingSide

    private var urgency: MeetingLeadUrgency {
        MeetingLeadUrgency.resolve(secondsToStart: secondsToStart)
    }

    private var notchWidth: CGFloat {
        compact ? previewNotchWidth : max(envNotchWidth, 110)
    }

    private var barHeight: CGFloat {
        if flushSide != nil { return IslandFlushWingStyle.height }
        if compact { return 30 }
        return max(envNotchHeight, 32)
    }

    /// 真岛满岛翼宽；须与 `IslandChrome.preparedMeetingWingWidth` 同值（自动化锁）。
    static let liveWingWidth: CGFloat = IslandChrome.preparedMeetingWingWidth

    /// 满岛会议名轮播上限：超长会议名转轮播，不把岛撑得过宽。
    static let liveTitleCap: CGFloat = 96

    /// 左右翼等宽，决定整岛宽度；库卡翼行由 chrome 定 183（90×2+3），留白才与其它 tip 一致。
    private var wingWidth: CGFloat { compact ? 90 : Self.liveWingWidth }

    private var totalWidth: CGFloat {
        IslandChrome.wingTipContentWidth(
            wingWidth: wingWidth,
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    /// 半块 flush：指针落在本翼 → 外缘追加「入会 / 授权」（该翼加宽）。
    private var showsFlushJoinMorph: Bool {
        flushSide != nil
            && hoverWingSide == flushSide
            && (showAuth || showJoin)
    }

    /// 满岛：指针落在岛上 → 右翼会议名 + 入会 / 授权（壳随内容加宽）。
    private var showsFullJoinMorph: Bool {
        flushSide == nil && pointerInside && (showAuth || showJoin)
    }

    /// 满岛是否处于展开态（指针在岛上）：左翼换视频图标 + 倒计时，右翼出会议名。
    private var showsFullExpanded: Bool {
        flushSide == nil && pointerInside
    }

    var body: some View {
        Group {
            if let flushSide {
                flushCapsule(side: flushSide)
            } else {
                fullWingBody
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityText)
    }

    private var fullWingBody: some View {
        // 收缩：日历图标（带日期）+ 时钟 | 倒计时（无任何按钮）。
        // 展开（指针在岛上）：video.fill + 倒计时 | 会议名 + 入会 / 授权（壳随内容加宽）。
        IslandNotchWingTipRow(
            centerClearWidth: IslandChrome.wingTipCenterClearWidth(
                notchWidth: notchWidth,
                isCapsulePresentation: usesCapsulePresentation
            ),
            height: barHeight
        ) {
            Group {
                if showsFullExpanded { hoverLeftCluster } else { idleLeftCluster }
            }
        } right: {
            Group {
                if showsFullExpanded { rightCluster } else { idleRightCluster }
            }
        }
        .contentShape(Rectangle())
        .animation(.easeOut(duration: 0.18), value: showsFullExpanded)
        .animation(.easeOut(duration: 0.18), value: showsFullJoinMorph)
    }

    /// 双槽半块专用：外图标 | 倒计时；指针落在本翼 → 信息簇外缘追加「入会 / 授权」并加宽该翼。
    private func flushCapsule(side: IslandFlushWingStyle.Side) -> some View {
        let shape = IslandFlushWingStyle.capsuleShape(side: side)
        let spacer = bareWingContent
            ? IslandFlushWingStyle.bareContentSpacerMin
            : CGFloat(4)
        let flushTint = urgency.flushAccent
        let idleCluster = HStack(spacing: IslandFlushWingStyle.iconLabelSpacing) {
            // 三档统一 video.fill；充裕半岛仍用 info 蓝。
            Image(systemName: urgency.flushSymbolName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(flushTint)
                .symbolRenderingMode(.monochrome)
            Text(Self.countdownText(secondsToStart: secondsToStart))
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(urgency.timerColor)
                .monospacedDigit()
                .lineLimit(1)
        }

        let joinRow = HStack(spacing: 4) {
            Text(showAuth ? L10n.Common.authorize : urgency.joinTitle)
                .font(.system(size: 13, weight: .semibold))
            Image(systemName: "arrow.forward")
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(Color.white)

        let row = HStack(spacing: 0) {
            if showsFlushJoinMorph, side == .leading {
                joinRow
                    .padding(.trailing, IslandHoverExpandedMetrics.actionsSpacing)
            }
            idleCluster
            if showsFlushJoinMorph {
                if side == .trailing {
                    joinRow
                        .padding(.leading, IslandHoverExpandedMetrics.actionsSpacing)
                }
            } else if !bareWingContent {
                // 真岛 bare：尾部不留占位，簇才贴得到刘海侧 2pt（`islandBareFlushWingContent` 按侧对齐）；
                // 样张（非 bare）保留尾部占位，簇贴外缘。
                Spacer(minLength: spacer)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)

        let stack = ZStack {
            if bareWingContent {
                row.islandBareFlushWingContent(side: side)
            } else {
                row.padding(.horizontal, IslandFlushWingStyle.horizontalPadding)
            }
        }

        let tap = {
            guard showsFlushJoinMorph else { return }
            if showAuth {
                onRequestAuth?()
            } else if showJoin {
                onJoin?()
            }
        }

        if bareWingContent {
            // 壳层已铺黑底；只出内容。
            return AnyView(
                stack
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(.easeOut(duration: 0.18), value: showsFlushJoinMorph)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: tap)
            )
        }
        return AnyView(
            stack
                .frame(width: IslandFlushWingStyle.width, height: IslandFlushWingStyle.height)
                .background(shape.fill(Color.black))
                .clipShape(shape)
                .animation(.easeOut(duration: 0.18), value: showsFlushJoinMorph)
                .contentShape(shape)
                .onTapGesture(perform: tap)
        )
    }

    // MARK: - Idle Left（收缩态：日历 + 时钟图标）

    /// 会议日期数字（几号），用于叠在日历图标上。
    private var dayOfMonth: Int? {
        guard let startDate else { return nil }
        let cal = Calendar.current
        return cal.component(.day, from: startDate)
    }

    private var idleLeftCluster: some View {
        HStack(spacing: 4) {
            // 日历图标 + 日期
            calendarDayIcon
                .foregroundStyle(urgency.accent)
            // 时钟图标
            Image(systemName: "clock")
                .font(.system(size: compact ? 10 : 11, weight: .semibold))
                .foregroundStyle(urgency.accent)
        }
    }

    /// 日历图标：SF `calendar` + 叠中央日期数字（有 startDate 才叠）。
    private var calendarDayIcon: some View {
        ZStack {
            Image(systemName: "calendar")
                .font(.system(size: compact ? 10 : 11, weight: .semibold))
            if let day = dayOfMonth {
                Text("\(day)")
                    .font(.system(size: compact ? 6 : 7, weight: .bold, design: .rounded))
                    .offset(y: compact ? -0.5 : -0.5)
            }
        }
        .frame(width: compact ? 15 : 16, height: compact ? 15 : 16)
    }

    // MARK: - Idle Right（收缩态：倒计时）

    private var idleRightCluster: some View {
        Text(Self.countdownText(secondsToStart: secondsToStart))
            .font(.system(size: compact ? 10.5 : 11, weight: .semibold, design: .monospaced))
            .foregroundStyle(urgency.accent)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .monospacedDigit()
    }

    // MARK: - Hover Left（悬停态：video.fill + 倒计时）

    private var hoverLeftCluster: some View {
        HStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(urgency.accent.opacity(0.20))
                Image(systemName: urgency.symbolName)
                    .font(.system(size: compact ? 10 : 11, weight: .semibold))
                    .foregroundStyle(urgency.accent)
            }
            .frame(width: compact ? 15 : 16, height: compact ? 15 : 16)
            .layoutPriority(1)

            Text(Self.countdownText(secondsToStart: secondsToStart))
                .font(.system(size: compact ? 10.5 : 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(urgency.timerColor)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .monospacedDigit()
                // 贴内容排布：行按固有宽留刘海侧 2pt，勿 fixedSize 画进空位。
        }
    }

    // MARK: - Right（满岛展开态：会议名 + 入会 / 授权）

    /// 展开态右翼：会议名（超长转轮播）+ 入会 / 授权钮并列（壳随内容加宽，信息不被按钮挤掉）。
    private var rightCluster: some View {
        // 右簇贴刘海侧（leading）；会议名按固有宽贴内容。
        return HStack(spacing: IslandHoverExpandedMetrics.actionsSpacing) {
            if compact {
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.92))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            } else {
                IslandCompactTitleMarquee(
                    text: title,
                    animated: true,
                    hugMaxWidth: Self.liveTitleCap,
                    fontSize: 11,
                    fontWeight: .medium,
                    foreground: Color.white.opacity(0.92),
                    logTag: "Meeting"
                )
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if showsFullJoinMorph {
                if showAuth {
                    actionPill(
                        title: L10n.Common.authorize,
                        foreground: .black,
                        background: .white,
                        border: nil,
                        pulsing: false
                    ) {
                        onRequestAuth?()
                    }
                } else if showJoin {
                    actionPill(
                        title: urgency.joinTitle,
                        foreground: urgency.joinForeground,
                        background: urgency.joinBackground,
                        border: urgency.joinBorder,
                        pulsing: urgency == .critical
                    ) {
                        onJoin?()
                    }
                    .accessibilityLabel(L10n.Meeting.joinA11y)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    private func actionPill(
        title: String,
        foreground: Color,
        background: Color,
        border: Color?,
        pulsing: Bool,
        action: @escaping () -> Void
    ) -> some View {
        // AppKit 按钮：其它 App 前台时 SwiftUI Button 常首击无响应；NSButton + acceptsFirstMouse 可靠。
        MeetingLeadAppKitPillButton(
            title: title,
            foreground: NSColor(foreground),
            background: NSColor(background),
            border: border.map { NSColor($0) },
            compact: compact,
            pulsing: pulsing,
            action: action
        )
        // 高度锁定；整颗胶囊都是热区（见 NSButton hitTest）。
        .frame(height: MeetingLeadAppKitPillButton.fixedHeight(compact: compact))
        .fixedSize(horizontal: true, vertical: true)
    }

    private var accessibilityText: String {
        let timer = Self.countdownText(secondsToStart: secondsToStart)
        if showAuth {
            return "\(title)，\(timer)，\(L10n.Common.authorize)"
        }
        if showJoin {
            return "\(title)，\(timer)，\(urgency.joinTitle)"
        }
        return "\(title)，\(timer)"
    }

    // MARK: - Formatters / samples

    static func countdownText(secondsToStart: TimeInterval) -> String {
        let total = max(0, Int(ceil(secondsToStart)))
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// 设置 / 库卡 / 图鉴样张。`flushSide` 非 nil 时只出半岛自身半翼。
    static func previewSample(
        urgency: MeetingLeadUrgency = .relaxed,
        compact: Bool = false,
        flushSide: IslandFlushWingStyle.Side? = nil
    ) -> MeetingIslandCardView {
        let seconds: TimeInterval
        let title: String
        switch urgency {
        case .relaxed:
            seconds = 9 * 60 + 42
            title = L10n.Meeting.previewSampleTitleRelaxed
        case .warning:
            seconds = 4 * 60 + 30
            title = L10n.Meeting.previewSampleTitleWarning
        case .critical:
            seconds = 1 * 60 + 15
            title = L10n.Meeting.previewSampleTitleCritical
        }
        return MeetingIslandCardView(
            title: title,
            secondsToStart: seconds,
            showJoin: true,
            showAuth: false,
            startDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()),
            compact: compact,
            flushSide: flushSide,
            previewNotchWidth: compact ? 100 : 110
        )
    }
}

/// 会前提示操作钮：AppKit `NSButton`，其它 App 在前台时仍吃得下首击。
private struct MeetingLeadAppKitPillButton: NSViewRepresentable {
    let title: String
    let foreground: NSColor
    let background: NSColor
    let border: NSColor?
    let compact: Bool
    let pulsing: Bool
    let action: () -> Void

    static func fixedHeight(compact: Bool) -> CGFloat { compact ? 18 : 20 }

    func makeCoordinator() -> Coordinator {
        Coordinator(action: action)
    }

    func makeNSView(context: Context) -> MeetingLeadPillNSButton {
        let button = MeetingLeadPillNSButton(compact: compact)
        button.target = context.coordinator
        button.action = #selector(Coordinator.tap(_:))
        button.apply(
            title: title,
            foreground: foreground,
            background: background,
            border: border,
            pulsing: pulsing
        )
        return button
    }

    func updateNSView(_ button: MeetingLeadPillNSButton, context: Context) {
        context.coordinator.action = action
        button.apply(
            title: title,
            foreground: foreground,
            background: background,
            border: border,
            pulsing: pulsing
        )
    }

    final class Coordinator: NSObject {
        var action: () -> Void
        init(action: @escaping () -> Void) { self.action = action }

        @objc func tap(_ sender: Any?) {
            AppLog.warn("Meeting", "AppKit 入会按钮已点击")
            action()
        }
    }
}

private final class MeetingLeadPillNSButton: NSButton {
    private let compact: Bool
    private let fixedHeight: CGFloat
    private var pulseTimer: Timer?
    private var pulseDimmed = false
    private var baseBackground = NSColor.white

    init(compact: Bool) {
        self.compact = compact
        self.fixedHeight = MeetingLeadAppKitPillButton.fixedHeight(compact: compact)
        super.init(frame: .zero)
        isBordered = false
        setButtonType(.momentaryLight)
        isEnabled = true
        focusRingType = .none
        wantsLayer = true
        layer?.masksToBounds = true
        // 禁止系统按压态改高度 / 缩进。
        (cell as? NSButtonCell)?.highlightsBy = []
        (cell as? NSButtonCell)?.showsStateBy = []
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        let font = NSFont.systemFont(ofSize: compact ? 9.5 : 10, weight: .semibold)
        let textSize = (title as NSString).size(withAttributes: [.font: font])
        let hPad: CGFloat = compact ? 7 : 8
        return NSSize(
            width: ceil(textSize.width) + hPad * 2,
            height: fixedHeight
        )
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// 整颗胶囊 bounds 都可点，不限于文字字形。
    override func hitTest(_ point: NSPoint) -> NSView? {
        bounds.contains(point) ? self : nil
    }

    func apply(
        title: String,
        foreground: NSColor,
        background: NSColor,
        border: NSColor?,
        pulsing: Bool
    ) {
        self.title = title
        baseBackground = background
        let font = NSFont.systemFont(ofSize: compact ? 9.5 : 10, weight: .semibold)
        attributedTitle = NSAttributedString(
            string: title,
            attributes: [
                .font: font,
                .foregroundColor: foreground
            ]
        )
        layer?.cornerRadius = fixedHeight / 2
        paintBackground(dimmed: pulseDimmed && pulsing)
        if let border {
            layer?.borderWidth = 1
            layer?.borderColor = border.cgColor
        } else {
            layer?.borderWidth = 0
            layer?.borderColor = nil
        }
        invalidateIntrinsicContentSize()
        setPulsing(pulsing)
    }

    private func paintBackground(dimmed: Bool) {
        let fill = dimmed
            ? baseBackground.withAlphaComponent(max(0.55, baseBackground.alphaComponent * 0.72))
            : baseBackground
        layer?.backgroundColor = fill.cgColor
        // 控件本身保持不透明，避免 alpha 动画把边缘点穿。
        alphaValue = 1
    }

    private func setPulsing(_ enabled: Bool) {
        pulseTimer?.invalidate()
        pulseTimer = nil
        pulseDimmed = false
        paintBackground(dimmed: false)
        guard enabled else { return }
        let timer = Timer(timeInterval: 0.9, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.pulseDimmed.toggle()
            self.paintBackground(dimmed: self.pulseDimmed)
        }
        RunLoop.main.add(timer, forMode: .common)
        pulseTimer = timer
    }

    deinit {
        pulseTimer?.invalidate()
    }
}
