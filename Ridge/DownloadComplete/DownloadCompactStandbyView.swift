import AppKit
import SwiftUI

/// 下载常驻（产品 **C**，同档内高于计时；非瞬时 D tip）：
/// - **进行中全岛**：有刘海 = 左图标+`Download` | 中空 | 右 80% 进度+百分比；胶囊连续排布
/// - **进行中半岛**：上行图标 + `Download` + 百分比；底缘约 1.5pt 白边进度贴齐半岛边
/// - **完成**：全岛勾 + `Download` /「打开」；半岛 `Download` + 绿勾，悬停 morph「打开」
/// 根视图不加外圈 padding。测试台 tip 时长覆盖不影响本常驻。
struct DownloadCompactStandbyView: View {
    let fileName: String
    var phase: DownloadIslandPhase = .completed
    var speedBytesPerSecond: Double? = nil
    var progressFraction: Double? = nil
    var flushSide: IslandFlushWingStyle.Side? = nil
    var bareWingContent: Bool = false
    /// `nil`：真岛跟 `islandNotchWidth` 环境值；非 nil：预览样张固定中空宽
    /// （环境默认 160 会把 290 宽的库卡翼压到放不下「下载中」）。
    var previewNotchWidth: CGFloat? = nil
    /// 岛内左右留白：真岛 10；库卡/详情预览已由 chrome 统一 10pt，传 0 防叠两层。
    var contentHorizontalInset: CGFloat = 10
    var onTap: (() -> Void)? = nil

    @ObservedObject private var downloadSettings = DownloadCompleteSettings.shared
    @Environment(\.islandNotchWidth) private var envNotchWidth
    @Environment(\.islandUsesCapsulePresentation) private var usesCapsulePresentation
    /// 库卡预览翼行宽（`nil` = 真岛）；仅用于收窄全岛中空与 minWidth。
    @Environment(\.islandLibraryRowWidth) private var libraryRowWidth
    @State private var localHover = false

    private let checkGreen = Color(red: 0.325, green: 0.882, blue: 0.435)
    private let speedGreen = IslandFlushWingStyle.accentSuccess
    private let iconSide: CGFloat = 14
    private let leftClusterSpacing: CGFloat = IslandFlushWingStyle.iconLabelSpacing
    /// 全岛进度条基准高；绘制时 × `progressBarScale`（PRODUCT §5.16）。
    private static let progressBarHeight: CGFloat = 6
    /// 全岛右簇：进度条相对可用宽与高的比例。
    private static let progressBarScale: CGFloat = 0.8
    private static var scaledProgressBarHeight: CGFloat {
        progressBarHeight * progressBarScale
    }
    /// 半岛底边缘线高：贴齐翼底缘，禁再套全岛胶囊高（PRODUCT §5.16）。
    static let peninsulaEdgeProgressHeight: CGFloat = DownloadPeninsulaProgressMetrics.edgeLineHeight

    private var notchWidth: CGFloat {
        if let previewNotchWidth { return previewNotchWidth }
        return envNotchWidth > 40 ? envNotchWidth : 110
    }

    /// 有刘海时全岛中空宽度；胶囊态为 0（连续排布）。
    /// 库卡预览按 `islandLibraryRowWidth` 收中空（与 90 翼 tip 同档），只收宽、字号与高不变。
    private var centerClearWidth: CGFloat {
        if libraryRowWidth != nil {
            return SettingsIslandPreviewWidth.libraryPreviewCenterClear()
        }
        return IslandChrome.wingTipCenterClearWidth(
            notchWidth: notchWidth,
            isCapsulePresentation: usesCapsulePresentation
        )
    }

    /// 0…100 整数；无可信总长时为 0。
    private var progressPercentText: String {
        guard let fraction = progressFraction, fraction >= 0 else { return "0" }
        let pct = Int((min(1, fraction) * 100).rounded(.down))
        return "\(pct)"
    }

    private var showsOpenShortcutChip: Bool {
        flushSide == nil && downloadSettings.keyboardShortcutEnabled
    }

    private var openShortcutLabel: String {
        downloadSettings.hotKey.displayString
    }

    private var showsPeninsulaOpenMorph: Bool {
        flushSide != nil && localHover
    }

    var body: some View {
        Group {
            if flushSide != nil {
                peninsulaBody
                    .onHover { hovering in
                        if localHover != hovering {
                            localHover = hovering
                            AppLog.debug("Download", "下载半岛悬停", [
                                "hover": hovering,
                                "phase": phase.rawValue
                            ])
                        }
                    }
                    .animation(.easeOut(duration: 0.18), value: showsPeninsulaOpenMorph)
            } else {
                fullStandbyBody
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityHint(
            phase == .downloading
                ? L10n.DownloadComplete.tapHintDownloading
                : L10n.DownloadComplete.tapHint
        )
    }

    private func performTap() {
        if let onTap {
            onTap()
        } else {
            _ = DownloadCompleteSession.shared.handleClick()
        }
    }

    private var accessibilityTitle: String {
        if phase == .downloading {
            return "\(L10n.DownloadComplete.downloadingLabel)，\(progressPercentText)%"
        }
        return "\(L10n.DownloadComplete.openBadge)，\(L10n.DownloadComplete.downloadingLabel)"
    }

    // MARK: - 半岛（半翼）

    private var peninsulaBody: some View {
        let side = flushSide ?? .trailing
        let shape = IslandFlushWingStyle.capsuleShape(side: side)
        // 内容 ZStack；底边缘线叠在整翼壳上（clip 前），才是半岛轮廓边而非内容区悬浮条。
        let stack = ZStack {
            peninsulaIdleLayer
                .opacity(showsPeninsulaOpenMorph ? 0 : 1)
                .scaleEffect(showsPeninsulaOpenMorph ? 0.95 : 1)
                .allowsHitTesting(!showsPeninsulaOpenMorph)
            peninsulaOpenMorphLayer
                .opacity(showsPeninsulaOpenMorph ? 1 : 0)
                .scaleEffect(showsPeninsulaOpenMorph ? 1 : 0.95)
                .allowsHitTesting(showsPeninsulaOpenMorph)
        }
        .overlay(alignment: .bottom) {
            if phase == .downloading {
                DownloadPeninsulaEdgeProgress(fraction: progressFraction)
                    .opacity(showsPeninsulaOpenMorph ? 0 : 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }

        if bareWingContent {
            return AnyView(
                stack
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background {
                        if showsPeninsulaOpenMorph {
                            speedGreen.opacity(0.22)
                        }
                    }
                    .clipShape(shape)
            )
        }
        return AnyView(
            stack
                .frame(width: IslandFlushWingStyle.width, height: IslandFlushWingStyle.height)
                .background(
                    shape.fill(showsPeninsulaOpenMorph ? speedGreen.opacity(0.22) : Color.black)
                )
                .clipShape(shape)
        )
    }

    private var peninsulaIdleLayer: some View {
        Group {
            switch phase {
            case .downloading:
                peninsulaDownloadingHeader
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            case .completed:
                peninsulaCompletedRow
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture(perform: performTap)
        .accessibilityAddTraits(.isButton)
    }

    private var peninsulaDownloadingHeader: some View {
        let row = HStack(spacing: 0) {
            HStack(spacing: leftClusterSpacing) {
                leadIcon
                    .frame(width: iconSide)
                Text(L10n.DownloadComplete.downloadingLabel)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .lineLimit(1)
                    .layoutPriority(1)
            }
            Spacer(minLength: IslandFlushWingStyle.bareContentSpacerMin)
            Text(progressPercentText)
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white.opacity(0.95))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        if bareWingContent {
            return AnyView(row.islandBareFlushWingContent())
        }
        return AnyView(row.padding(.horizontal, IslandFlushWingStyle.horizontalPadding))
    }

    private var peninsulaCompletedRow: some View {
        let row = HStack(spacing: 0) {
            Text(L10n.DownloadComplete.downloadingLabel)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.95))
                .lineLimit(1)
                .layoutPriority(1)
            Spacer(minLength: IslandFlushWingStyle.bareContentSpacerMin)
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(checkGreen)
                .accessibilityHidden(true)
        }
        if bareWingContent {
            return AnyView(row.islandBareFlushWingContent())
        }
        return AnyView(row.padding(.horizontal, IslandFlushWingStyle.horizontalPadding))
    }

    /// 全岛进行中：有刘海 = 左翼 | 中空 | 右进度；左右翼均分剩余宽（跟父级宽，预览 290 / 真岛 380+ 皆可）。
    private var fullIslandDownloadingRow: some View {
        let clear = centerClearWidth
        let notchGap = clear > 0.5 ? IslandChrome.wingTipNotchSideGap : 0
        return HStack(spacing: 0) {
            fullIslandLeadCluster
                .padding(.leading, contentHorizontalInset)
                .padding(.trailing, notchGap)
                .frame(maxWidth: .infinity, alignment: .leading)
                .clipped()

            if clear > 0.5 {
                Color.clear
                    .frame(width: clear)
                    .layoutPriority(1)
                    .accessibilityHidden(true)
            }

            fullIslandTrailingProgressCluster
                .padding(.leading, notchGap)
                .padding(.trailing, contentHorizontalInset)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .clipped()
        }
    }

    private var fullIslandLeadCluster: some View {
        HStack(spacing: leftClusterSpacing) {
            leadIcon
                .frame(width: iconSide)
            Text(L10n.DownloadComplete.downloadingLabel)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.95))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .layoutPriority(1)
        }
    }

    /// 右簇：进度条宽/高 × scale 靠右 + 百分比（禁穿刘海中空）。
    private var fullIslandTrailingProgressCluster: some View {
        HStack(spacing: 8) {
            fullIslandProgressBarSlot
                .layoutPriority(0)
            Text(progressPercentText)
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .foregroundStyle(Color.white.opacity(0.95))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
        }
    }

    /// 右簇进度槽：条宽/高 × scale，**靠右**对齐。GeoReader 仅嵌在已定宽翼内，勿作全岛根。
    private var fullIslandProgressBarSlot: some View {
        Color.clear
            .frame(minWidth: 36, maxWidth: .infinity)
            .frame(height: Self.progressBarHeight)
            .overlay {
                GeometryReader { geo in
                    DownloadPeninsulaProgressBar(fraction: progressFraction)
                        .frame(
                            width: max(24, geo.size.width * Self.progressBarScale),
                            height: Self.scaledProgressBarHeight
                        )
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .trailing)
                }
            }
    }

    @ViewBuilder
    private var peninsulaOpenMorphLayer: some View {
        if onTap != nil {
            openBadgeChrome(title: L10n.DownloadComplete.openBadge, showShortcut: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
        } else {
            DownloadOpenAppKitButton(
                title: L10n.DownloadComplete.openBadge,
                shortcut: nil
            ) {
                AppLog.warn("Download", "AppKit 打开按钮已点击")
                performTap()
            }
            .frame(height: DownloadOpenAppKitButton.fixedHeight)
            .fixedSize(horizontal: true, vertical: true)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - 全岛

    /// 满岛：进行中中段 80% 进度行；完成 勾+Download · 打开。
    /// 禁止 GeometryReader：测试台 tipCell hugs + fixedSize 下理想宽≈0，会塌成竖条只剩图标（同媒体收起）。
    private var fullStandbyBody: some View {
        Group {
            switch phase {
            case .downloading:
                fullIslandDownloadingRow
                    .contentShape(Rectangle())
                    .onTapGesture(perform: performTap)
                    .accessibilityAddTraits(.isButton)
            case .completed:
                fullIslandCompletedBody
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .frame(
            minWidth: libraryRowWidth ?? SettingsIslandPreviewWidth.library,
            minHeight: SettingsIslandPreviewWidth.tipBarHeight
        )
        .onAppear {
            AppLog.debug("Download", "全岛待命布局", [
                "phase": phase.rawValue,
                "file": fileName,
                "label": L10n.DownloadComplete.downloadingLabel,
                "progressPct": progressPercentText,
                "speedBps": Int(speedBytesPerSecond ?? -1),
                "notch": Int(notchWidth),
                "centerClear": Int(centerClearWidth),
                "capsule": usesCapsulePresentation
            ])
        }
    }

    private var fullIslandCompletedBody: some View {
        let clear = centerClearWidth
        let notchGap = clear > 0.5 ? IslandChrome.wingTipNotchSideGap : 0
        return HStack(spacing: 0) {
            HStack(spacing: leftClusterSpacing) {
                leadIcon
                    .frame(width: iconSide)
                Text(L10n.DownloadComplete.downloadingLabel)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .layoutPriority(1)
            }
            .padding(.leading, contentHorizontalInset)
            .padding(.trailing, notchGap)
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
            .contentShape(Rectangle())
            .onTapGesture(perform: performTap)
            .accessibilityAddTraits(.isButton)

            if clear > 0.5 {
                Color.clear
                    .frame(width: clear)
                    .layoutPriority(1)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: performTap)
                    .accessibilityHidden(true)
            } else {
                Spacer(minLength: 24)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: performTap)
                    .accessibilityHidden(true)
            }

            openBadge
                .padding(.leading, notchGap)
                .padding(.trailing, contentHorizontalInset)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .clipped()
        }
    }

    @ViewBuilder
    private var openBadge: some View {
        if onTap != nil {
            openBadgeChrome(title: L10n.DownloadComplete.openBadge, showShortcut: showsOpenShortcutChip)
                .allowsHitTesting(false)
        } else {
            DownloadOpenAppKitButton(
                title: L10n.DownloadComplete.openBadge,
                shortcut: showsOpenShortcutChip ? openShortcutLabel : nil
            ) {
                AppLog.warn("Download", "AppKit 打开按钮已点击")
                performTap()
            }
            .frame(height: DownloadOpenAppKitButton.fixedHeight)
            .fixedSize(horizontal: true, vertical: true)
            .layoutPriority(1)
        }
    }

    private func openBadgeChrome(title: String, showShortcut: Bool) -> some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.white)
            if showShortcut {
                Text(openShortcutLabel)
                    .font(.system(size: 9, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.white.opacity(0.92))
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(Color.black.opacity(0.25), in: Capsule())
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color(red: 0.0, green: 0.431, blue: 0.157), in: Capsule())
    }

    private var leadIcon: some View {
        Group {
            if phase == .downloading {
                // 稿面：白箭头下至线（非脉冲蓝圈）。
                Image(systemName: "arrow.down.to.line")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(checkGreen)
            }
        }
        .accessibilityHidden(true)
    }

    static func previewSample(
        fileName: String = "Docker.raw",
        phase: DownloadIslandPhase = .completed,
        speedBytesPerSecond: Double? = nil,
        progressFraction: Double? = nil,
        flushSide: IslandFlushWingStyle.Side? = nil,
        previewNotchWidth: CGFloat = 110
    ) -> some View {
        let card = DownloadCompactStandbyView(
            fileName: fileName,
            phase: phase,
            speedBytesPerSecond: speedBytesPerSecond,
            progressFraction: progressFraction ?? (phase == .downloading ? 0.82 : nil),
            flushSide: flushSide,
            bareWingContent: false,
            previewNotchWidth: previewNotchWidth,
            contentHorizontalInset: 0,
            onTap: {}
        )
        if let flushSide {
            return AnyView(
                IslandFlushWingCapsule(side: flushSide, width: IslandChrome.dualFlushCompactWingWidth) {
                    card
                }
            )
        }
        // 与库卡 / 会议 tip 同款 290×30 chrome，测试台 hugs 壳也不再塌宽。
        return AnyView(
            WidgetSamplePreview.meetingMatchedCompactChrome {
                card
            }
        )
    }
}

extension DownloadCompactStandbyView {
    init(
        item: DownloadCompleteItem,
        flushSide: IslandFlushWingStyle.Side? = nil,
        bareWingContent: Bool = false,
        previewNotchWidth: CGFloat? = nil,
        onTap: (() -> Void)? = nil
    ) {
        self.init(
            fileName: item.fileName,
            phase: item.phase,
            speedBytesPerSecond: item.speedBytesPerSecond,
            progressFraction: item.progressFraction,
            flushSide: flushSide,
            bareWingContent: bareWingContent,
            previewNotchWidth: previewNotchWidth,
            onTap: onTap
        )
    }
}

// MARK: - Peninsula edge progress（贴底边缘线）

/// 半岛底缘进度令牌（测试可钉）。
enum DownloadPeninsulaProgressMetrics {
    /// 贴底边缘线高；禁抬成悬浮条。
    static let edgeLineHeight: CGFloat = 1.5
}

/// 半岛底缘进度：约 1.5pt；**底轨铺满整翼宽**，白填充按进度覆盖（PRODUCT §5.16）。
private struct DownloadPeninsulaEdgeProgress: View {
    var fraction: Double?

    @State private var indeterminatePhase: CGFloat = 0

    private var lineHeight: CGFloat { DownloadPeninsulaProgressMetrics.edgeLineHeight }

    var body: some View {
        GeometryReader { geo in
            let w = max(geo.size.width, 1)
            let h = max(geo.size.height, 1)
            ZStack(alignment: .leading) {
                // 底轨：始终铺满整翼，进度条「充满半岛」的视觉域。
                Rectangle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: w, height: h)
                if let fraction, fraction >= 0 {
                    let fill = min(1, max(0.04, fraction))
                    Rectangle()
                        .fill(Color.white)
                        .frame(width: w * fill, height: h)
                } else {
                    Rectangle()
                        .fill(Color.white.opacity(0.55))
                        .frame(width: w * 0.28, height: h)
                        .offset(x: (w - w * 0.28) * indeterminatePhase)
                }
            }
            .frame(width: w, height: h, alignment: .bottomLeading)
        }
        .frame(height: lineHeight)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityHidden(true)
        .onAppear {
            AppLog.debug("Download", "半岛底边缘线上岛", [
                "height": lineHeight,
                "hasFraction": fraction != nil,
                "fullWidthTrack": true
            ])
            guard fraction == nil else { return }
            withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: true)) {
                indeterminatePhase = 1
            }
        }
    }
}

// MARK: - Full-island capsule progress

private struct DownloadPeninsulaProgressBar: View {
    var fraction: Double?

    @State private var indeterminatePhase: CGFloat = 0

    /// 确定进度：白色填充（PRODUCT §5.16；禁蓝青绿渐变）。
    private let fillWhite = Color.white
    /// 不确定扫动：略透明白。
    private let indeterminateWhite = Color.white.opacity(0.45)

    var body: some View {
        GeometryReader { geo in
            let w = max(geo.size.width, 1)
            let h = max(geo.size.height, 1)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: w, height: h)
                if let fraction, fraction >= 0 {
                    let fill = min(1, max(0.04, fraction))
                    Capsule()
                        .fill(fillWhite)
                        .frame(width: w * fill, height: h)
                } else {
                    Capsule()
                        .fill(indeterminateWhite)
                        .frame(width: w * 0.28, height: h)
                        .offset(x: (w - w * 0.28) * indeterminatePhase)
                }
            }
            .frame(width: w, height: h)
            .clipShape(Capsule())
        }
        .onAppear {
            guard fraction == nil else { return }
            withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: true)) {
                indeterminatePhase = 1
            }
            AppLog.debug("Download", "全岛进度条不确定态扫动", [
                "white": true
            ])
        }
    }
}

// MARK: - AppKit Open

private struct DownloadOpenAppKitButton: NSViewRepresentable {
    let title: String
    var shortcut: String?
    let action: () -> Void

    static let fixedHeight: CGFloat = 22

    func makeCoordinator() -> Coordinator {
        Coordinator(action: action)
    }

    func makeNSView(context: Context) -> DownloadOpenNSButton {
        let button = DownloadOpenNSButton()
        button.target = context.coordinator
        button.action = #selector(Coordinator.tap(_:))
        button.apply(title: title, shortcut: shortcut)
        return button
    }

    func updateNSView(_ button: DownloadOpenNSButton, context: Context) {
        context.coordinator.action = action
        button.apply(title: title, shortcut: shortcut)
    }

    final class Coordinator: NSObject {
        var action: () -> Void
        init(action: @escaping () -> Void) { self.action = action }

        @objc func tap(_ sender: Any?) {
            action()
        }
    }
}

private final class DownloadOpenNSButton: NSButton {
    private let fixedHeight = DownloadOpenAppKitButton.fixedHeight

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        setButtonType(.momentaryLight)
        isEnabled = true
        focusRingType = .none
        wantsLayer = true
        layer?.masksToBounds = true
        (cell as? NSButtonCell)?.highlightsBy = []
        (cell as? NSButtonCell)?.showsStateBy = []
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(title: String, shortcut: String?) {
        let font = NSFont.systemFont(ofSize: 11, weight: .semibold)
        let shortcutFont = NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)
        let text = NSMutableAttributedString(
            string: title,
            attributes: [
                .font: font,
                .foregroundColor: NSColor.white,
            ]
        )
        if let shortcut, !shortcut.isEmpty {
            text.append(NSAttributedString(string: "  "))
            let chip = NSMutableAttributedString(
                string: " \(shortcut) ",
                attributes: [
                    .font: shortcutFont,
                    .foregroundColor: NSColor.white.withAlphaComponent(0.92),
                    .backgroundColor: NSColor.black.withAlphaComponent(0.25),
                ]
            )
            text.append(chip)
        }
        attributedTitle = text
        layer?.backgroundColor = NSColor(red: 0, green: 0.431, blue: 0.157, alpha: 1).cgColor
        layer?.cornerRadius = fixedHeight / 2
        contentTintColor = .white
        invalidateIntrinsicContentSize()
    }

    override var intrinsicContentSize: NSSize {
        let titleSize = attributedTitle.size()
        return NSSize(
            width: ceil(titleSize.width) + 20,
            height: fixedHeight
        )
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        bounds.contains(point) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        AppLog.warn("Download", "AppKit 打开 mouseDown", [
            "w": Int(bounds.width),
            "h": Int(bounds.height)
        ])
        highlight(true)
    }

    override func mouseUp(with event: NSEvent) {
        highlight(false)
        let local = convert(event.locationInWindow, from: nil)
        let inside = bounds.contains(local)
        AppLog.warn("Download", "AppKit 打开 mouseUp", [
            "inside": inside,
            "w": Int(bounds.width),
            "h": Int(bounds.height)
        ])
        if inside {
            performClick(nil)
        }
    }
}

// MARK: - Full-island ring

private struct DownloadMicroGaugeRing: View {
    var progress: Double?
    var tint: Color

    private let ringSize: CGFloat = 14
    private let lineWidth: CGFloat = 2.0
    private var canvas: CGFloat { ringSize + lineWidth }

    @State private var spin = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.22), lineWidth: lineWidth)
                .frame(width: ringSize, height: ringSize)
            if let progress, progress >= 0 {
                Circle()
                    .trim(from: 0, to: min(1, max(0.05, progress)))
                    .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .frame(width: ringSize, height: ringSize)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.2), value: progress)
            } else {
                Circle()
                    .trim(from: 0, to: 0.28)
                    .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .frame(width: ringSize, height: ringSize)
                    .rotationEffect(.degrees(spin ? 360 : 0))
                    .animation(
                        .linear(duration: 1.1).repeatForever(autoreverses: false),
                        value: spin
                    )
                    .onAppear { spin = true }
            }
            Circle()
                .fill(tint)
                .frame(width: 3, height: 3)
        }
        .frame(width: canvas, height: canvas)
        .accessibilityHidden(true)
    }
}
