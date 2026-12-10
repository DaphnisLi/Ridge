import AppKit
import SwiftUI

/// 限高时可滚的控制中心宿主（顶缘仍完整可见）。
struct ControlCenterScrollHost<Content: View>: View {
    var maxHeight: CGFloat
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            content()
        }
        .frame(width: ControlCenterChrome.panelWidth, height: maxHeight, alignment: .top)
        // 羽化余量：雾在窗缘前收尽；底罩铺满含余量，缝隙/空白禁穿透。
        .padding(ControlCenterChrome.panelFogBleed)
        .background {
            ControlCenterPanelWashBackground()
        }
        // 命中由 HitAbsorbingView 按内容框裁；勿把羽化区 contentShape 成整块可点。
    }
}

/// 菜单栏控制中心主面板（PRODUCT §6.1）。
struct ControlCenterRootView: View {
    @ObservedObject private var batterySession = BatterySession.shared
    @ObservedObject private var batterySettings = BatterySettings.shared
    @ObservedObject private var macBattery = MacBatterySession.shared
    @ObservedObject private var worldClockSettings = WorldClockSettings.shared
    /// 可跳转磁贴 / 设备钮悬停态（右侧箭头）。
    @State private var hoveredNavigateID: String?
    /// 嵌入 ScrollHost 时由外壳画底，避免双重背景。
    var drawsPanelBackground: Bool = true
    private let quickTiles: [[MenuControlCenterTileID]] = [
        [.ocrSelect, .colorPick],
        [.screenshot, .screenRecord],
        [.countUp, .countdown],
        [.shelf, .stocks],
        [.volume, .projects]
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
            ForEach(Array(quickTiles.enumerated()), id: \.offset) { _, row in
                tileRow(row)
            }

            batteryDevicesRow
            worldClockFooter
        }
        .padding(ControlCenterChrome.contentInset)
        .frame(width: ControlCenterChrome.panelWidth)
        // 高度随内容收束；禁止在测高时被无限高提案撑满屏。
        .fixedSize(horizontal: false, vertical: true)
        .padding(drawsPanelBackground ? ControlCenterChrome.panelFogBleed : 0)
        .background {
            if drawsPanelBackground {
                ControlCenterPanelWashBackground()
            }
        }
        // 命中由 HitAbsorbingView 按内容框裁；勿把羽化区扩成可点矩形。
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.ControlCenter.panelAccessibility)
        .onAppear {
            BatterySession.shared.start()
            // 本机钮展示不依赖 tip 开关；面板打开即拉起会话。
            MacBatterySession.shared.start()
            let mac = MacBatterySession.shared
            AppLog.warn("ControlCenter", "面板内容出现", [
                "desktopGlass": ControlCenterChrome.usesDesktopSamplingGlass ? 1 : 0,
                "fogHardShape": ControlCenterChrome.panelFogUsesHardShape ? 1 : 0,
                "absorbClicks": ControlCenterChrome.panelAbsorbsClicksInBounds ? 1 : 0,
                "hasMacBattery": mac.hasInternalBattery ? 1 : 0,
                "macPercent": mac.latest?.percent ?? -1,
                "peripherals": batterySession.devices.count
            ])
        }
    }

    @ViewBuilder
    private func tileRow(_ ids: [MenuControlCenterTileID]) -> some View {
        HStack(spacing: ControlCenterChrome.gridSpacing) {
            ForEach(ids) { id in
                tileButton(id)
                    // 正计时 / 倒计时等同规格：同行定高，禁 infinity 撑高整板。
                    .frame(maxWidth: .infinity)
                    .frame(height: ControlCenterChrome.tileRowMinHeight)
            }
        }
        .frame(height: ControlCenterChrome.tileRowMinHeight)
    }

    /// 不用系统 Button：悬停/按下会加深；点按走手势，外观恒为未命中态。
    @ViewBuilder
    private func tileButton(_ id: MenuControlCenterTileID) -> some View {
        let navigate = id.showsNavigateChevronOnHover
        Group {
            if navigate {
                navigateChrome(id: id.rawValue) {
                    tileChrome(id)
                }
                .onTapGesture { handleTap(id) }
            } else {
                tileChrome(id)
                    .onTapGesture { handleTap(id) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Capsule())
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title(for: id))
    }

    /// 可跳转钮：悬停时右侧才出右箭头（倒计时 / 屏底弹层 / 设备设置同款）。
    private func navigateChrome<Content: View>(
        id: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let hovered = hoveredNavigateID == id
        return ZStack(alignment: .trailing) {
            content()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .padding(.trailing, 10)
                .opacity(hovered ? 1 : 0)
                .animation(.easeOut(duration: 0.12), value: hovered)
                .allowsHitTesting(false)
        }
        .onHover { inside in
            if inside {
                hoveredNavigateID = id
            } else if hoveredNavigateID == id {
                hoveredNavigateID = nil
            }
        }
    }

    private func tileChrome(_ id: MenuControlCenterTileID) -> some View {
        VStack(spacing: 6) {
            Image(systemName: id.symbolName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTile)
                .frame(height: 22)
            Text(title(for: id))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 6)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
    }

    /// 本机 + 各外设各自一颗钮，不整块包卡、无区标题。
    private var batteryDevicesRow: some View {
        HStack(spacing: ControlCenterChrome.gridSpacing) {
            if let snap = macBatterySnapshot {
                deviceButton(
                    navigateID: "macBattery",
                    symbol: snap.isCharging ? "battery.100.bolt" : "laptopcomputer",
                    title: L10n.ControlCenter.macBattery,
                    value: "\(snap.percent)%",
                    showsNavigateChevron: true
                ) {
                    ControlCenterActions.openMacBatterySettings()
                }
            }
            if batterySession.devices.isEmpty {
                Text(L10n.ControlCenter.noPeripherals)
                    .font(.system(size: 11))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                let peripheralNavigates =
                    batterySettings.peripheralClickAction == .openBluetoothSettings
                ForEach(batterySession.devices.prefix(3)) { device in
                    deviceButton(
                        navigateID: "peripheral.\(device.id)",
                        symbol: "headphones",
                        title: device.name,
                        value: device.percent.map { "\($0)%" } ?? "—",
                        showsNavigateChevron: peripheralNavigates
                    ) {
                        ControlCenterActions.handlePeripheralDeviceTap(deviceID: device.id)
                    }
                }
            }
        }
    }

    /// 会话快照优先；若尚未播种则现场读 IOPS，避免本机钮空白一帧。
    private var macBatterySnapshot: MacBatteryProbe.Snapshot? {
        if let latest = macBattery.latest {
            return latest
        }
        return MacBatteryProbe.snapshot()
    }

    @ViewBuilder
    private func deviceButton(
        navigateID: String,
        symbol: String,
        title: String,
        value: String,
        showsNavigateChevron: Bool,
        onTap: @escaping () -> Void
    ) -> some View {
        let chrome = VStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTile)
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(value)
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(ControlCenterChrome.onTile)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())

        if showsNavigateChevron {
            navigateChrome(id: navigateID) { chrome }
                .onTapGesture(perform: onTap)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(title)
        } else {
            chrome
                .onTapGesture(perform: onTap)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(title)
        }
    }

    private var worldClockFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.ControlCenter.worldClockSection)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)

            if worldClockSettings.cities.isEmpty {
                Text(L10n.ControlCenter.noWorldClocks)
                    .font(.system(size: 11))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
            } else {
                HStack(spacing: 8) {
                    ForEach(worldClockSettings.cities.prefix(3)) { city in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(city.displayTitle)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                                .lineLimit(1)
                            Text(worldClockTime(city))
                                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .foregroundStyle(ControlCenterChrome.onTile)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
    }

    private func handleTap(_ id: MenuControlCenterTileID) {
        switch id {
        case .ocrSelect:
            ControlCenterActions.beginOCR()
        case .colorPick:
            ControlCenterActions.beginColorPick()
        case .screenshot:
            ControlCenterActions.beginScreenshot()
        case .screenRecord:
            ControlCenterActions.beginScreenRecord()
        case .countUp:
            ControlCenterActions.startCountUp()
        case .countdown:
            ControlCenterActions.presentCountdownPicker()
        case .shelf:
            ControlCenterActions.presentBottomSheet(.shelf)
        case .stocks:
            ControlCenterActions.presentBottomSheet(.stocks)
        case .volume:
            ControlCenterActions.presentBottomSheet(.volume)
        case .projects:
            ControlCenterActions.presentBottomSheet(.projects)
        }
    }

    private func title(for id: MenuControlCenterTileID) -> String {
        switch id {
        case .ocrSelect: return L10n.ControlCenter.ocrSelect
        case .colorPick: return L10n.ControlCenter.colorPick
        case .screenshot: return L10n.ControlCenter.screenshot
        case .screenRecord: return L10n.ControlCenter.screenRecord
        case .countUp: return L10n.ControlCenter.countUp
        case .countdown: return L10n.ControlCenter.countdown
        case .shelf: return L10n.ControlCenter.shelf
        case .stocks: return L10n.ControlCenter.stocks
        case .volume: return L10n.ControlCenter.volume
        case .projects: return L10n.ControlCenter.projects
        }
    }

    private func worldClockTime(_ city: WorldClockCity) -> String {
        let tz = TimeZone(identifier: city.timeZoneID) ?? .current
        let formatter = DateFormatter()
        formatter.timeZone = tz
        formatter.locale = Locale.current
        formatter.dateFormat = worldClockSettings.use24Hour ? "HH:mm" : "h:mm a"
        return formatter.string(from: Date())
    }
}
