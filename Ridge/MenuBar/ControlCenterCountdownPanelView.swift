import AppKit
import SwiftUI

/// 倒计时二级面板：同款朦胧玻璃底 + 预设时长钮 + 自定义分钟（PRODUCT §6.1）。
/// 无「选择时长」标题；自定义单位为分钟。
struct ControlCenterCountdownPanelView: View {
    @ObservedObject private var focusSettings = FocusTimerSettings.shared
    @ObservedObject private var focusSession = FocusTimerSession.shared
    var drawsPanelBackground: Bool = true

    @State private var customText = ""

    private var parsedCustomMinutes: Int? {
        guard let value = Int(customText), value >= 1 else { return nil }
        return min(value, 180)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ControlCenterChrome.sectionSpacing) {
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

            customMinutesRow
        }
        .padding(ControlCenterChrome.contentInset)
        .frame(width: ControlCenterChrome.panelWidth)
        .fixedSize(horizontal: false, vertical: true)
        .background {
            if drawsPanelBackground {
                ControlCenterPanelWashBackground()
            }
        }
        .padding(drawsPanelBackground ? ControlCenterChrome.panelFogBleed : 0)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.ControlCenter.countdown)
        .onAppear {
            // 自定义分钟不预填默认值（禁 25）；空着等用户填写。
            AppLog.debug("ControlCenter", "倒计时二级面板出现", [
                "presets": min(6, focusSettings.presets.count),
                "customDraftEmpty": customText.isEmpty
            ])
        }
    }

    private var customMinutesRow: some View {
        HStack(spacing: 10) {
            ControlCenterMinutesField(text: $customText) { value in
                focusSession.setCustomMinutes(value)
            }
            .frame(width: 52, height: 28)

            Text(L10n.ControlCenter.minutesUnit)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ControlCenterChrome.onTileSecondary)

            Spacer(minLength: 8)

            Button {
                commitCustomStart()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text(L10n.ControlCenter.customCountdownStart)
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.18), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(parsedCustomMinutes == nil)
            .opacity(parsedCustomMinutes == nil ? 0.45 : 1)
            .accessibilityLabel(L10n.ControlCenter.customCountdownStart)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .frame(minHeight: ControlCenterChrome.tileMinHeight)
        .background { ControlCenterClearGlassBackground() }
        .overlay { ControlCenterTileEdgeHairlinesOverlay() }
        .contentShape(Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L10n.ControlCenter.customMinutesPlaceholder)
    }

    private func commitCustomStart() {
        guard let minutes = parsedCustomMinutes else {
            AppLog.warn("ControlCenter", "自定义倒计时忽略：分钟无效", ["text": customText])
            return
        }
        ControlCenterActions.startCustomCountdown(minutes: minutes)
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

// MARK: - 自定义分钟输入（AppKit，保证控制中心浮层有插入光标）

private struct ControlCenterMinutesField: NSViewRepresentable {
    @Binding var text: String
    var onValidMinutes: (Int) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(string: text)
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .monospacedDigitSystemFont(ofSize: 15, weight: .semibold)
        field.textColor = .white
        field.alignment = .center
        field.delegate = context.coordinator
        field.maximumNumberOfLines = 1
        field.placeholderString = L10n.ControlCenter.customMinutesPlaceholder
        field.setContentHuggingPriority(.required, for: .horizontal)
        field.setContentCompressionResistancePriority(.required, for: .horizontal)
        return field
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        if nsView.currentEditor() == nil, nsView.stringValue != text {
            nsView.stringValue = text
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: ControlCenterMinutesField

        init(_ parent: ControlCenterMinutesField) {
            self.parent = parent
        }

        func controlTextDidBeginEditing(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            IslandInteractionFocus.prepare(window: field.window, reason: "controlCenterCustomMinutes")
            AppLog.debug("ControlCenter", "自定义分钟开始编辑")
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            let digits = String(field.stringValue.filter(\.isNumber).prefix(3))
            if field.stringValue != digits {
                field.stringValue = digits
            }
            parent.text = digits
            if let value = Int(digits), value >= 1 {
                parent.onValidMinutes(min(value, 180))
            }
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)) {
                guard let minutes = Int(parent.text), minutes >= 1 else { return true }
                ControlCenterActions.startCustomCountdown(minutes: min(minutes, 180))
                return true
            }
            return false
        }
    }
}
