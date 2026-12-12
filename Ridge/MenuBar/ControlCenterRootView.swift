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
    @State private var draggingResidentID: ControlCenterResidentID?
    /// 遗留：曾控制整板雾底；PRODUCT 已关 wash，忽略此旗标。
    var drawsPanelBackground: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
            tileSection(rows: layout.visibleRows, zone: .visible)

            let visibleResidents = layout.visibleResidents
            if !visibleResidents.isEmpty {
                VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
                    ForEach(visibleResidents) { id in
                        residentChrome(id, zone: .visible)
                    }
                }
                .padding(.top, ControlCenterChrome.tileToResidentSpacing - ControlCenterChrome.sectionSpacing)
            }

            if layout.isEditing, layout.hasHiddenItems {
                editZoneDivider
                tileSection(rows: layout.hiddenRows, zone: .hidden)
                // 未显示区与显示区同款样式，仅 + / − 不同；顺序跟 residentOrder。
                ForEach(layout.hiddenResidents) { id in
                    residentChrome(id, zone: .hidden)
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

    private func residentEditBadge(_ id: ControlCenterResidentID, zone: ControlCenterTileZone) -> some View {
        let isMinus = zone == .visible
        return editBadgeButton(isMinus: isMinus) {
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

    /// 显示区 / 未显示区同款真实样式；编辑态贴 ±、同区可拖排，内容点按关闭。
    @ViewBuilder
    private func residentChrome(_ id: ControlCenterResidentID, zone: ControlCenterTileZone) -> some View {
        let content = Group {
            switch id {
            case .worldClock:
                worldClockFooter
            case .peripherals:
                batteryDevicesRow
            }
        }

        Group {
            if layout.isEditing {
                // 内容禁点；拖排命中走透明层，± 叠在更上层。
                content
                    .allowsHitTesting(false)
                    .opacity(draggingResidentID == id ? 0.45 : 1)
                    .background {
                        Color.clear
                            .contentShape(Rectangle())
                            .onDrag {
                                draggingResidentID = id
                                AppLog.debug("ControlCenter", "开始拖拽常驻", ["id": id.rawValue])
                                return NSItemProvider(object: id.rawValue as NSString)
                            }
                            .onDrop(
                                of: [.text, .plainText, .utf8PlainText],
                                delegate: ControlCenterResidentReorderDropDelegate(
                                    targetID: id,
                                    zone: zone,
                                    draggingID: $draggingResidentID,
                                    layout: layout
                                )
                            )
                    }
            } else {
                content
            }
        }
        .overlay(alignment: .topTrailing) {
            if layout.isEditing {
                residentEditBadge(id, zone: zone)
                    .padding(ControlCenterChrome.editBadgeEdgeInset)
            }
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
                ControlCenterActions.openWorldClockSettings()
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

    /// 最底一行：左设置 · 中编辑控制/完成 · 右退出（与磁贴同款胶囊玻璃小钮，宽度贴合文字）。
    private var editControlsButton: some View {
        HStack(spacing: 0) {
            footerGlassButton(L10n.Common.settings) {
                ControlCenterActions.openSettings()
            }
            Spacer(minLength: ControlCenterChrome.gridSpacing)
            footerGlassButton(
                layout.isEditing ? L10n.ControlCenter.editDone : L10n.ControlCenter.editControls
            ) {
                layout.setEditing(!layout.isEditing)
            }
            Spacer(minLength: ControlCenterChrome.gridSpacing)
            footerGlassButton(L10n.Common.quitApp) {
                ControlCenterActions.quitApp()
            }
        }
        // 底距留白：面板高按 SwiftUI 测高结算，内容常溢出几 pt，玻璃下圆弧不能被窗缘平切。
        .padding(.top, 2)
        .padding(.bottom, 6)
    }

    /// 底栏小玻璃钮：沿用磁贴 clear 玻璃 + 缘线；宽度只跟文字走，别再等分撑满。
    private func footerGlassButton(_ title: String, action: @escaping () -> Void) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(ControlCenterChrome.onTileSecondary)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.vertical, 5)
            .padding(.horizontal, 10)
            .background { ControlCenterClearGlassBackground() }
            .overlay { ControlCenterTileEdgeHairlinesOverlay() }
            .contentShape(Capsule())
            .onTapGesture(perform: action)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(title)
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
            ControlCenterActions.presentShelfPanel()
        case .stocks:
            ControlCenterActions.presentStocksPanel()
        case .volume:
            ControlCenterActions.presentVolumePanel()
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

    /// 拖入即让位，后续项即时后移/前移（PRODUCT §6.1）。
    func dropEntered(info: DropInfo) {
        guard let draggingID, draggingID != targetID else { return }
        guard isSameZone(draggingID) else { return }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            _ = layout.move(dragged: draggingID, onto: targetID, persistNow: false)
        }
    }

    func performDrop(info: DropInfo) -> Bool {
        let finished = draggingID
        draggingID = nil
        guard finished != nil else { return false }
        layout.persistPendingLayout(reason: "tileDrop")
        return true
    }

    private func isSameZone(_ id: MenuControlCenterTileID) -> Bool {
        switch zone {
        case .visible:
            return layout.visibleOrder.contains(id) && layout.visibleOrder.contains(targetID)
        case .hidden:
            return layout.hiddenOrder.contains(id) && layout.hiddenOrder.contains(targetID)
        }
    }
}

private struct ControlCenterResidentReorderDropDelegate: DropDelegate {
    let targetID: ControlCenterResidentID
    let zone: ControlCenterTileZone
    @Binding var draggingID: ControlCenterResidentID?
    let layout: ControlCenterLayoutStore

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func dropEntered(info: DropInfo) {
        guard let draggingID, draggingID != targetID else { return }
        guard isSameZone(draggingID) else { return }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            _ = layout.moveResident(dragged: draggingID, onto: targetID, persistNow: false)
        }
    }

    func performDrop(info: DropInfo) -> Bool {
        let finished = draggingID
        draggingID = nil
        guard finished != nil else { return false }
        layout.persistPendingLayout(reason: "residentDrop")
        return true
    }

    private func isSameZone(_ id: ControlCenterResidentID) -> Bool {
        switch zone {
        case .visible:
            return layout.isResidentVisible(id) && layout.isResidentVisible(targetID)
        case .hidden:
            return !layout.isResidentVisible(id) && !layout.isResidentVisible(targetID)
        }
    }
}
