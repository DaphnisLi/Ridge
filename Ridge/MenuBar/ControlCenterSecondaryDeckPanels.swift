import AppKit
import SwiftUI

// MARK: - 剪贴板 / 股票 / 音量二级面板
// 壳与玻璃与 `ControlCenterCountdownPanelView` / 主面板磁贴完全同款：
// `ControlCenterClearGlassBackground` + 缘线 + `onTile` 文案；定宽 + fixedSize；禁屏底圆角卡 / AlwaysVisibleScroll。

/// 剪贴板历史二级面板。
struct ControlCenterShelfPanelView: View {
    @ObservedObject private var clipboard = ClipboardHistoryStore.shared
    @State private var search = ""
    @State private var bouncingID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: ControlCenterChrome.clipboardItemRowSpacing) {
            searchRow

            let rows = filteredRows
            if clipboard.items.isEmpty {
                emptyChrome(L10n.Shelf.clipboardEmpty)
            } else if rows.isEmpty {
                emptyChrome(L10n.Shelf.clipboardSearchEmpty)
            } else {
                ForEach(rows.prefix(12)) { item in
                    clipboardRow(item)
                }
            }
        }
        .padding(ControlCenterChrome.contentInset)
        .frame(width: ControlCenterChrome.panelWidth, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(ControlCenterChrome.panelFogBleed)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.Shelf.deckTitle)
        .onAppear {
            clipboard.start()
            AppLog.debug("ControlCenter", "剪贴板二级面板出现", ["count": clipboard.items.count])
        }
    }

    private var searchRow: some View {
        // 搜索容器铺满整行玻璃；放大镜/清除用边对齐 overlay，中间不挡命中。禁再把 NSTextField 掐成中线 ~20pt。
        ShelfClipboardSearchField(
            text: $search,
            placeholder: L10n.Shelf.clipboardSearchPlaceholder,
            lightChrome: false,
            leadingInset: ControlCenterChrome.clipboardSearchTextLeadingInset,
            trailingInset: ControlCenterChrome.clipboardSearchTextTrailingInset
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .leading) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .padding(.leading, 14)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .trailing) {
            Button {
                search = ""
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary.opacity(0.7))
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 14)
            .opacity(search.isEmpty ? 0 : 1)
            .allowsHitTesting(!search.isEmpty)
            .accessibilityHidden(search.isEmpty)
        }
        .frame(maxWidth: .infinity)
        .frame(height: ControlCenterChrome.clipboardSearchRowMinHeight)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay().allowsHitTesting(false) }
        .contentShape(Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.Shelf.clipboardSearchPlaceholder)
    }

    private func clipboardRow(_ item: ClipboardHistoryItem) -> some View {
        HStack(spacing: 8) {
            Image(systemName: clipboardSymbol(item))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTile)
                .frame(width: 14)
            Text(clipboardPreview(item))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ControlCenterChrome.onTile)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, ControlCenterChrome.clipboardItemRowVerticalPadding)
        .frame(maxWidth: .infinity)
        .frame(height: ControlCenterChrome.clipboardItemRowMinHeight)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
        .scaleEffect(bouncingID == item.id ? ControlCenterChrome.bottomSheetClipboardTapScale : 1)
        .offset(y: bouncingID == item.id ? ControlCenterChrome.bottomSheetClipboardTapLiftY : 0)
        .animation(.spring(response: 0.20, dampingFraction: 0.55), value: bouncingID == item.id)
        .onTapGesture {
            bounce(item.id) {
                clipboard.copyToPasteboard(item)
            }
        }
        .contextMenu {
            Button(L10n.Shelf.copyAgain) { clipboard.copyToPasteboard(item) }
            Button(item.isPinned ? L10n.Shelf.unpin : L10n.Shelf.pin) {
                clipboard.togglePin(id: item.id)
            }
            Button(L10n.Common.delete, role: .destructive) {
                clipboard.remove(id: item.id)
            }
        }
        .accessibilityAddTraits(.isButton)
    }

    private func emptyChrome(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(ControlCenterChrome.onTileSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, ControlCenterChrome.clipboardItemRowVerticalPadding)
            .frame(height: ControlCenterChrome.clipboardItemRowMinHeight)
            .background { ControlCenterClearGlassBackground() }
            .overlay { ControlCenterTileEdgeHairlinesOverlay() }
            .contentShape(Capsule())
    }

    private var filteredRows: [ClipboardHistoryItem] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return clipboard.items }
        let needle = query.lowercased()
        return clipboard.items.filter { item in
            if item.preview.lowercased().contains(needle) { return true }
            switch item.payload {
            case .text(let text): return text.lowercased().contains(needle)
            case .link(let url): return url.absoluteString.lowercased().contains(needle)
            case .color(_, let hex): return hex.lowercased().contains(needle)
            case .image, .screenshot: return false
            }
        }
    }

    private func clipboardSymbol(_ item: ClipboardHistoryItem) -> String {
        switch item.payload {
        case .link: return "link"
        case .color: return "paintpalette.fill"
        case .image, .screenshot: return "photo"
        case .text(let text):
            return ClipboardCategory.looksLikeCode(text)
                ? "chevron.left.forwardslash.chevron.right"
                : "doc.text"
        }
    }

    private func clipboardPreview(_ item: ClipboardHistoryItem) -> String {
        switch item.payload {
        case .text(let text): return text
        case .link, .image, .screenshot: return item.preview
        case .color(_, let hex): return hex
        }
    }

    private func bounce(_ id: UUID, action: @escaping () -> Void) {
        withAnimation(.spring(response: 0.18, dampingFraction: 0.55)) {
            bouncingID = id
        }
        action()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.42)) {
                if bouncingID == id { bouncingID = nil }
            }
        }
    }
}

/// 股票行情二级面板。
struct ControlCenterStocksPanelView: View {
    @ObservedObject private var session = StockSession.shared
    @ObservedObject private var settings = StockSettings.shared

    var body: some View {
        VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
            let items = session.snapshots
            if items.isEmpty {
                Text(L10n.Stocks.emptyIsland)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(minHeight: ControlCenterChrome.tileMinHeight)
                    .background { ControlCenterClearGlassBackground() }
                    .overlay { ControlCenterTileEdgeHairlinesOverlay() }
                    .contentShape(Capsule())
            } else {
                ForEach(items) { snap in
                    stockRow(snap)
                }
            }
        }
        .padding(ControlCenterChrome.contentInset)
        .frame(width: ControlCenterChrome.panelWidth, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(ControlCenterChrome.panelFogBleed)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.ControlCenter.stocks)
        .onAppear {
            session.start()
            AppLog.debug("ControlCenter", "股票二级面板出现", ["count": session.snapshots.count])
        }
    }

    private func stockRow(_ snap: StockQuoteSnapshot) -> some View {
        let up = snap.isUp
        let tone = up
            ? Color(red: 0.45, green: 0.99, blue: 0.53)
            : Color(red: 1.0, green: 0.73, blue: 0.71)
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(snap.symbol)
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ControlCenterChrome.onTile)
                    .lineLimit(1)
                Text(displayName(snap))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(
                    StockSession.formatPrice(
                        snap.price,
                        currency: snap.currency,
                        format: settings.priceFormat
                    )
                )
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(ControlCenterChrome.onTile)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                HStack(spacing: 2) {
                    Image(systemName: up ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                        .font(.system(size: 8, weight: .bold))
                    Text(StockSession.formatPercent(snap.changePercent))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                }
                .foregroundStyle(tone)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .frame(minHeight: ControlCenterChrome.tileMinHeight)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
        .opacity(snap.isStale ? 0.72 : 1)
        .onTapGesture {
            StockDetailLink.openQuote(symbol: snap.symbol, reason: "stockSecondaryTap")
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(
            "\(snap.symbol)，\(displayName(snap))，\(snap.price)，\(StockSession.formatPercent(snap.changePercent))"
        )
        .accessibilityHint(L10n.Stocks.openDetailHint)
    }

    private func displayName(_ snap: StockQuoteSnapshot) -> String {
        let name = snap.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return snap.symbol }
        if name.caseInsensitiveCompare(snap.symbol) == .orderedSame { return snap.symbol }
        return name
    }
}

/// 输出音量二级面板。
struct ControlCenterVolumePanelView: View {
    @ObservedObject private var sound = SoundSession.shared

    private var displayApps: [SoundAppRow] {
        SoundMixerDebugMock.enabled ? SoundMixerDebugMock.apps : sound.apps
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
            masterRow
            if displayApps.isEmpty {
                Text(L10n.Sound.noActiveApps)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(minHeight: ControlCenterChrome.tileMinHeight)
                    .background { ControlCenterClearGlassBackground() }
                    .overlay { ControlCenterTileEdgeHairlinesOverlay() }
                    .contentShape(Capsule())
            } else {
                ForEach(displayApps.prefix(8)) { app in
                    appRow(app)
                }
            }
            if sound.tapAvailability != .available {
                Text(tapHint)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.orange.opacity(0.95))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(minHeight: ControlCenterChrome.tileMinHeight)
                    .background { ControlCenterClearGlassBackground() }
                    .overlay { ControlCenterTileEdgeHairlinesOverlay() }
                    .contentShape(Capsule())
                    .onTapGesture {
                        AppLog.warn("Sound", "二级面板点击授权屏幕录制")
                        sound.requestScreenCaptureAccess()
                    }
            }
        }
        .padding(ControlCenterChrome.contentInset)
        .frame(width: ControlCenterChrome.panelWidth, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(ControlCenterChrome.panelFogBleed)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.Sound.mixerTitle)
        .onAppear {
            sound.start()
            AppLog.debug("ControlCenter", "音量二级面板出现", ["apps": displayApps.count])
        }
    }

    private var masterRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ControlCenterChrome.onTile)
                Text(L10n.Sound.masterOutputVolume)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ControlCenterChrome.onTile)
                Spacer(minLength: 8)
                Text("\(percent(sound.masterVolume))%")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
            }
            Slider(
                value: Binding(
                    get: { sound.masterVolume },
                    set: { next in
                        AppLog.info("Sound", "主音量拖动", ["volume": String(format: "%.2f", next)])
                        sound.setMasterVolume(next)
                    }
                ),
                in: 0...1
            )
            .controlSize(.small)
            .tint(ControlCenterChrome.onTile)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .frame(minHeight: ControlCenterChrome.tileMinHeight)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
    }

    private func appRow(_ app: SoundAppRow) -> some View {
        let displayVolume = app.isMuted ? 0.0 : app.volume
        return HStack(spacing: 10) {
            appIcon(app)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ControlCenterChrome.onTile)
                    .lineLimit(1)
                if let subtitle = appSubtitle(app) {
                    Text(subtitle)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(
                            app.isMuted ? Color.red.opacity(0.85) : ControlCenterChrome.onTileSecondary
                        )
                        .lineLimit(1)
                }
            }
            .frame(width: 72, alignment: .leading)
            Slider(
                value: Binding(
                    get: { displayVolume },
                    set: { next in
                        guard !SoundMixerDebugMock.enabled else { return }
                        AppLog.info("Sound", "App 音量拖动", [
                            "key": app.key,
                            "volume": String(format: "%.2f", next)
                        ])
                        sound.setAppVolume(next, for: app.key)
                    }
                ),
                in: 0...1
            )
            .controlSize(.small)
            .tint(app.isMuted ? Color.red.opacity(0.8) : ControlCenterChrome.onTile)
            Text("\(percent(displayVolume))%")
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .frame(width: 36, alignment: .trailing)
            Button {
                guard !SoundMixerDebugMock.enabled else { return }
                sound.setAppMuted(!app.isMuted, for: app.key)
            } label: {
                Image(systemName: app.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(app.isMuted ? Color.red.opacity(0.9) : ControlCenterChrome.onTile)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(app.isMuted ? L10n.Sound.unmuteApp : L10n.Sound.muteApp)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .frame(minHeight: ControlCenterChrome.tileMinHeight)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
        .opacity(app.isMuted ? 0.78 : 1)
    }

    private func appIcon(_ app: SoundAppRow) -> some View {
        Group {
            if let icon = app.icon {
                Image(nsImage: icon)
                    .resizable()
            } else {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.white.opacity(0.12))
                    .overlay(
                        Image(systemName: "app.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(ControlCenterChrome.onTileSecondary)
                    )
            }
        }
        .frame(width: 24, height: 24)
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
    }

    /// 播放中 / 静音都不出状态副文案（静音看右侧喇叭图标即可）；仅空闲显示「待机」。
    private func appSubtitle(_ app: SoundAppRow) -> String? {
        if app.isMuted { return nil }
        if app.isPlaying { return nil }
        return L10n.Sound.appIdle
    }

    private var tapHint: String {
        switch sound.tapAvailability {
        case .available: return ""
        case .needsMacOS142: return L10n.Sound.needsMacOS142Body
        case .needsScreenCapture: return L10n.Sound.grantScreenCapture
        }
    }

    private func percent(_ value: Double) -> Int {
        Int((value * 100).rounded())
    }
}
