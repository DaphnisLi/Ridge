import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// 限高时可滚的控制中心宿主（顶缘仍完整可见）。
struct ControlCenterScrollHost<Content: View>: View {
    var maxHeight: CGFloat
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            content()
        }
        .frame(width: ControlCenterChrome.panelWidth, height: maxHeight, alignment: .top)
        // 无整板雾底；命中由 HitAbsorbingView 按内容框裁。
        .padding(ControlCenterChrome.panelFogBleed)
    }
}

/// 菜单栏控制中心主面板（PRODUCT §6.1）。
struct ControlCenterRootView: View {
    @ObservedObject private var batterySession = BatterySession.shared
    @ObservedObject private var batterySettings = BatterySettings.shared
    @ObservedObject private var worldClockSettings = WorldClockSettings.shared
    @ObservedObject private var layout = ControlCenterLayoutStore.shared
    /// 可跳转磁贴 / 设备钮悬停态（右侧箭头）。
    @State private var hoveredNavigateID: String?
    @State private var draggingTileID: MenuControlCenterTileID?
    /// 遗留：曾控制整板雾底；PRODUCT 已关 wash，忽略此旗标。
    var drawsPanelBackground: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
            tileSection(rows: layout.visibleRows, zone: .visible)

            if layout.showsPeripherals || layout.showsWorldClock {
                VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
                    if layout.showsPeripherals {
                        residentVisibleChrome(.peripherals) { batteryDevicesRow }
                    }
                    if layout.showsWorldClock {
                        residentVisibleChrome(.worldClock) { worldClockFooter }
                    }
                }
                .padding(.top, ControlCenterChrome.tileToResidentSpacing - ControlCenterChrome.sectionSpacing)
            }

            if layout.isEditing, layout.hasHiddenItems {
                editZoneDivider
                tileSection(rows: layout.hiddenRows, zone: .hidden)
                if !layout.showsPeripherals {
                    residentHiddenCard(.peripherals)
                }
                if !layout.showsWorldClock {
                    residentHiddenCard(.worldClock)
                }
            }

            editControlsButton
        }
        .padding(ControlCenterChrome.contentInset)
        .frame(width: ControlCenterChrome.panelWidth)
        // 高度随内容收束；禁止在测高时被无限高提案撑满屏。
        .fixedSize(horizontal: false, vertical: true)
        // 无整板雾底（只留磁贴玻璃）；bleed=0 时不垫空边。
        .padding(ControlCenterChrome.panelFogBleed)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.ControlCenter.panelAccessibility)
        .onAppear {
            BatterySession.shared.start()
            AppLog.warn("ControlCenter", "面板内容出现", [
                "desktopGlass": ControlCenterChrome.usesDesktopSamplingGlass ? 1 : 0,
                "wash": ControlCenterChrome.panelFogDrawsWash ? 1 : 0,
                "fogHardShape": ControlCenterChrome.panelFogUsesHardShape ? 1 : 0,
                "absorbClicks": ControlCenterChrome.panelAbsorbsClicksInBounds ? 1 : 0,
                "peripherals": batterySession.devices.count,
                "editing": layout.isEditing,
                "visible": layout.visibleOrder.count,
                "hidden": layout.hiddenOrder.count
            ])
        }
    }

    @ViewBuilder
    private func tileSection(rows: [[MenuControlCenterTileID]], zone: ControlCenterTileZone) -> some View {
        // 未显示区为空时整块不渲染（见 body）；此处不再画空态文案。
        ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
            tileRow(row, zone: zone)
        }
    }

    private var editZoneDivider: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(height: 1)
            Text(L10n.ControlCenter.editHiddenSection)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .fixedSize()
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(height: 1)
        }
        .padding(.vertical, 2)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func tileRow(_ ids: [MenuControlCenterTileID], zone: ControlCenterTileZone) -> some View {
        HStack(spacing: ControlCenterChrome.gridSpacing) {
            ForEach(ids) { id in
                tileButton(id, zone: zone)
                    .frame(maxWidth: .infinity)
                    .frame(height: ControlCenterChrome.tileRowMinHeight)
            }
            if ids.count == 1 {
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: ControlCenterChrome.tileRowMinHeight)
                    .allowsHitTesting(false)
            }
        }
        .frame(height: ControlCenterChrome.tileRowMinHeight)
    }

    /// 不用系统 Button：悬停/按下会加深；点按走手势，外观恒为未命中态。
    @ViewBuilder
    private func tileButton(_ id: MenuControlCenterTileID, zone: ControlCenterTileZone) -> some View {
        let editing = layout.isEditing
        let chrome = tileChrome(id)
            .overlay(alignment: .topTrailing) {
                if editing {
                    // 贴磁贴内角，勿外探；否则贴面板右/上缘会被裁切。
                    editBadge(for: zone, id: id)
                        .padding(ControlCenterChrome.editBadgeEdgeInset)
                }
            }

        Group {
            if editing {
                chrome
                    .opacity(draggingTileID == id ? 0.45 : 1)
                    .onDrag {
                        draggingTileID = id
                        AppLog.debug("ControlCenter", "开始拖拽磁贴", ["id": id.rawValue])
                        return NSItemProvider(object: id.rawValue as NSString)
                    }
                    .onDrop(
                        of: [.text, .plainText, .utf8PlainText],
                        delegate: ControlCenterTileReorderDropDelegate(
                            targetID: id,
                            zone: zone,
                            draggingID: $draggingTileID,
                            layout: layout
                        )
                    )
            } else if id.showsNavigateChevronOnHover {
                navigateChrome(id: id.rawValue) { chrome }
                    .onTapGesture { handleTap(id) }
            } else {
                chrome
                    .onTapGesture { handleTap(id) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Capsule())
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title(for: id))
    }

    private func editBadge(for zone: ControlCenterTileZone, id: MenuControlCenterTileID) -> some View {
        let isMinus = zone == .visible
        return editBadgeButton(isMinus: isMinus) {
            if isMinus {
                layout.hide(id)
            } else {
                layout.show(id)
            }
        }
    }

    private func residentEditBadge(_ id: ControlCenterResidentID, isMinus: Bool) -> some View {
        editBadgeButton(isMinus: isMinus) {
            if isMinus {
                layout.hideResident(id)
            } else {
                layout.showResident(id)
            }
        }
    }

    private func editBadgeButton(isMinus: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                action()
            }
        } label: {
            Image(systemName: isMinus ? "minus.circle.fill" : "plus.circle.fill")
                .font(.system(size: 15, weight: .semibold))
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, isMinus ? Color.red.opacity(0.92) : Color.green.opacity(0.92))
                .shadow(color: .black.opacity(0.35), radius: 1, y: 0.5)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isMinus ? L10n.ControlCenter.editHideTile : L10n.ControlCenter.editShowTile)
    }

    /// 编辑态仍展示常驻；− 贴内角。编辑中禁用内容点按，只留 ±。
    private func residentVisibleChrome<Content: View>(
        _ id: ControlCenterResidentID,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .allowsHitTesting(!layout.isEditing)
            .overlay(alignment: .topTrailing) {
                if layout.isEditing {
                    residentEditBadge(id, isMinus: true)
                        .padding(ControlCenterChrome.editBadgeEdgeInset)
                }
            }
    }

    private func residentHiddenCard(_ id: ControlCenterResidentID) -> some View {
        HStack(spacing: 10) {
            Image(systemName: id.symbolName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTile)
            Text(residentTitle(id))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
        .overlay(alignment: .topTrailing) {
            residentEditBadge(id, isMinus: false)
                .padding(ControlCenterChrome.editBadgeEdgeInset)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(residentTitle(id))
    }

    private func residentTitle(_ id: ControlCenterResidentID) -> String {
        switch id {
        case .peripherals: return L10n.ControlCenter.peripheralsSection
        case .worldClock: return L10n.ControlCenter.worldClockSection
        }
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

    /// 仅外设电量钮（不展示本机）；不整块包卡、无区标题。
    private var batteryDevicesRow: some View {
        HStack(spacing: ControlCenterChrome.gridSpacing) {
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
                        symbol: device.kind.systemSymbol,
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

    @ViewBuilder
    private func deviceButton(
        navigateID: String,
        symbol: String,
        title: String,
        value: String,
        showsNavigateChevron: Bool,
        onTap: @escaping () -> Void
    ) -> some View {
        // 两行：上行图标+电量；下行设备名（PRODUCT §6.1）。
        let chrome = VStack(spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ControlCenterChrome.onTile)
                Text(value)
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(ControlCenterChrome.onTile)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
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
        let cities = Array(
            worldClockSettings.cities.prefix(ControlCenterChrome.worldClockSummaryMaxCities)
        )
        let body = Group {
            if cities.isEmpty {
                Text(L10n.ControlCenter.noWorldClocks)
                    .font(.system(size: 11))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                // 无「世界时钟」标题；1～4 城均分整卡，每一等分内居中。
                HStack(spacing: 8) {
                    ForEach(cities) { city in
                        VStack(alignment: .center, spacing: 2) {
                            Text(city.displayTitle)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .multilineTextAlignment(.center)
                            Text(worldClockTime(city))
                                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .foregroundStyle(ControlCenterChrome.onTile)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())

        return navigateChrome(id: "worldClock") { body }
            .onTapGesture {
                ControlCenterActions.presentBottomSheet(.worldClock)
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(L10n.ControlCenter.worldClockSection)
            .onAppear {
                AppLog.debug("ControlCenter", "世界时钟摘要", [
                    "shown": cities.count,
                    "pinned": worldClockSettings.cities.count,
                    "max": ControlCenterChrome.worldClockSummaryMaxCities
                ])
            }
    }

    /// 极小纯文字：宽高贴合文案，无大卡。
    private var editControlsButton: some View {
        HStack {
            Spacer(minLength: 0)
            Text(layout.isEditing ? L10n.ControlCenter.editDone : L10n.ControlCenter.editControls)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)
                .padding(.vertical, 2)
                .contentShape(Rectangle())
                .onTapGesture {
                    layout.setEditing(!layout.isEditing)
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(
                    layout.isEditing ? L10n.ControlCenter.editDone : L10n.ControlCenter.editControls
                )
            Spacer(minLength: 0)
        }
        .padding(.top, 2)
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

// MARK: - Reorder

private enum ControlCenterTileZone {
    case visible
    case hidden
}

private struct ControlCenterTileReorderDropDelegate: DropDelegate {
    let targetID: MenuControlCenterTileID
    let zone: ControlCenterTileZone
    @Binding var draggingID: MenuControlCenterTileID?
    let layout: ControlCenterLayoutStore

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        let finished = draggingID
        draggingID = nil
        guard let finished, finished != targetID else { return false }
        let sameZone: Bool
        switch zone {
        case .visible:
            sameZone = layout.visibleOrder.contains(finished) && layout.visibleOrder.contains(targetID)
        case .hidden:
            sameZone = layout.hiddenOrder.contains(finished) && layout.hiddenOrder.contains(targetID)
        }
        guard sameZone else {
            AppLog.debug("ControlCenter", "拒绝跨区拖拽磁贴", [
                "id": finished.rawValue,
                "onto": targetID.rawValue
            ])
            return false
        }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            _ = layout.move(dragged: finished, onto: targetID)
        }
        return true
    }
}
