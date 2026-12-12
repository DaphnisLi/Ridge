import AppKit
import SwiftUI

/// 控制中心二级面板：剪贴板历史（仅搜索 + 单列条目，PRODUCT §5.4 / §6）。
struct ShelfClipboardDeckView: View {
    @ObservedObject private var clipboard = ClipboardHistoryStore.shared
    @State private var clipboardSearch = ""
    @State private var bouncingClipboardID: UUID?

    private let accentBlue = Color(red: 0.23, green: 0.51, blue: 0.96)
    private let accentPurple = Color(red: 0.545, green: 0.361, blue: 0.965)
    private let primaryText = ControlCenterChrome.bottomSheetPrimaryText
    private let secondaryText = ControlCenterChrome.bottomSheetSecondaryText
    private let tertiaryText = ControlCenterChrome.bottomSheetTertiaryText
    private let hairline = ControlCenterChrome.bottomSheetHairline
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

    private var clipboardColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            clipboardSearchField
                .frame(height: ControlCenterChrome.bottomSheetActionDiameter)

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
                ScrollView(.vertical, showsIndicators: true) {
                    clipboardList(rows)
                        .padding(.horizontal, ControlCenterChrome.bottomSheetClipboardBounceInset)
                        .padding(.bottom, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .onChange(of: clipboardSearch) { _, query in
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            AppLog.debug("Clipboard", "搜索筛选", [
                "queryLen": trimmed.count,
                "matches": filteredClipboardRows.count
            ])
        }
        .padding(.horizontal, ControlCenterChrome.bottomSheetClipboardPageHorizontalPadding)
        .padding(.top, ControlCenterChrome.bottomSheetClipboardToolbarTopPadding)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func clipboardList(_ rows: [ClipboardHistoryItem]) -> some View {
        VStack(alignment: .leading, spacing: gridSpacing) {
            ForEach(rows) { item in
                clipboardRow(item)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var clipboardSearchField: some View {
        ShelfClipboardSearchField(
            text: $clipboardSearch,
            placeholder: L10n.Shelf.clipboardSearchPlaceholder,
            lightChrome: false,
            leadingInset: 10 + 10 + 4,
            trailingInset: 10 + 16
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .leading) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(secondaryText)
                .padding(.leading, 10)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .trailing) {
            Button {
                clipboardSearch = ""
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(tertiaryText)
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 10)
            .opacity(clipboardSearch.isEmpty ? 0 : 1)
            .allowsHitTesting(!clipboardSearch.isEmpty)
            .accessibilityHidden(clipboardSearch.isEmpty)
            .help(L10n.Shelf.clipboardSearchClear)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay().allowsHitTesting(false) }
        .contentShape(Capsule())
        .accessibilityLabel(L10n.Shelf.clipboardSearchPlaceholder)
    }

    private var filteredClipboardRows: [ClipboardHistoryItem] {
        let base = clipboard.items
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
