import SwiftUI

/// 久坐起身提醒设置：触发 / 离开重置 / 反馈免打扰。
struct MoveReminderWidgetConfigSection: View {
    @ObservedObject private var settings = MoveReminderSettings.shared
    @ObservedObject private var session = MoveReminderSession.shared

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                    activeTriggerCard
                    leaveResetCard
                    feedbackCard
                }
                .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
                .padding(.top, SettingsChrome.Spacing.pageHorizontal)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)

            SettingsRestoreDefaultsFooter {
                settings.restoreDefaults()
            }
        }
        .background(SettingsChrome.pageBackground)
        .onAppear {
            session.start()
            AppLog.info("MoveReminder", "配置页已显示", [
                "active": settings.activeTriggerMinutes,
                "leave": settings.leaveResetMinutes,
                "rest": settings.suggestedRestMinutes
            ])
        }
    }

    // MARK: - Cards

    private var activeTriggerCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.MoveReminder.activeTriggerTitle)
                        .font(SettingsChrome.Font.sectionTitle)
                        .foregroundStyle(SettingsChrome.onSurface)
                    Text(L10n.MoveReminder.activeTriggerSubtitle)
                        .font(SettingsChrome.Font.caption)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)
                }
                SettingsSegmentedControl(
                    items: MoveReminderSettings.activeOptions.map { minutes in
                        SettingsSegmentedControl.Item(
                            id: "active-\(minutes)",
                            title: L10n.MoveReminder.minutes(minutes),
                            selected: settings.activeTriggerMinutes == minutes
                        ) {
                            settings.activeTriggerMinutes = minutes
                        }
                    }
                )
            }
            .padding(SettingsChrome.Spacing.cardPadding)
        }
    }

    private var leaveResetCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.MoveReminder.leaveResetTitle)
                        .font(SettingsChrome.Font.sectionTitle)
                        .foregroundStyle(SettingsChrome.onSurface)
                    Text(L10n.MoveReminder.leaveResetSubtitle)
                        .font(SettingsChrome.Font.caption)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // 与上方「连续活跃」同款分段条：字号、高度一致。
                SettingsSegmentedControl(
                    items: MoveReminderSettings.leaveOptions.map { minutes in
                        SettingsSegmentedControl.Item(
                            id: "leave-\(minutes)",
                            title: L10n.MoveReminder.minutes(minutes),
                            selected: settings.leaveResetMinutes == minutes
                        ) {
                            settings.leaveResetMinutes = minutes
                        }
                    }
                )
            }
            .padding(SettingsChrome.Spacing.cardPadding)
        }
    }

    private var feedbackCard: some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: 0) {
                Text(L10n.MoveReminder.feedbackSection)
                    .font(SettingsChrome.Font.sectionTitle)
                    .foregroundStyle(SettingsChrome.onSurface)
                    .padding(.horizontal, SettingsChrome.Spacing.cardPadding)
                    .padding(.top, SettingsChrome.Spacing.cardPadding)
                    .padding(.bottom, 4)

                SettingsSwitchRow(
                    title: L10n.MoveReminder.hapticTitle,
                    subtitle: L10n.MoveReminder.hapticSubtitle,
                    isOn: $settings.hapticEnabled
                )
                SettingsHairline()
                SettingsSwitchRow(
                    title: L10n.MoveReminder.smartAvoidTitle,
                    subtitle: L10n.MoveReminder.smartAvoidSubtitle,
                    isOn: $settings.smartAvoidEnabled
                )
                .padding(.bottom, 8)
            }
        }
    }
}
