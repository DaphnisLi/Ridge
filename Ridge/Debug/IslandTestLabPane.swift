#if DEBUG
import SwiftUI

/// 设置侧栏「岛测试台」：仅 DEBUG 编译；Release 无入口。
/// 工具按组件分卡：每卡覆盖该组件全部可上岛状态。
struct IslandTestLabPane: View {
    @ObservedObject private var labSettings = IslandTestLabSettings.shared
    @ObservedObject private var harness = IslandTestHarness.shared
    @ObservedObject private var focus = FocusTimerSession.shared
    @ObservedObject private var meeting = MeetingCalendarService.shared

    private var cardPad: CGFloat { SettingsChrome.Spacing.cardPadding }
    private var cardGap: CGFloat { SettingsChrome.Spacing.cardInner }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SettingsChrome.Spacing.stack) {
                header

                tipDurationCard
                clearAllCard

                meetingCard
                aiCard
                moveCard
                ramCard
                processCard
                peripheralCard
                macBatteryCard
                networkLinkCard
                systemFocusCard
                downloadCompleteCard
                captureCard
                mediaCard
                focusCard
                worldStocksCard
                controlDeckCard
                comboCard

                if !harness.statusMessage.isEmpty {
                    statusBanner
                }
            }
            .padding(.horizontal, SettingsChrome.Spacing.pageHorizontal)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(SettingsChrome.pageBackground)
        .onAppear {
            guard MenuBarController.shared?.settingsWindow != nil else { return }
            // 与其它非小组件库设置页相同：收起会话、非设计 sticky，tip 走正式展开路径。
            IslandController.shared?.beginSettingsSessionCollapsed(designSticky: false)
            AppLog.info("TestLab", "测试台页已显示")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.TestLab.pageTitle)
                .font(SettingsChrome.Font.pageTitle)
                .foregroundStyle(SettingsChrome.onSurface)
            Text(L10n.TestLab.pageSubtitle)
                .font(SettingsChrome.Font.body)
                .foregroundStyle(SettingsChrome.onSurfaceVariant)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 4)
    }

    private var statusBanner: some View {
        SettingsCard {
            Text(harness.statusMessage)
                .font(SettingsChrome.Font.caption)
                .foregroundStyle(SettingsChrome.onSurface)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(cardPad)
        }
    }

    // MARK: Tip duration（全局）

    private var tipDurationCard: some View {
        labCard(title: L10n.TestLab.tipDurationTitle, symbol: "timer", subtitle: L10n.TestLab.tipDurationSubtitle) {
            SettingsSwitchRow(
                title: L10n.TestLab.tipOverrideSwitch,
                subtitle: L10n.TestLab.tipOverrideHint,
                isOn: $labSettings.tipOverrideEnabled
            )
            .padding(.horizontal, -cardPad)

            if labSettings.tipOverrideEnabled {
                SettingsSliderRow(
                    title: L10n.TestLab.tipSecondsLabel,
                    valueText: String(format: "%.1fs", labSettings.tipSeconds),
                    value: $labSettings.tipSeconds,
                    range: 0.5...30,
                    step: 0.5,
                    leading: "0.5s",
                    trailing: "30s"
                )
            }

            labButton(L10n.TestLab.tipReset) {
                labSettings.resetTipDuration()
            }
        }
    }

    private var clearAllCard: some View {
        labCard(
            title: L10n.TestLab.clearAllTitle,
            symbol: "trash",
            subtitle: L10n.TestLab.clearAllSubtitle
        ) {
            labButton(L10n.TestLab.clearAllAction, role: .destructive) {
                harness.clearAllTestData()
            }
        }
    }

    // MARK: Meeting

    private var meetingCard: some View {
        labCard(title: L10n.TestLab.meetingTitle, symbol: "calendar", subtitle: L10n.TestLab.meetingSubtitle) {
            if meeting.authStatus != .authorized {
                SettingsPermissionCard(
                    status: meeting.authStatus == .notDetermined ? .request : .openSettings,
                    symbol: "calendar",
                    title: L10n.TestLab.meetingNeedAuth,
                    subtitle: L10n.TestLab.meetingAuthHint,
                    action: {
                        Task { _ = await MeetingCalendarService.shared.requestAccess() }
                    }
                )
            }

            IslandTestLabGallerySamples(component: .meeting)

            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid(
                MeetingLeadUrgency.allCases.map { urgency in
                    (urgency.stageTitle, { harness.presentMeetingTip(urgency: urgency) })
                } + [
                    (L10n.TestLab.comboMeetingMedia, {
                        harness.presentPeninsulaMeetingWithMedia()
                    })
                ]
            )
        }
    }

    // MARK: AI

    private var aiCard: some View {
        labCard(title: L10n.TestLab.aiTitle, symbol: "sparkles", subtitle: L10n.TestLab.aiSubtitle) {
            IslandTestLabGallerySamples(component: .ai)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.AIUsage.stageAbundant, { harness.presentAITip(stage: .abundant) }),
                (L10n.AIUsage.stageWarning, { harness.presentAITip(stage: .warning) }),
                (L10n.AIUsage.stageCritical, { harness.presentAITip(stage: .critical) })
            ])
        }
    }

    // MARK: Move

    private var moveCard: some View {
        labCard(title: L10n.TestLab.moveTitle, symbol: "figure.stand", subtitle: L10n.TestLab.moveSubtitle) {
            IslandTestLabGallerySamples(component: .move)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonRow([
                (L10n.TestLab.tipMove, { harness.presentMoveReminderTip() })
            ])
        }
    }

    // MARK: RAM

    private var ramCard: some View {
        labCard(title: L10n.TestLab.ramTitle, symbol: "memorychip", subtitle: L10n.TestLab.ramSubtitle) {
            IslandTestLabGallerySamples(component: .ram)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonRow([
                (L10n.TestLab.tipRAM, { harness.presentRAMTip() })
            ])
        }
    }

    // MARK: Process

    private var processCard: some View {
        labCard(title: L10n.TestLab.processTitle, symbol: "terminal", subtitle: L10n.TestLab.processSubtitle) {
            if let pid = harness.lastLaunchedPID {
                Text(L10n.TestLab.processLastPID(Int(pid)))
                    .font(SettingsChrome.Font.monoCaption)
                    .foregroundStyle(SettingsChrome.onSurfaceVariant)
            }
            IslandTestLabGallerySamples(component: .process)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.TestLab.galleryProcessOK, {
                    harness.presentProcessEndedTip(outcome: .succeeded)
                }),
                (L10n.TestLab.galleryProcessFail, {
                    harness.presentProcessEndedTip(outcome: .failed(code: 1))
                }),
                (L10n.TestLab.galleryProcessSignal, {
                    harness.presentProcessEndedTip(outcome: .signaled(signal: 15))
                })
            ])
            sectionLabel(L10n.TestLab.sectionTools)
            buttonGrid([
                (L10n.TestLab.processLaunchSleep, { harness.launchSleepAndWatch(seconds: 12) }),
                (L10n.TestLab.processLaunchDocker, { harness.launchDockerAndWatch(seconds: 15) })
            ])
        }
    }

    // MARK: Peripheral

    private var peripheralCard: some View {
        labCard(title: L10n.TestLab.peripheralTitle, symbol: "battery.100", subtitle: L10n.TestLab.peripheralSubtitle) {
            IslandTestLabGallerySamples(component: .peripheral)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.PeripheralTip.connectBadge, { harness.presentPeripheralTip(style: .connect) }),
                (L10n.TestLab.galleryPeripheralFull, { harness.presentPeripheralTip(style: .full) }),
                (L10n.TestLab.galleryPeripheralLow, { harness.presentPeripheralTip(style: .low) })
            ])
            sectionLabel(L10n.TestLab.sectionTools)
            buttonGrid([
                (L10n.TestLab.peripheralInjectMouse, {
                    harness.injectPeripheralDevice(kind: .mouse, percent: 12, isLow: true)
                }),
                (L10n.TestLab.peripheralInjectHeadphones, {
                    harness.injectPeripheralDevice(kind: .headphones, percent: 86, isLow: false)
                }),
                (L10n.TestLab.peripheralInjectKeyboard, {
                    harness.injectPeripheralDevice(kind: .keyboard, percent: 100, isLow: false)
                }),
                (L10n.TestLab.peripheralClear, { harness.clearPeripheralInjects() })
            ])
        }
    }

    // MARK: Mac battery

    private var macBatteryCard: some View {
        labCard(
            title: L10n.TestLab.macBatteryTitle,
            symbol: "laptopcomputer",
            subtitle: L10n.TestLab.macBatterySubtitle
        ) {
            IslandTestLabGallerySamples(component: .macBattery)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.TestLab.macBatteryTipCharging, {
                    harness.presentMacBatteryTip(kind: .charging)
                }),
                (L10n.TestLab.macBatteryTipFull, {
                    harness.presentMacBatteryTip(kind: .full)
                }),
                (L10n.TestLab.macBatteryTipLow, {
                    harness.presentMacBatteryTip(kind: .low)
                }),
                (L10n.TestLab.macBatteryTipUnplug, {
                    harness.presentMacBatteryTip(kind: .unplugged)
                })
            ])
        }
    }

    // MARK: Network / VPN

    private var networkLinkCard: some View {
        labCard(
            title: L10n.TestLab.networkLinkTitle,
            symbol: "wifi",
            subtitle: L10n.TestLab.networkLinkSubtitle
        ) {
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.TestLab.networkLinkTipWifiOn, {
                    harness.presentNetworkLinkTip(kind: .wifiConnected)
                }),
                (L10n.TestLab.networkLinkTipWiredOn, {
                    harness.presentNetworkLinkTip(kind: .wiredConnected)
                }),
                (L10n.TestLab.networkLinkTipVPNOn, {
                    harness.presentNetworkLinkTip(kind: .vpnConnected)
                }),
                (L10n.TestLab.networkLinkTipWifiOff, {
                    harness.presentNetworkLinkTip(kind: .wifiDisconnected)
                }),
                (L10n.TestLab.networkLinkTipVPNOff, {
                    harness.presentNetworkLinkTip(kind: .vpnDisconnected)
                })
            ])
        }
    }

    // MARK: System Focus

    private var systemFocusCard: some View {
        labCard(
            title: L10n.TestLab.systemFocusTitle,
            symbol: "moon.fill",
            subtitle: L10n.TestLab.systemFocusSubtitle
        ) {
            IslandTestLabGallerySamples(component: .systemFocus)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.TestLab.systemFocusTipOn, {
                    harness.presentSystemFocusTip(kind: .on)
                }),
                (L10n.TestLab.systemFocusTipOff, {
                    harness.presentSystemFocusTip(kind: .off)
                })
            ])
        }
    }

    // MARK: Download complete

    private var downloadCompleteCard: some View {
        labCard(
            title: L10n.TestLab.downloadCompleteTitle,
            symbol: "arrow.down.circle.fill",
            subtitle: L10n.TestLab.downloadCompleteSubtitle
        ) {
            IslandTestLabGallerySamples(component: .download)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.TestLab.downloadCompletePresentDownloading, {
                    harness.presentDownloadDownloadingSample()
                }),
                (L10n.TestLab.downloadCompletePresent, {
                    harness.presentDownloadCompleteSample()
                }),
                (L10n.TestLab.comboDownloadFocus, {
                    harness.presentPeninsulaDownloadWithFocus()
                })
            ])
            sectionLabel(L10n.TestLab.sectionTools)
            buttonGrid([
                (L10n.TestLab.downloadCompleteForceComplete, {
                    harness.presentDownloadForceCompleteSample()
                }),
                (L10n.TestLab.downloadCompleteClear, {
                    harness.clearDownloadCompleteSample()
                })
            ])
        }
    }

    // MARK: Capture（取色 / OCR / 已复制）

    private var captureCard: some View {
        labCard(title: L10n.TestLab.captureTitle, symbol: "eyedropper", subtitle: L10n.TestLab.captureSubtitle) {
            IslandTestLabGallerySamples(component: .capture)
            sectionLabel(L10n.TestLab.sectionTools)
            buttonGrid([
                (L10n.TestLab.galleryCopied, { harness.presentCopiedTip() }),
                (L10n.TestLab.comboMediaCopied, {
                    harness.presentPeninsulaMediaWithCopied()
                }),
                (L10n.TestLab.galleryColorPick, { harness.presentColorPickTip() }),
                (L10n.TestLab.galleryOCR, { harness.presentOCRTip() }),
                (L10n.TestLab.tipDismissManual, { harness.dismissManualTips() })
            ])
        }
    }

    // MARK: Media

    private var mediaCard: some View {
        labCard(title: L10n.TestLab.mediaTitle, symbol: "music.note", subtitle: L10n.TestLab.mediaSubtitle) {
            IslandTestLabGallerySamples(component: .media)
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.TestLab.galleryMediaStandby, { harness.presentMediaStandby() }),
                (L10n.TestLab.galleryMediaExpanded, { harness.presentMediaExpanded() }),
                (L10n.TestLab.comboMediaFocus, { harness.comboMediaPlusFocus() }),
                (L10n.TestLab.comboMeetingMedia, {
                    harness.presentPeninsulaMeetingWithMedia()
                })
            ])
            sectionLabel(L10n.TestLab.sectionTools)
            buttonGrid([
                (L10n.TestLab.mediaFakeOn, { harness.setFakeMediaPlaying(true) }),
                (L10n.TestLab.mediaFakeOff, { harness.setFakeMediaPlaying(false) })
            ])
        }
    }

    // MARK: Focus

    private var focusCard: some View {
        labCard(title: L10n.TestLab.focusTitle, symbol: "timer.circle", subtitle: L10n.TestLab.focusSubtitle) {
            Text(focusPhaseLine)
                .font(SettingsChrome.Font.monoCaption)
                .foregroundStyle(SettingsChrome.onSurfaceVariant)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: SettingsChrome.Radius.chip, style: .continuous)
                        .fill(SettingsChrome.surfaceContainerLow)
                )

            IslandTestLabGallerySamples(component: .focus)

            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.TestLab.comboMediaFocus, { harness.comboMediaPlusFocus() }),
                (L10n.TestLab.comboDownloadFocus, {
                    harness.presentPeninsulaDownloadWithFocus()
                })
            ])

            // 共用选时入口（倒计时 / 正计时都从这里起钟）。
            sectionLabel(L10n.TestLab.focusSharedSection)
            buttonGrid([
                (L10n.FocusTimer.phasePicking, {
                    harness.focusApplyPreviewTab(.picking)
                })
            ])

            // 倒计时：态与加时/快进工具独立，勿与正计时混用。
            sectionLabel(L10n.TestLab.focusCountdownSection)
            buttonGrid([
                (L10n.FocusTimer.phaseStandby, {
                    harness.focusApplyPreviewTab(.standby)
                }),
                (L10n.FocusTimer.phaseOvertime, {
                    harness.focusApplyPreviewTab(.overtime)
                }),
                (L10n.FocusTimer.phaseCompleted, {
                    harness.focusApplyPreviewTab(.completed)
                })
            ])
            sectionLabel(L10n.TestLab.focusCountdownTools)
            buttonGrid([
                (L10n.TestLab.focusAdvance1m, { harness.focusAdvance(byMinutes: 1) }),
                (L10n.TestLab.focusAdvance5m, { harness.focusAdvance(byMinutes: 5) }),
                (L10n.TestLab.focusRemain1m, { harness.focusJumpToRemaining(seconds: 60) }),
                (L10n.TestLab.focusJumpOvertime, { harness.focusJumpIntoOvertime() }),
                (L10n.TestLab.focusJumpEnd, { harness.focusJumpToEnd() })
            ])

            // 正计时：单独态与加分/加时；验收时分秒档用 +1 时。
            sectionLabel(L10n.TestLab.focusCountUpSection)
            buttonGrid([
                (L10n.TestLab.focusCountUpEnterMMSS, {
                    harness.focusEnterCountUp(elapsedSeconds: 90)
                }),
                (L10n.TestLab.focusCountUpEnterHHMMSS, {
                    harness.focusEnterCountUp(elapsedSeconds: 1 * 3600 + 27 * 60 + 32)
                }),
                (L10n.TestLab.focusCountUpEnterZero, {
                    harness.focusEnterCountUp(elapsedSeconds: 0)
                })
            ])
            sectionLabel(L10n.TestLab.focusCountUpTools)
            buttonGrid([
                (L10n.TestLab.focusCountUpAdvance1m, {
                    harness.focusCountUpAdvance(byMinutes: 1)
                }),
                (L10n.TestLab.focusCountUpAdvance5m, {
                    harness.focusCountUpAdvance(byMinutes: 5)
                }),
                (L10n.TestLab.focusCountUpAdvance1h, {
                    harness.focusCountUpAdvance(byHours: 1)
                }),
                (L10n.TestLab.focusCountUpPause, {
                    harness.focusCountUpTogglePause()
                }),
                (L10n.TestLab.focusCountUpFinish, {
                    harness.focusCountUpFinish()
                })
            ])
        }
    }

    private var focusPhaseLine: String {
        let snap = focus.snapshot
        let pause = snap.isPaused ? " · paused" : ""
        return "\(snap.phase.rawValue) · remain \(snap.remainingSeconds)s · elapsed \(snap.elapsedSeconds)s\(pause)"
    }

    // MARK: World clock / Stocks

    private var worldStocksCard: some View {
        labCard(
            title: L10n.TestLab.worldStocksTitle,
            symbol: "globe",
            subtitle: L10n.TestLab.worldStocksSubtitle
        ) {
            IslandTestLabGallerySamples(component: .worldStocks)
            sectionLabel(L10n.TestLab.sectionTools)
            buttonGrid([
                (L10n.TestLab.galleryWorldClock, {
                    harness.openPanelWidget(
                        id: WorldClockWidget.manifest.id,
                        title: L10n.TestLab.galleryWorldClock
                    )
                }),
                (L10n.TestLab.galleryStocks, {
                    harness.openPanelWidget(
                        id: StockWidget.manifest.id,
                        title: L10n.TestLab.galleryStocks
                    )
                })
            ])
        }
    }

    // MARK: Control deck

    private var controlDeckCard: some View {
        labCard(title: L10n.TestLab.deckTitle, symbol: "square.grid.2x2", subtitle: L10n.TestLab.deckSubtitle) {
            IslandTestLabGallerySamples(component: .deck)
            sectionLabel(L10n.TestLab.sectionTools)
            buttonGrid(
                ControlDeckSettings.Pane.allCases.map { pane in
                    (pane.title, { harness.openControlDeck(pane: pane) })
                }
            )
        }
    }

    // MARK: Combos

    private var comboCard: some View {
        labCard(title: L10n.TestLab.comboTitle, symbol: "rectangle.split.2x1", subtitle: L10n.TestLab.comboSubtitle) {
            sectionLabel(L10n.TestLab.sectionStates)
            buttonGrid([
                (L10n.TestLab.comboMeetingMedia, {
                    harness.presentPeninsulaMeetingWithMedia()
                }),
                (L10n.TestLab.comboDownloadFocus, {
                    harness.presentPeninsulaDownloadWithFocus()
                }),
                (L10n.TestLab.comboMediaFocus, { harness.comboMediaPlusFocus() }),
                (L10n.TestLab.comboMediaCopied, {
                    harness.presentPeninsulaMediaWithCopied()
                }),
                (L10n.TestLab.comboMediaFocusC, { harness.comboMediaFocusPlusC() })
            ])
        }
    }

    // MARK: Card chrome

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(SettingsChrome.Font.label)
            .foregroundStyle(SettingsChrome.onSurfaceVariant)
    }

    @ViewBuilder
    private func labCard<Content: View>(
        title: String,
        symbol: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        SettingsCard {
            VStack(alignment: .leading, spacing: cardGap) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(SettingsChrome.primary.opacity(0.12))
                        Image(systemName: symbol)
                            .font(SettingsChrome.Font.iconInline)
                            .foregroundStyle(SettingsChrome.primary)
                    }
                    .frame(width: 28, height: 28)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(SettingsChrome.Font.sectionTitle)
                            .foregroundStyle(SettingsChrome.onSurface)
                        Text(subtitle)
                            .font(SettingsChrome.Font.caption)
                            .foregroundStyle(SettingsChrome.onSurfaceVariant)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                content()
            }
            .padding(cardPad)
        }
    }

    private func labButton(
        _ title: String,
        role: ButtonRole? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(title, role: role, action: action)
            .buttonStyle(.bordered)
            .controlSize(.regular)
    }

    private func buttonRow(
        _ items: [(String, () -> Void)],
        destructiveSecond: Bool = false
    ) -> some View {
        HStack(spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                labButton(
                    item.0,
                    role: destructiveSecond && index == 1 ? .destructive : nil,
                    action: item.1
                )
            }
            Spacer(minLength: 0)
        }
    }

    private func buttonGrid(_ items: [(String, () -> Void)]) -> some View {
        LazyVGrid(
            columns: [
                GridItem(.adaptive(minimum: 148, maximum: 220), spacing: 10, alignment: .leading)
            ],
            alignment: .leading,
            spacing: 10
        ) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                labButton(item.0, action: item.1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
#endif
