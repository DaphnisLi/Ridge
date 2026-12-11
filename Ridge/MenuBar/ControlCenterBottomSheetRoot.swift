import SwiftUI

/// 屏底弹层：整窗偏白半透明（无磨砂，含坞带）；内容控件为控制中心同款玻璃（PRODUCT §6.1）。
struct ControlCenterBottomSheetRoot: View {
    let sheet: ControlCenterActions.BottomSheet
    var contentBottomInset: CGFloat
    var contentHeight: CGFloat = ControlCenterChrome.bottomSheetHeight
    var onClose: () -> Void

    private var sheetShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: ControlCenterChrome.bottomSheetTopCornerRadius,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: ControlCenterChrome.bottomSheetTopCornerRadius,
            style: .continuous
        )
    }

    /// 剪贴板弹层自带顶栏（搜索/筛选/设置/关闭），其它 sheet 用通用标题栏。
    private var showsStandardToolbar: Bool {
        sheet != .shelf
    }

    var body: some View {
        ZStack(alignment: .top) {
            // 整窗偏白半透明（含坞带）；无磨砂/模糊，仅透明白罩 + 轻阴影朦胧。
            // 内容区须可命中（吞点击）；坞带点穿由 PassthroughView 在 NS 层裁掉。
            sheetShape
                .fill(Color.white.opacity(ControlCenterChrome.bottomSheetWhiteTintAlpha))
                .shadow(
                    color: .black.opacity(ControlCenterChrome.bottomSheetShadowOpacity),
                    radius: ControlCenterChrome.bottomSheetShadowRadius,
                    y: ControlCenterChrome.bottomSheetShadowY
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(sheetShape)

            VStack(spacing: 0) {
                if showsStandardToolbar {
                    standardToolbar
                    Rectangle()
                        .fill(ControlCenterChrome.bottomSheetDividerColor)
                        .frame(height: 1)
                }

                Group {
                    switch sheet {
                    case .shelf:
                        ShelfClipboardDeckView(
                            onOpenSettings: openSettings,
                            onClose: onClose
                        )
                    case .stocks:
                        StockIslandView(
                            session: StockSession.shared,
                            settings: StockSettings.shared
                        )
                    case .volume:
                        SoundMixerDeckView()
                    case .projects:
                        ProjectReleaseDeckView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, showsStandardToolbar ? 12 : 0)
                .padding(.bottom, showsStandardToolbar ? 10 : 0)
                .environment(\.bottomSheetLightContent, false)
            }
            .frame(height: contentHeight)
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .preferredColorScheme(.dark)
        .onAppear {
            AppLog.debug("ControlCenter", "底栏内容出现", [
                "sheet": sheet.rawValue,
                "contentBottomInset": Int(contentBottomInset),
                "contentHeight": Int(contentHeight),
                "dockClearance": Int(ControlCenterChrome.bottomSheetDockClearance)
            ])
            switch sheet {
            case .shelf:
                break
            case .stocks:
                StockSession.shared.start()
            case .volume:
                SoundSession.shared.start()
            case .projects:
                ProjectReleaseSession.shared.start()
            }
        }
    }

    private var standardToolbar: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.bottomSheetTitleColor)
            Spacer(minLength: 0)
            Button(action: openSettings) {
                Image(systemName: "gearshape")
                    .font(.system(size: 13, weight: .semibold))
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
            .accessibilityLabel(L10n.Common.settings)
            .help(L10n.Common.settings)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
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
            .accessibilityLabel(L10n.Common.close)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var title: String {
        switch sheet {
        case .shelf: return L10n.ControlCenter.shelf
        case .stocks: return L10n.ControlCenter.stocks
        case .volume: return L10n.ControlCenter.volume
        case .projects: return L10n.ControlCenter.projects
        }
    }

    private var settingsWidgetID: WidgetID {
        switch sheet {
        case .shelf:
            return ControlDeckSettings.pageIDPrefix + ".shelf"
        case .stocks:
            return "builtin.stocks"
        case .volume:
            return ControlDeckSettings.pageIDPrefix + ".volume"
        case .projects:
            return ControlDeckSettings.pageIDPrefix + ".projects"
        }
    }

    private func openSettings() {
        AppLog.info("ControlCenter", "底栏打开设置", ["sheet": sheet.rawValue, "id": settingsWidgetID])
        onClose()
        SettingsNavigator.shared.openWidgetPreview(settingsWidgetID)
    }
}
