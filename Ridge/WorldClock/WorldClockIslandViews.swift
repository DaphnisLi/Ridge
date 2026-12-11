import SwiftUI

/// 世界时钟底栏弹层：全部固钉城市等分；≤4 均分行宽，>4 按约 4 格宽横滑（根视图无外圈 padding）。
struct WorldClockIslandView: View {
    @ObservedObject var session: WorldClockSession
    @ObservedObject var settings: WorldClockSettings

    private static let columnSpacing: CGFloat = 8
    /// 与控制中心摘要「最多 4 城」对齐：多于 4 时按 4 格可视等分宽度。
    private static let equalSplitVisibleSlots = ControlCenterChrome.worldClockSummaryMaxCities

    var body: some View {
        let items = session.snapshots
        Group {
            if items.isEmpty {
                emptyState
            } else {
                GeometryReader { geo in
                    let cardW = Self.equalCardWidth(count: items.count, containerWidth: geo.size.width)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: Self.columnSpacing) {
                            ForEach(items) { snap in
                                cityCard(snap)
                                    .frame(width: cardW, alignment: .center)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: items.isEmpty ? 44 : 110)
        .accessibilityElement(children: .contain)
        .onAppear {
            AppLog.debug("WorldClock", "底栏弹层城市", [
                "count": items.count,
                "equalSlots": Self.equalSplitVisibleSlots
            ])
        }
    }

    /// ≤4：均分整行；>4：每城宽度 = 行宽按 4 格等分（同宽横滑）。
    static func equalCardWidth(count: Int, containerWidth: CGFloat) -> CGFloat {
        let n = max(count, 1)
        let slots = min(n, equalSplitVisibleSlots)
        let gaps = Self.columnSpacing * CGFloat(max(slots - 1, 0))
        return max(1, (containerWidth - gaps) / CGFloat(slots))
    }

    private var emptyState: some View {
        Text(L10n.WorldClock.emptyIsland)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.white.opacity(0.55))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
    }

    private func cityCard(_ snap: WorldClockCitySnapshot) -> some View {
        let tint = Color(
            red: snap.dayPhase.tint.0,
            green: snap.dayPhase.tint.1,
            blue: snap.dayPhase.tint.2
        )
        return VStack(alignment: .center, spacing: 4) {
            WorldClockCityTitleBlock(snap: snap, centered: true)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(snap.timeText)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(snap.zoneAbbreviation)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
                    .textCase(.uppercase)
                    .lineLimit(1)
            }
            .padding(.vertical, 1)
            HStack(spacing: 4) {
                if settings.showRelativeOffset, !snap.offsetBadge.isEmpty {
                    Text(snap.offsetBadge)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
                if settings.showDayNightIcons {
                    Image(systemName: snap.dayPhase.symbolName)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(tint)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .center)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .accessibilityLabel(
            "\(snap.city.displayTitle)，\(snap.timeText)，\(snap.offsetBadge)"
        )
    }

    static func previewSample() -> some View {
        WorldClockIslandPreviewHost()
    }
}

/// 设置预览：用当前设置城市；若空则用目录默认四城假数据。
private struct WorldClockIslandPreviewHost: View {
    @ObservedObject private var settings = WorldClockSettings.shared

    var body: some View {
        let now = Date()
        let local = TimeZone.current
        let source = settings.cities.isEmpty ? Self.fallbackCities : settings.cities
        let snaps = source.map { city in
            WorldClockSession.makeSnapshot(
                city: city,
                now: now,
                local: local,
                use24Hour: settings.use24Hour,
                showOffset: settings.showRelativeOffset,
                isPrimary: city.id == settings.primaryCityID
            )
        }
        return WorldClockIslandStaticView(
            snapshots: snaps,
            showOffset: settings.showRelativeOffset,
            showDayNight: settings.showDayNightIcons
        )
    }

    private static var fallbackCities: [WorldClockCity] {
        ["London", "San Francisco", "Tokyo"].compactMap { name in
            WorldClockCatalog.entries.first(where: { $0.cityName == name }).map {
                WorldClockCatalog.makeCity(from: $0, alias: "")
            }
        }
    }
}

struct WorldClockIslandStaticView: View {
    let snapshots: [WorldClockCitySnapshot]
    var showOffset: Bool = true
    var showDayNight: Bool = true

    private static let columnSpacing: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            let cardW = WorldClockIslandView.equalCardWidth(
                count: max(snapshots.count, 1),
                containerWidth: geo.size.width
            )
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: Self.columnSpacing) {
                    ForEach(snapshots) { snap in
                        card(snap)
                            .frame(width: cardW, alignment: .center)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: snapshots.isEmpty ? 44 : 110)
    }

    private func card(_ snap: WorldClockCitySnapshot) -> some View {
        let tint = Color(
            red: snap.dayPhase.tint.0,
            green: snap.dayPhase.tint.1,
            blue: snap.dayPhase.tint.2
        )
        return VStack(alignment: .center, spacing: 4) {
            WorldClockCityTitleBlock(snap: snap, centered: true)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(snap.timeText)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                Text(snap.zoneAbbreviation)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
                    .textCase(.uppercase)
            }
            HStack(spacing: 4) {
                if showOffset, !snap.offsetBadge.isEmpty {
                    Text(snap.offsetBadge)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.55))
                }
                if showDayNight {
                    Image(systemName: snap.dayPhase.symbolName)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(tint)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .center)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }
}

/// 城市标题 / 地名：展不开横向滚动（PRODUCT §2.3）。
private struct WorldClockCityTitleBlock: View {
    let snap: WorldClockCitySnapshot
    var centered: Bool = false

    var body: some View {
        VStack(alignment: centered ? .center : .leading, spacing: 4) {
            HStack(spacing: 4) {
                GeometryReader { geo in
                    IslandCompactTitleMarquee(
                        text: snap.city.displayTitle,
                        visibleWidth: max(0, geo.size.width),
                        fontSize: 11,
                        fontWeight: .semibold,
                        foreground: .white.opacity(0.95),
                        logTag: "WorldClock"
                    )
                }
                .frame(maxWidth: .infinity, minHeight: 14, maxHeight: 14)
                Text(snap.city.flag)
                    .font(.system(size: 11))
                    .fixedSize(horizontal: true, vertical: false)
            }
            GeometryReader { geo in
                IslandCompactTitleMarquee(
                    text: snap.city.displayCityName,
                    visibleWidth: geo.size.width,
                    fontSize: 11,
                    fontWeight: .regular,
                    foreground: .white.opacity(0.55),
                    logTag: "WorldClock"
                )
            }
            .frame(height: 14)
        }
    }
}
