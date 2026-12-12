import SwiftUI

struct IslandSettingsPane: View {
    @ObservedObject var settings: IslandSettings
    @State private var connectedScreens: [IslandDisplayPolicy.ScreenInfo] = IslandDisplayPolicy.connectedScreens()
    /// 提示时间输入草稿（秒）；提交时钳制回 `IslandTipDuration.range`。
    @State private var tipDurationText = ""
    @FocusState private var tipDurationFocused: Bool

    /// 下圆角曲率预设（仅 pt；默认 18）。
    private enum CornerRadiusPreset: Double, CaseIterable, Identifiable {
        case pt8 = 8
        case pt18 = 18
        case pt24 = 24

        var id: Double { rawValue }

        var title: String { "\(Int(rawValue)) pt" }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                // 标题 / 说明在顶栏左上，页内从主题卡开始。
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    displaysCard
                    themeCard
                    Grid(horizontalSpacing: SettingsChrome.Spacing.stack, verticalSpacing: SettingsChrome.Spacing.stack) {
                        GridRow(alignment: .top) {
                            geometryCard
                            motionCard
                        }
                    }
                    tipDurationCard
                    fullscreenCard
                }
                .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
                .padding(.top, 16)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)

            SettingsRestoreDefaultsFooter {
                settings.restoreDefaults()
                AppLog.info("Settings", "已恢复默认设置")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SettingsChrome.pageBackground)
        .onAppear {
            guard MenuBarController.shared?.settingsWindow != nil else { return }
            // 页内已有岛预览；打开设置不再钉住展开真岛。
            IslandController.shared?.beginSettingsSessionCollapsed()
            AppLog.debug("Settings", "灵动岛设置页已显示")
        }
        .onChange(of: settings.animationSpeed) { _, value in
            AppLog.info("Settings", "动画速度已更新", ["speed": value])
        }
        .onChange(of: settings.hideInFullscreen) { _, value in
            AppLog.info("Settings", "全屏禁用岛", ["enabled": value])
        }
        .onChange(of: settings.hapticIntensity) { _, value in
            AppLog.info("Settings", "震感强度", ["level": value.rawValue])
            IslandHaptics.play(value)
        }
        .onChange(of: settings.bottomCornerRadius) { _, value in
            let previewH = IslandBottomRadiusPolicy.settingsGeometryPreviewHeight
            let previewW = IslandBottomRadiusPolicy.settingsGeometryPreviewWidth
            let effective = IslandBottomRadiusPolicy.clamped(
                preferred: CGFloat(value),
                panelWidth: previewW,
                panelHeight: previewH
            )
            AppLog.info("Settings", "下圆角已更新", [
                "radius": value,
                "previewEffective": effective,
                "previewH": Int(previewH)
            ])
        }
        .onChange(of: settings.theme) { _, value in
            AppLog.info("Settings", "预设主题", ["theme": value.rawValue])
        }
        .onAppear {
            refreshConnectedScreens()
            tipDurationText = "\(settings.tipDurationSeconds)"
        }
        .onChange(of: settings.tipDurationSeconds) { _, value in
            if !tipDurationFocused {
                tipDurationText = "\(value)"
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
        ) { _ in
            refreshConnectedScreens()
        }
    }

    private func refreshConnectedScreens() {
        connectedScreens = IslandDisplayPolicy.connectedScreens()
        AppLog.debug("Settings", "显示器列表已刷新", [
            "online": connectedScreens.count,
            "nsScreens": NSScreen.screens.count,
            "names": connectedScreens.map(\.name),
            "mirrored": connectedScreens.filter(\.isMirrored).count
        ])
    }

    // MARK: - Displays

    private var displaysCard: some View {
        SettingsBentoCard {
            SettingsBentoCardTitle(
                symbol: "display.2",
                tint: SettingsChrome.primary,
                title: L10n.Settings.displaysTitle
            )

            Text(L10n.Settings.displaysSubtitle)
                .font(SettingsChrome.Font.caption)
                .foregroundStyle(SettingsChrome.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)

            // 与主题卡同款芯片；屏数变多时自适应换行，避免挤成一排。
            LazyVGrid(
                columns: [
                    GridItem(.adaptive(minimum: 168), spacing: 10, alignment: .top)
                ],
                alignment: .leading,
                spacing: 10
            ) {
                ForEach(connectedScreens) { screen in
                    IslandDisplayChip(
                        title: screen.name,
                        subtitle: nil,
                        badges: displayBadges(for: screen),
                        silhouette: screen.hasHardwareNotch ? .notch : .capsule,
                        selected: settings.selectedDisplayIDs.contains(screen.displayID)
                    ) {
                        settings.toggleDisplaySelection(screen.displayID)
                    }
                }
            }
        }
    }

    private func displayBadges(for screen: IslandDisplayPolicy.ScreenInfo) -> [String] {
        var badges: [String] = []
        if screen.isMain {
            badges.append(L10n.Settings.displaysMainBadge)
        }
        badges.append(
            screen.hasHardwareNotch
                ? L10n.Settings.displaysNotchBadge
                : L10n.Settings.displaysCapsuleBadge
        )
        if screen.isMirrored {
            badges.append(L10n.Settings.displaysMirrorBadge)
        }
        return badges
    }

    // MARK: - Theme

    private var themeCard: some View {
        SettingsBentoCard {
            SettingsBentoCardTitle(
                symbol: "paintpalette.fill",
                tint: SettingsChrome.primary,
                title: L10n.Settings.presetTheme
            )

            HStack(spacing: 10) {
                ForEach(IslandTheme.allCases) { theme in
                    IslandThemeChip(
                        theme: theme,
                        selected: settings.theme == theme
                    ) {
                        settings.theme = theme
                    }
                }
            }
        }
    }

    // MARK: - 下圆角曲率

    private var matchedCornerPreset: CornerRadiusPreset? {
        CornerRadiusPreset.allCases.first {
            abs($0.rawValue - settings.bottomCornerRadius) < 0.5
        }
    }

    private var currentCurvatureBadge: String {
        "\(Int(settings.bottomCornerRadius.rounded())) pt"
    }

    private var geometryCard: some View {
        SettingsBentoCard {
            HStack(alignment: .center) {
                SettingsBentoCardTitle(
                    symbol: "rectangle.portrait.bottomhalf.inset.filled",
                    tint: Color(red: 0.35, green: 0.40, blue: 0.95),
                    title: L10n.Settings.geometryTitle
                )
                Spacer(minLength: 8)
                HStack(spacing: 4) {
                    Text(L10n.Settings.curvatureLabel)
                        .font(SettingsChrome.Font.monoCaption)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                    Text(currentCurvatureBadge)
                        .font(SettingsChrome.Font.monoEmphasis)
                        .foregroundStyle(SettingsChrome.onSurface)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(SettingsChrome.surfaceContainer.opacity(0.9)))
            }

            cornerPresetBar

            SettingsSliderRow(
                title: L10n.Settings.bottomCorner,
                valueText: "\(Int(settings.bottomCornerRadius.rounded())) pt",
                value: Binding(
                    get: { settings.bottomCornerRadius },
                    set: { settings.bottomCornerRadius = min(max($0, 0), 32) }
                ),
                range: 0...32,
                step: 1,
                leading: "\(L10n.Settings.cornerSquare) (0 pt)",
                trailing: "\(L10n.Settings.cornerRoundMax) (32 pt)"
            )

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.Settings.geometryPreview)
                        .font(SettingsChrome.Font.label)
                        .foregroundStyle(SettingsChrome.onSurface)
                    Text(L10n.Settings.geometryPreviewHint)
                        .font(SettingsChrome.Font.footnote)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                geometryMiniPreview
            }
            .padding(.top, 8)
            .overlay(alignment: .top) {
                SettingsHairline.flush
            }
        }
    }

    private var cornerPresetBar: some View {
        let active = matchedCornerPreset
        return SettingsSegmentedControl(
            items: CornerRadiusPreset.allCases.map { preset in
                .init(
                    id: "\(Int(preset.rawValue))",
                    title: preset.title,
                    selected: active == preset
                ) {
                    settings.bottomCornerRadius = preset.rawValue
                    AppLog.info("Settings", "下圆角预设", [
                        "radius": preset.rawValue
                    ])
                }
            }
        )
    }

    /// 顶部平直贴顶、底部双圆角；高度见 `IslandBottomRadiusPolicy.settingsGeometryPreviewHeight`。
    private var geometryMiniPreview: some View {
        let palette = settings.theme.palette
        let previewH = IslandBottomRadiusPolicy.settingsGeometryPreviewHeight
        let previewW = IslandBottomRadiusPolicy.settingsGeometryPreviewWidth
        let radius = IslandBottomRadiusPolicy.clamped(
            preferred: CGFloat(settings.bottomCornerRadius),
            panelWidth: previewW,
            panelHeight: previewH
        )
        return VStack(spacing: 0) {
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.white)
                    .frame(width: 6, height: 6)
                Capsule()
                    .fill(Color.white.opacity(0.6))
                    .frame(width: 28, height: 4)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 8)
        }
        .frame(width: previewW, height: previewH)
        .background(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: radius,
                bottomTrailingRadius: radius,
                topTrailingRadius: 0,
                style: .continuous
            )
            .fill(palette.fill)
            .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
        )
        .accessibilityLabel(
            "\(L10n.Settings.geometryPreview)，\(Int(radius.rounded())) pt"
        )
        .animation(.easeOut(duration: 0.15), value: settings.bottomCornerRadius)
        .animation(.easeOut(duration: 0.15), value: settings.theme)
    }

    // MARK: - Motion / Haptic

    private var matchedSpeedPreset: IslandAnimationSpeedPreset? {
        IslandAnimationSpeedPreset.allCases.first { abs($0.rawValue - settings.animationSpeed) < 0.05 }
    }

    private var speedTagText: String {
        let value = String(format: "%.1f×", settings.animationSpeed)
        if let preset = matchedSpeedPreset {
            return "\(value) \(preset.title)"
        }
        return "\(value) \(L10n.Settings.presetCustom)"
    }

    private var motionCard: some View {
        SettingsBentoCard {
            HStack {
                SettingsBentoCardTitle(
                    symbol: "waveform.path",
                    tint: Color(red: 0.95, green: 0.45, blue: 0.20),
                    title: L10n.Settings.motionTitle
                )
                Spacer(minLength: 8)
                Text(speedTagText)
                    .font(SettingsChrome.Font.monoCaption)
                    .foregroundStyle(SettingsChrome.onSurfaceVariant)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(SettingsChrome.surfaceContainer)
                    )
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.Settings.animationSpeed)
                        .font(SettingsChrome.Font.label)
                        .foregroundStyle(SettingsChrome.onSurface)
                    Spacer(minLength: 0)
                    Text(String(format: "%.1f×", settings.animationSpeed))
                        .font(SettingsChrome.Font.monoLabel)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                }

                SettingsSegmentedControl(
                    items: IslandAnimationSpeedPreset.allCases.map { preset in
                        .init(
                            id: preset.id,
                            title: "\(preset.title) (\(String(format: "%.1f×", preset.rawValue)))",
                            selected: matchedSpeedPreset == preset
                        ) {
                            settings.animationSpeed = preset.rawValue
                            AppLog.info("Settings", "动画速度预设", [
                                "speed": preset.rawValue,
                                "preset": preset.title
                            ])
                        }
                    }
                )

                // 不用 step，避免 macOS Slider 在轨道下画出刻度点。
                Slider(
                    value: Binding(
                        get: { settings.animationSpeed },
                        set: { settings.animationSpeed = ($0 * 10).rounded() / 10 }
                    ),
                    in: 0.5...2.0
                )
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(L10n.Settings.hapticIntensity)
                        .font(SettingsChrome.Font.label)
                        .foregroundStyle(SettingsChrome.onSurface)
                    Text("(\(L10n.Settings.hapticTapticHint))")
                        .font(SettingsChrome.Font.caption)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                    Circle()
                        .fill(SettingsChrome.secondary)
                        .frame(width: 6, height: 6)
                    Spacer(minLength: 0)
                }

                SettingsSegmentedControl(
                    items: IslandHapticIntensity.allCases.map { level in
                        .init(
                            id: "\(level.rawValue)",
                            title: level.title,
                            selected: settings.hapticIntensity == level
                        ) {
                            settings.hapticIntensity = level
                        }
                    }
                )
            }
            .padding(.top, 6)
            .overlay(alignment: .top) {
                SettingsHairline.flush
            }
        }
    }

    // MARK: - Tip duration

    /// 瞬时提示与专注终局的统一停留时长；只此一处，别在各功能页再放时长设置。
    private var tipDurationCard: some View {
        SettingsBentoCard {
            HStack(alignment: .center) {
                SettingsBentoCardTitle(
                    symbol: "timer",
                    tint: Color(red: 0.30, green: 0.62, blue: 0.95),
                    title: L10n.Settings.tipDurationTitle
                )
                Spacer(minLength: 8)
                Text("\(settings.tipDurationSeconds) \(L10n.Settings.tipDurationUnit)")
                    .font(SettingsChrome.Font.monoEmphasis)
                    .foregroundStyle(SettingsChrome.onSurface)
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(SettingsChrome.surfaceContainer.opacity(0.9)))
            }

            Text(L10n.Settings.tipDurationSubtitle)
                .font(SettingsChrome.Font.caption)
                .foregroundStyle(SettingsChrome.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                TextField("", text: $tipDurationText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 56)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 12).monospacedDigit())
                    .focused($tipDurationFocused)
                    .onSubmit { commitTipDuration() }
                    .onChange(of: tipDurationText) { _, newValue in
                        let filtered = String(newValue.filter(\.isNumber).prefix(2))
                        if filtered != newValue { tipDurationText = filtered }
                        guard let seconds = Int(filtered) else { return }
                        settings.tipDurationSeconds = IslandTipDuration.clamped(seconds)
                    }
                Text(L10n.Settings.tipDurationUnit)
                    .font(SettingsChrome.Font.label)
                    .foregroundStyle(SettingsChrome.onSurface)
                Spacer(minLength: 8)
                Text(L10n.Settings.tipDurationRangeHint)
                    .font(SettingsChrome.Font.footnote)
                    .foregroundStyle(SettingsChrome.onSurfaceVariant)
            }
            .onChange(of: tipDurationFocused) { _, focused in
                if !focused { commitTipDuration() }
            }
        }
    }

    private func commitTipDuration() {
        guard let seconds = Int(tipDurationText) else {
            tipDurationText = "\(settings.tipDurationSeconds)"
            return
        }
        settings.tipDurationSeconds = IslandTipDuration.clamped(seconds)
        tipDurationText = "\(settings.tipDurationSeconds)"
        AppLog.info("Settings", "灵动岛提示时间已更新", [
            "seconds": settings.tipDurationSeconds
        ])
    }

    // MARK: - Fullscreen

    private var fullscreenCard: some View {
        SettingsBentoCard {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(red: 0.90, green: 0.98, blue: 0.93))
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(SettingsChrome.Font.iconTile)
                        .foregroundStyle(Color(red: 0.16, green: 0.65, blue: 0.40))
                }
                .frame(width: 32, height: 32)

                Text(L10n.Settings.hideInFullscreen)
                    .font(SettingsChrome.Font.cardTitle)
                    .foregroundStyle(SettingsChrome.onSurface)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Toggle("", isOn: $settings.hideInFullscreen)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
        }
    }

}

/// 显示器选择长卡片：顶部岛形示意 + 名称，样式对齐主题色卡。
private struct IslandDisplayChip: View {
    enum Silhouette {
        case notch
        case capsule
    }

    let title: String
    let subtitle: String?
    let badges: [String]
    let silhouette: Silhouette
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                displaySilhouette
                    .frame(maxWidth: .infinity)
                    .frame(height: IslandBottomRadiusPolicy.settingsIslandSwatchHeight)

                HStack(spacing: 4) {
                    Text(title)
                        .font(selected ? SettingsChrome.Font.chipSelected : SettingsChrome.Font.chip)
                        .foregroundStyle(SettingsChrome.onSurface)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    if selected {
                        Text(L10n.Settings.displaysInUse)
                            .font(SettingsChrome.Font.badgeTiny)
                            .foregroundStyle(SettingsChrome.primary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(
                                Capsule().fill(SettingsChrome.primary.opacity(0.12))
                            )
                    }
                }

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(SettingsChrome.Font.footnote)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                        .lineLimit(1)
                }

                if !badges.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(badges, id: \.self) { badge in
                            Text(badge)
                                .font(SettingsChrome.Font.badgeTiny)
                                .foregroundStyle(SettingsChrome.onSurfaceVariant)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(SettingsChrome.surfaceContainer))
                        }
                    }
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? SettingsChrome.primary.opacity(0.08) : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        selected ? SettingsChrome.primary : Color.black.opacity(0.05),
                        lineWidth: selected ? 2 : 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var displaySilhouette: some View {
        let fill = Color(red: 0.08, green: 0.09, blue: 0.11)
        switch silhouette {
        case .notch:
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(SettingsChrome.surfaceContainer)
                notchBar(fill: fill, width: 52)
                    .padding(.top, 0)
            }
        case .capsule:
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(SettingsChrome.surfaceContainer)
                capsuleBar(fill: fill, width: 56)
            }
        }
    }

    private func notchBar(fill: Color, width: CGFloat) -> some View {
        UnevenRoundedRectangle(
            topLeadingRadius: 0,
            bottomLeadingRadius: 8,
            bottomTrailingRadius: 8,
            topTrailingRadius: 0,
            style: .continuous
        )
        .fill(fill)
        .frame(width: width, height: 14)
    }

    private func capsuleBar(fill: Color, width: CGFloat) -> some View {
        Capsule()
            .fill(fill)
            .frame(width: width, height: 14)
    }
}

private struct IslandThemeChip: View {
    let theme: IslandTheme
    let selected: Bool
    let action: () -> Void

    private var palette: IslandPalette { theme.palette }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                IslandThemeSwatch(palette: palette)

                HStack(spacing: 4) {
                    Text(theme.title)
                        .font(selected ? SettingsChrome.Font.chipSelected : SettingsChrome.Font.chip)
                        .foregroundStyle(SettingsChrome.onSurface)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    if selected {
                        Text(L10n.Settings.themeInUse)
                            .font(SettingsChrome.Font.badgeTiny)
                            .foregroundStyle(SettingsChrome.primary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(
                                Capsule().fill(SettingsChrome.primary.opacity(0.12))
                            )
                    }
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? SettingsChrome.primary.opacity(0.08) : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        selected ? SettingsChrome.primary : Color.black.opacity(0.05),
                        lineWidth: selected ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

private struct IslandThemeSwatch: View {
    let palette: IslandPalette

    var body: some View {
        let shape = IslandPanelShape(bottomRadius: 10)
        HStack(spacing: 6) {
            Circle()
                .fill(palette.icon)
                .frame(width: 8, height: 8)
                .shadow(color: palette.icon.opacity(0.55), radius: 3)
            Capsule()
                .fill(palette.accentFill.opacity(0.8))
                .frame(width: 28, height: 4)
            Capsule()
                .fill(palette.secondary.opacity(0.45))
                .frame(width: 14, height: 4)
            Spacer(minLength: 0)
            Text("•••")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(palette.secondary.opacity(0.55))
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .frame(height: IslandBottomRadiusPolicy.settingsIslandSwatchHeight)
        .background(shape.fill(palette.fill))
        .clipShape(shape)
        .overlay(
            shape.stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}
