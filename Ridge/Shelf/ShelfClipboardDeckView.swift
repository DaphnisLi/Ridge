import AppKit
import SwiftUI

/// 控制中心底栏：剪贴板历史（瞬时货架已撤，PRODUCT §5.4 / §6）。
struct ShelfClipboardDeckView: View {
    var onOpenSettings: () -> Void = {}
    var onClose: () -> Void = {}

    @ObservedObject private var clipboard = ClipboardHistoryStore.shared
    @State private var clipboardSearch = ""
    @State private var clipboardCategory: ClipboardCategory = .all
    @State private var hoveredClipboardCategory: ClipboardCategory?
    @State private var bouncingClipboardID: UUID?

    private let accentBlue = Color(red: 0.23, green: 0.51, blue: 0.96)
    private let accentPurple = Color(red: 0.545, green: 0.361, blue: 0.965)
    /// 底栏内容：控制中心同款玻璃 + 近白文案（PRODUCT §6.1）。
    private let primaryText = ControlCenterChrome.bottomSheetPrimaryText
    private let secondaryText = ControlCenterChrome.bottomSheetSecondaryText
    private let tertiaryText = ControlCenterChrome.bottomSheetTertiaryText
    private let hairline = ControlCenterChrome.bottomSheetHairline
    private let columns = ControlCenterChrome.bottomSheetClipboardColumns
    private let gridSpacing = ControlCenterChrome.bottomSheetClipboardGridSpacing

    var body: some View {
        clipboardColumn
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .onAppear {
                clipboard.start()
                AppLog.info("Shelf", "剪贴板页已显示", [
                    "clipboard": clipboard.items.count
                ])
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(L10n.Shelf.deckTitle)
    }

    // MARK: - Clipboard

    private var clipboardColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            clipboardToolbar

            Rectangle()
                .fill(hairline)
                .frame(height: 1)

            let rows = filteredClipboardRows
            if clipboard.items.isEmpty {
                Text(L10n.Shelf.clipboardEmpty)
                    .font(.system(size: 11))
                    .foregroundStyle(secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else if rows.isEmpty {
                Text(L10n.Shelf.clipboardSearchEmpty)
                    .font(.system(size: 11))
                    .foregroundStyle(secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                // 屏底可 key 面板用系统 ScrollView（岛内 AlwaysVisible 依赖 local 滚轮，底栏常丢事件）。
                ScrollView(.vertical, showsIndicators: true) {
                    clipboardGrid(rows)
                        // 左右内留给 scale 回弹；禁贴视口硬边被裁成「左边界」。
                        .padding(.horizontal, ControlCenterChrome.bottomSheetClipboardBounceInset)
                        .padding(.bottom, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                // 勿把搜索文案写进 id：中文上屏后 id 一变整表重建 → 搜索框失焦。
                .id(clipboardCategory.rawValue)
            }
        }
        .onChange(of: clipboardSearch) { _, query in
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            AppLog.debug("Clipboard", "搜索筛选", [
                "queryLen": trimmed.count,
                "category": clipboardCategory.rawValue,
                "matches": filteredClipboardRows.count
            ])
        }
        .onChange(of: clipboardCategory) { _, category in
            AppLog.info("Clipboard", "类型筛选", [
                "category": category.rawValue,
                "matches": filteredClipboardRows.count
            ])
        }
        .padding(.horizontal, ControlCenterChrome.bottomSheetClipboardPageHorizontalPadding)
        // 顶留白给筛选 tip（气泡贴近钮，但仍须完整露出）。
        .padding(.top, ControlCenterChrome.bottomSheetClipboardToolbarTopPadding)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// 无标题：搜索（约 40% 宽）+ 筛选 | 设置 / 关闭（PRODUCT §6）。
    private var clipboardToolbar: some View {
        GeometryReader { geo in
            let searchWidth = geo.size.width * ControlCenterChrome.bottomSheetClipboardSearchWidthFraction
            HStack(alignment: .center, spacing: ControlCenterChrome.bottomSheetClipboardFilterLeadingGap) {
                clipboardSearchField
                    .frame(width: max(120, searchWidth), height: ControlCenterChrome.bottomSheetActionDiameter)
                clipboardCategoryFilters
                Spacer(minLength: 8)
                toolbarIconButton(
                    systemName: "gearshape",
                    fontSize: 13,
                    weight: .semibold,
                    action: onOpenSettings,
                    label: L10n.Common.settings
                )
                toolbarIconButton(
                    systemName: "xmark",
                    fontSize: 11,
                    weight: .bold,
                    action: onClose,
                    label: L10n.Common.close
                )
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .leading)
        }
        .frame(height: ControlCenterChrome.bottomSheetActionDiameter)
        .zIndex(2)
    }

    private func toolbarIconButton(
        systemName: String,
        fontSize: CGFloat,
        weight: Font.Weight,
        action: @escaping () -> Void,
        label: String
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: fontSize, weight: weight))
                .foregroundStyle(ControlCenterChrome.bottomSheetActionIconColor)
                .frame(
                    width: ControlCenterChrome.bottomSheetActionDiameter,
                    height: ControlCenterChrome.bottomSheetActionDiameter
                )
                .background { ControlCenterClearGlassBackground() }
                .overlay { ControlCenterTileEdgeHairlinesOverlay() }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .help(label)
    }

    private func clipboardGrid(_ rows: [ClipboardHistoryItem]) -> some View {
        let chunked = stride(from: 0, to: rows.count, by: columns).map { start in
            Array(rows[start..<min(start + columns, rows.count)])
        }
        return VStack(alignment: .leading, spacing: gridSpacing) {
            ForEach(Array(chunked.enumerated()), id: \.offset) { _, chunk in
                HStack(alignment: .top, spacing: gridSpacing) {
                    ForEach(chunk) { item in
                        clipboardRow(item)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    if chunk.count < columns {
                        ForEach(0..<(columns - chunk.count), id: \.self) { _ in
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .frame(height: 1)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var clipboardSearchField: some View {
        HStack(spacing: 4) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(secondaryText)
                .allowsHitTesting(false)
            // AppKit 字段：点击时主动升 key + firstResponder（SwiftUI TextField 在浮层上常丢焦）。
            ShelfClipboardSearchField(
                text: $clipboardSearch,
                placeholder: L10n.Shelf.clipboardSearchPlaceholder,
                lightChrome: false
            )
            .frame(maxWidth: .infinity, minHeight: 16, maxHeight: 18)
            // 清除钮始终占位：有字才显示；条件插入会改 HStack 结构 → 中文上屏后搜索框失焦。
            Button {
                clipboardSearch = ""
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(tertiaryText)
            }
            .buttonStyle(.plain)
            .opacity(clipboardSearch.isEmpty ? 0 : 1)
            .allowsHitTesting(!clipboardSearch.isEmpty)
            .accessibilityHidden(clipboardSearch.isEmpty)
            .help(L10n.Shelf.clipboardSearchClear)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay().allowsHitTesting(false) }
        .accessibilityLabel(L10n.Shelf.clipboardSearchPlaceholder)
    }

    private var clipboardCategoryFilters: some View {
        HStack(spacing: ControlCenterChrome.bottomSheetClipboardFilterSpacing) {
            ForEach(ClipboardCategory.filterCases) { category in
                let selected = clipboardCategory == category
                let hovering = hoveredClipboardCategory == category
                Button {
                    clipboardCategory = category
                } label: {
                    Image(systemName: category.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(selected ? primaryText : secondaryText)
                        .frame(
                            width: ControlCenterChrome.bottomSheetClipboardFilterSize,
                            height: ControlCenterChrome.bottomSheetClipboardFilterSize
                        )
                        .background { ControlCenterClearGlassBackground() }
                        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
                        .overlay {
                            if selected {
                                Capsule()
                                    .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(category.title)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .overlay(alignment: .top) {
                    // 对齐专注热力格 tip：钮上方黑底白字气泡。
                    if hovering {
                        Text(category.title)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(Color.black.opacity(ControlCenterChrome.bottomSheetClipboardFilterTipOpacity))
                            )
                            .fixedSize()
                            .offset(y: ControlCenterChrome.bottomSheetClipboardFilterTipOffsetY)
                            .transition(.opacity)
                            .allowsHitTesting(false)
                    }
                }
                .zIndex(hovering ? 2 : 0)
                .onHover { isHovering in
                    if isHovering {
                        hoveredClipboardCategory = category
                    } else if hoveredClipboardCategory == category {
                        hoveredClipboardCategory = nil
                    }
                }
            }
        }
        .animation(.easeOut(duration: 0.12), value: hoveredClipboardCategory)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.Shelf.clipboardFilterA11y)
    }

    private var filteredClipboardRows: [ClipboardHistoryItem] {
        let base = clipboard.items(in: clipboardCategory)
        let query = clipboardSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return base }
        return base.filter { Self.matchesClipboardItem($0, query: query) }
    }

    private static func matchesClipboardItem(_ item: ClipboardHistoryItem, query: String) -> Bool {
        let needle = query.lowercased()
        if item.preview.lowercased().contains(needle) {
            return true
        }
        switch item.payload {
        case .text(let text):
            return text.lowercased().contains(needle)
        case .link(let url):
            return url.absoluteString.lowercased().contains(needle)
        case .color(_, let hex):
            return hex.lowercased().contains(needle)
        case .image, .screenshot:
            return false
        }
    }

    private func clipboardRow(_ item: ClipboardHistoryItem) -> some View {
        HStack(spacing: 10) {
            clipboardLeadingGlyph(item)

            clipboardSummary(item)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(accentBlue)
            }

            Text(relativeTime(item.createdAt))
                .font(.system(size: 9))
                .foregroundStyle(tertiaryText)
                .fixedSize()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
        .scaleEffect(
            bouncingClipboardID == item.id
                ? ControlCenterChrome.bottomSheetClipboardTapScale
                : 1
        )
        .offset(
            y: bouncingClipboardID == item.id
                ? ControlCenterChrome.bottomSheetClipboardTapLiftY
                : 0
        )
        .animation(.spring(response: 0.20, dampingFraction: 0.55), value: bouncingClipboardID == item.id)
        .contentShape(Rectangle())
        .onTapGesture {
            playBounce(id: item.id) {
                pasteClipboardItem(item)
            }
        }
        .contextMenu {
            Button(L10n.Shelf.copyAgain) {
                pasteClipboardItem(item)
            }
            Button(item.isPinned ? L10n.Shelf.unpin : L10n.Shelf.pin) {
                withAnimation(.easeInOut(duration: 0.18)) {
                    clipboard.togglePin(id: item.id)
                }
            }
            Button(L10n.Common.delete, role: .destructive) {
                clipboard.remove(id: item.id)
            }
        }
    }

    @ViewBuilder
    private func clipboardLeadingGlyph(_ item: ClipboardHistoryItem) -> some View {
        switch item.payload {
        case .color(let color, _):
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color(nsColor: color))
                .frame(width: 14, height: 14)
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.12), lineWidth: 1)
                )
        case .image, .screenshot:
            if let image = clipboard.cachedPreviewImage(for: item) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.medium)
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 16, height: 16)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accentPurple)
                    .frame(width: 16, height: 16)
            }
        case .link:
            Image(systemName: "link")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(accentBlue)
                .frame(width: 16, height: 16)
        case .text(let text):
            Image(systemName: ClipboardCategory.looksLikeCode(text) ? "chevron.left.forwardslash.chevron.right" : "doc.text")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(
                    ClipboardCategory.looksLikeCode(text) ? Color.green.opacity(0.85) : Color.orange.opacity(0.85)
                )
                .frame(width: 16, height: 16)
        }
    }

    @ViewBuilder
    private func clipboardSummary(_ item: ClipboardHistoryItem) -> some View {
        switch item.payload {
        case .text(let text):
            Text(text)
                .font(.system(size: 11, design: ClipboardCategory.looksLikeCode(text) ? .monospaced : .default))
                .foregroundStyle(primaryText.opacity(0.86))
        case .link:
            Text(item.preview)
                .font(.system(size: 11))
                .foregroundStyle(primaryText.opacity(0.86))
        case .color(let color, let hex):
            Text(colorMeta(color, hex: hex))
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(primaryText.opacity(0.70))
        case .image, .screenshot:
            Text(item.preview)
                .font(.system(size: 11))
                .foregroundStyle(primaryText.opacity(0.86))
        }
    }

    private func pasteClipboardItem(_ item: ClipboardHistoryItem) {
        clipboard.copyToPasteboard(item)
    }

    private func playBounce(id: UUID, action: @escaping () -> Void) {
        withAnimation(.spring(response: 0.18, dampingFraction: 0.55)) {
            bouncingClipboardID = id
        }
        action()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.42)) {
                if bouncingClipboardID == id { bouncingClipboardID = nil }
            }
        }
    }

    private func colorMeta(_ color: NSColor, hex: String) -> String {
        let rgb = color.usingColorSpace(.sRGB) ?? color
        let r = Int((rgb.redComponent * 255).rounded())
        let g = Int((rgb.greenComponent * 255).rounded())
        let b = Int((rgb.blueComponent * 255).rounded())
        return "\(hex) · rgb(\(r), \(g), \(b))"
    }

    private func relativeTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
