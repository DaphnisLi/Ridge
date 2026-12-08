import SwiftUI

/// 倒计时二级面板：同款朦胧玻璃底 + 预设时长钮（PRODUCT §6.1）。
struct ControlCenterCountdownPanelView: View {
    @ObservedObject private var focusSettings = FocusTimerSettings.shared
    var drawsPanelBackground: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
            Text(L10n.ControlCenter.countdownPick)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: ControlCenterChrome.gridSpacing),
                    GridItem(.flexible(), spacing: ControlCenterChrome.gridSpacing)
                ],
                spacing: ControlCenterChrome.gridSpacing
            ) {
                ForEach(focusSettings.presets.prefix(6)) { preset in
                    presetChrome(preset)
                        .contentShape(Capsule())
                        .onTapGesture {
                            ControlCenterActions.startCountdown(
                                minutes: preset.minutes,
                                title: preset.title.isEmpty ? nil : preset.title
                            )
                        }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityLabel(L10n.ControlCenter.minutesLabel(preset.minutes))
                }
            }
        }
        .padding(ControlCenterChrome.contentInset)
        .frame(width: ControlCenterChrome.panelWidth)
        .fixedSize(horizontal: false, vertical: true)
        .padding(drawsPanelBackground ? ControlCenterChrome.panelFogBleed : 0)
        .background {
            if drawsPanelBackground {
                ControlCenterPanelWashBackground()
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.ControlCenter.countdownPick)
        .onAppear {
            AppLog.debug("ControlCenter", "倒计时二级面板出现", [
                "presets": min(6, focusSettings.presets.count)
            ])
        }
    }

    private func presetChrome(_ preset: FocusTimerPreset) -> some View {
        let title = preset.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return VStack(spacing: 4) {
            Text(L10n.ControlCenter.minutesLabel(preset.minutes))
                .font(.system(size: 15, weight: .semibold).monospacedDigit())
                .foregroundStyle(ControlCenterChrome.onTile)
            if !title.isEmpty {
                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(ControlCenterChrome.onTileSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: ControlCenterChrome.tileMinHeight)
        .padding(.vertical, 8)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
    }
}
