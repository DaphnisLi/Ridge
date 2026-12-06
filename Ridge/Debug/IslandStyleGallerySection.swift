#if DEBUG
import SwiftUI

/// 岛测试台各组件卡内嵌的样式样张（与调试按钮同卡）。
/// 点击样张经 `IslandTestHarness` 投真岛。仅 DEBUG。
enum IslandTestLabGalleryComponent: String, CaseIterable {
    case meeting, ai, move, ram, process, peripheral, macBattery
    case systemFocus, download, capture, media, focus, worldStocks, deck
}

struct IslandTestLabGallerySamples: View {
    let component: IslandTestLabGalleryComponent
    private var harness: IslandTestHarness { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.TestLab.galleryTapHint)
                .font(SettingsChrome.Font.footnote)
                .foregroundStyle(SettingsChrome.primary)
            samples
        }
    }

    @ViewBuilder
    private var samples: some View {
        switch component {
        case .meeting: tipMeetingRows
        case .ai: tipAIRows
        case .move: tipMoveRows
        case .ram: tipRAMRows
        case .process: tipProcessRows
        case .peripheral: tipPeripheralRows
        case .macBattery: tipMacBatteryRows
        case .systemFocus: tipSystemFocusRows
        case .download: tipDownloadCompleteRows
        case .capture: tipCaptureRows
        case .media: liveMediaRows
        case .focus: liveFocusRows
        case .worldStocks: liveWorldAndStocks
        case .deck: deckRows
        }
    }

    // MARK: - Tips（每态整岛 + 半岛并排；半岛只画自身半翼）

    private var tipMeetingRows: some View {
        // 半岛五员之一：整岛 | 半岛半翼；点半岛样张投「会议+音乐」真半岛。
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            ForEach(MeetingLeadUrgency.allCases) { urgency in
                tipCell(
                    label: pairedLabel(urgency.stageTitle, half: false),
                    onTap: { harness.presentMeetingTip(urgency: urgency) }
                ) {
                    MeetingIslandCardView.previewSample(urgency: urgency, compact: true)
                        .padding(.horizontal, IslandChrome.contentHorizontal)
                        .padding(.bottom, IslandChrome.compactTipBottom)
                }
                flushCell(
                    label: pairedLabel(urgency.stageTitle, half: true),
                    onTap: { harness.presentPeninsulaMeetingWithMedia(urgency: urgency) }
                ) {
                    MeetingIslandCardView.previewSample(
                        urgency: urgency,
                        compact: true,
                        flushSide: .leading
                    )
                }
            }
        }
    }

    private var tipPeripheralRows: some View {
        // 外设非半岛五员：仅整岛，不画假半岛半翼。
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            tipCell(
                label: L10n.PeripheralTip.connectBadge,
                onTap: { harness.presentPeripheralTip(style: .connect) }
            ) {
                PeripheralBatteryNoticeCard.previewSample(style: .connect, compact: true)
            }
            tipCell(
                label: L10n.TestLab.galleryPeripheralFull,
                onTap: { harness.presentPeripheralTip(style: .full) }
            ) {
                PeripheralBatteryNoticeCard.previewSample(style: .full, compact: true)
            }
            tipCell(
                label: L10n.TestLab.galleryPeripheralLow,
                onTap: { harness.presentPeripheralTip(style: .low) }
            ) {
                PeripheralBatteryNoticeCard.previewSample(style: .low, compact: true)
            }
        }
    }

    private var tipMacBatteryRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            tipCell(
                label: L10n.TestLab.galleryMacBatteryCharging,
                onTap: { harness.presentMacBatteryTip(kind: .charging) }
            ) {
                MacBatteryNoticeCard.previewSample(kind: .charging, compact: true)
            }
            tipCell(
                label: L10n.TestLab.galleryMacBatteryFull,
                onTap: { harness.presentMacBatteryTip(kind: .full) }
            ) {
                MacBatteryNoticeCard.previewSample(kind: .full, compact: true)
            }
            tipCell(
                label: L10n.TestLab.galleryMacBatteryLow,
                onTap: { harness.presentMacBatteryTip(kind: .low) }
            ) {
                MacBatteryNoticeCard.previewSample(kind: .low, compact: true)
            }
            tipCell(
                label: L10n.TestLab.galleryMacBatteryUnplug,
                onTap: { harness.presentMacBatteryTip(kind: .unplugged) }
            ) {
                MacBatteryNoticeCard.previewSample(kind: .unplugged, compact: true)
            }
        }
    }

    private var tipSystemFocusRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            tipCell(
                label: L10n.TestLab.gallerySystemFocusOn,
                onTap: { harness.presentSystemFocusTip(kind: .on) }
            ) {
                SystemFocusNoticeCard.previewSample(preview: .onOpened, compact: true)
            }
            tipCell(
                label: L10n.TestLab.gallerySystemFocusOff,
                onTap: { harness.presentSystemFocusTip(kind: .off) }
            ) {
                SystemFocusNoticeCard.previewSample(preview: .off, compact: true)
            }
        }
    }

    private var tipDownloadCompleteRows: some View {
        // 半岛五员之一：整岛 | 半岛；点半岛投「下载+计时」。
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            tipCell(
                label: pairedLabel(L10n.TestLab.galleryDownloadDownloading, half: false),
                onTap: { harness.presentDownloadDownloadingSample() }
            ) {
                DownloadCompactStandbyView.previewSample(
                    fileName: "Docker.raw",
                    phase: .downloading,
                    speedBytesPerSecond: 41_000_000,
                    progressFraction: 0.82
                )
            }
            flushCell(
                label: pairedLabel(L10n.TestLab.galleryDownloadDownloading, half: true),
                onTap: { harness.presentPeninsulaDownloadWithFocus() }
            ) {
                DownloadCompactStandbyView.previewSample(
                    fileName: "Docker.raw",
                    phase: .downloading,
                    speedBytesPerSecond: 41_000_000,
                    progressFraction: 0.82,
                    flushSide: .leading
                )
            }
            tipCell(
                label: pairedLabel(L10n.TestLab.galleryDownloadComplete, half: false),
                onTap: { harness.presentDownloadCompleteSample() }
            ) {
                DownloadCompactStandbyView.previewSample(
                    fileName: "Docker.raw",
                    phase: .completed
                )
            }
            flushCell(
                label: pairedLabel(L10n.TestLab.galleryDownloadComplete, half: true),
                onTap: { harness.presentPeninsulaDownloadWithFocus() }
            ) {
                DownloadCompactStandbyView.previewSample(
                    fileName: "Docker.raw",
                    phase: .completed,
                    flushSide: .leading
                )
            }
        }
    }

    private var tipAIRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            ForEach([AIUsageStage.abundant, .warning, .critical], id: \.rawValue) { stage in
                tipCell(
                    label: stage.label,
                    onTap: { harness.presentAITip(stage: stage) }
                ) {
                    AIUsageIslandCardView.previewSample(stage: stage, compact: true)
                        .padding(.horizontal, IslandChrome.contentHorizontal)
                        .padding(.bottom, IslandChrome.compactTipBottom)
                }
            }
        }
    }

    private var tipProcessRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            tipCell(
                label: L10n.TestLab.galleryProcessOK,
                onTap: { harness.presentProcessEndedTip(outcome: .succeeded) }
            ) {
                ProcessEndedNoticeCard.previewSample(outcome: .succeeded)
            }
            tipCell(
                label: L10n.TestLab.galleryProcessFail,
                onTap: { harness.presentProcessEndedTip(outcome: .failed(code: 1)) }
            ) {
                ProcessEndedNoticeCard.previewSample(outcome: .failed(code: 1))
            }
            tipCell(
                label: L10n.TestLab.galleryProcessSignal,
                onTap: { harness.presentProcessEndedTip(outcome: .signaled(signal: 15)) }
            ) {
                ProcessEndedNoticeCard.previewSample(outcome: .signaled(signal: 15))
            }
        }
    }

    private var tipMoveRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 1) {
            tipCell(
                label: L10n.TestLab.galleryMove,
                onTap: { harness.presentMoveReminderTip() }
            ) {
                MoveReminderNoticeCard.previewSample(
                    activeMinutes: MoveReminderSettings.shared.activeTriggerMinutes,
                    restMinutes: MoveReminderSettings.shared.suggestedRestMinutes,
                    compact: true
                )
                .padding(.horizontal, IslandChrome.contentHorizontal)
                .padding(.bottom, IslandChrome.compactTipBottom)
            }
        }
    }

    private var tipRAMRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 1) {
            tipCell(
                label: L10n.TestLab.galleryRAM,
                onTap: { harness.presentRAMTip() }
            ) {
                RAMPressureNoticeCard.previewSample()
            }
        }
    }

    private var tipCaptureRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            tipCell(
                label: L10n.TestLab.galleryColorPick,
                onTap: { harness.presentColorPickTip() }
            ) {
                ColorPickTipIslandView(compact: true)
                    .padding(.horizontal, IslandChrome.contentHorizontal)
                    .padding(.bottom, IslandChrome.compactTipBottom)
            }
            tipCell(
                label: L10n.TestLab.galleryOCR,
                onTap: { harness.presentOCRTip() }
            ) {
                OCRSelectTipIslandView(compact: true)
                    .padding(.horizontal, IslandChrome.contentHorizontal)
                    .padding(.bottom, IslandChrome.compactTipBottom)
            }
            tipCell(
                label: L10n.TestLab.galleryCopied,
                hugs: true,
                outline: .circle,
                stageMinHeight: 72,
                onTap: { harness.presentCopiedTip() }
            ) {
                ClipboardCopiedIslandView(compact: true, animationToken: "gallery.copied")
                    .frame(
                        width: IslandChrome.notchRightOrbDiameter,
                        height: IslandChrome.notchRightOrbDiameter
                    )
            }
            // 半岛五员：右圆岛；点按投「音乐+已复制」真半岛。
            tipCell(
                label: L10n.TestLab.galleryCopiedPeninsula,
                hugs: true,
                outline: .circle,
                stageMinHeight: 72,
                onTap: { harness.presentPeninsulaMediaWithCopied() }
            ) {
                ClipboardCopiedIslandView(compact: true, animationToken: "gallery.copied.peninsula")
                    .frame(
                        width: IslandChrome.notchRightOrbDiameter,
                        height: IslandChrome.notchRightOrbDiameter
                    )
            }
        }
    }

    // MARK: - Live

    private var liveMediaRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            // 待命整岛：与库卡同款 meetingMatchedCompactChrome。
            tipCell(
                label: L10n.TestLab.galleryMediaStandby,
                stageMinHeight: SettingsIslandPreviewWidth.tipStageMinHeight,
                onTap: { harness.presentMediaStandby() }
            ) {
                WidgetSamplePreview.meetingMatchedCompactChrome {
                    MediaCompactStandbyView.previewSample(animatedEqualizer: false)
                }
            }
            // 半岛半翼：点按投「音乐+计时」。
            flushCell(
                label: L10n.TestLab.galleryMediaPeninsula,
                onTap: { harness.comboMediaPlusFocus() }
            ) {
                MediaCompactStandbyView(
                    title: L10n.Media.previewSampleTitle,
                    artwork: MediaIslandCardView.previewArtwork,
                    elapsedText: L10n.Media.previewStandbyBadge,
                    isPlaying: true,
                    animatedEqualizer: false,
                    flushSide: .leading
                )
            }
            panelCell(
                label: L10n.TestLab.galleryMediaExpanded,
                maxWidth: SettingsIslandPreviewWidth.expanded,
                hugs: false,
                onTap: { harness.presentMediaExpanded() }
            ) {
                MediaIslandCardView.previewSample(animatedEqualizer: false)
                    .padding(.horizontal, MediaPreviewChrome.expandedHorizontal)
                    .padding(.top, MediaPreviewChrome.expandedTop)
                    .padding(.bottom, MediaPreviewChrome.expandedBottom)
            }
        }
    }

    private var liveFocusRows: some View {
        // 倒计时 / 正计时分开展示；待命另附半岛半翼。
        VStack(alignment: .leading, spacing: 12) {
            galleryRow(title: L10n.TestLab.focusCountdownSection, columns: 2) {
                ForEach(countdownPreviewTabs) { tab in
                    focusPreviewCell(tab)
                }
                flushCell(
                    label: L10n.TestLab.galleryFocusPeninsula,
                    onTap: { harness.comboMediaPlusFocus() }
                ) {
                    FocusTimerStandbyView(
                        snapshot: .runningStandbyPreview,
                        flushSide: .trailing,
                        extendStepMinutes: 5
                    )
                }
            }
            galleryRow(title: L10n.TestLab.focusCountUpSection, columns: 2) {
                ForEach(countUpPreviewTabs) { tab in
                    focusPreviewCell(tab)
                }
            }
        }
    }

    private var countdownPreviewTabs: [FocusTimerPreviewTab] {
        [.picking, .standby, .overtime, .completed]
    }

    private var countUpPreviewTabs: [FocusTimerPreviewTab] {
        [.countUp]
    }

    @ViewBuilder
    private func focusPreviewCell(_ tab: FocusTimerPreviewTab) -> some View {
        panelCell(
            label: focusTabTitle(tab),
            maxWidth: tab.isCompact
                ? SettingsIslandPreviewWidth.standby
                : SettingsIslandPreviewWidth.expanded,
            hugs: false,
            onTap: { harness.focusApplyPreviewTab(tab) }
        ) {
            FocusTimerIslandCardView.previewSample(phase: tab.phase, compact: tab.isCompact)
                .padding(
                    .horizontal,
                    tab.isCompact ? 8 : IslandChrome.contentHorizontal
                )
                .padding(
                    .vertical,
                    tab.isCompact ? 6 : IslandChrome.contentBottom
                )
        }
    }

    private var liveWorldAndStocks: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            panelCell(
                label: L10n.TestLab.galleryWorldClock,
                maxWidth: 420,
                hugs: false,
                onTap: {
                    harness.openPanelWidget(
                        id: WorldClockWidget.manifest.id,
                        title: L10n.TestLab.galleryWorldClock
                    )
                }
            ) {
                WorldClockIslandView.previewSample()
                    .padding(.horizontal, IslandChrome.contentHorizontal)
                    .padding(.vertical, 10)
            }
            panelCell(
                label: L10n.TestLab.galleryStocks,
                hugs: true,
                onTap: {
                    harness.openPanelWidget(
                        id: StockWidget.manifest.id,
                        title: L10n.TestLab.galleryStocks
                    )
                }
            ) {
                StockIslandView.previewSample(compact: true)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)
            }
        }
    }

    // MARK: - Control deck

    private var deckRows: some View {
        galleryRow(title: L10n.TestLab.sectionStates, columns: 2) {
            panelCell(
                label: L10n.TestLab.galleryDeckBattery,
                maxWidth: NotchGeometry.controlDeckPreferredWidth,
                hugs: false,
                contentProvidesOpaqueShell: true,
                onTap: { harness.openControlDeck(pane: .battery) }
            ) {
                WidgetSamplePreview.content(for: "system.controlDeck.battery", compact: false)
            }
            panelCell(
                label: L10n.TestLab.galleryDeckVolume,
                maxWidth: NotchGeometry.controlDeckPreferredWidth,
                hugs: false,
                onTap: { harness.openControlDeck(pane: .volume) }
            ) {
                WidgetSamplePreview.content(for: "system.controlDeck.volume", compact: false)
            }
            panelCell(
                label: L10n.TestLab.galleryDeckProjects,
                maxWidth: NotchGeometry.controlDeckPreferredWidth,
                hugs: false,
                onTap: { harness.openControlDeck(pane: .projects) }
            ) {
                WidgetSamplePreview.content(for: "system.controlDeck.projects", compact: false)
            }
            panelCell(
                label: L10n.TestLab.galleryDeckShelf,
                maxWidth: NotchGeometry.controlDeckPreferredWidth,
                hugs: false,
                onTap: { harness.openControlDeck(pane: .shelf) }
            ) {
                WidgetSamplePreview.content(for: "system.controlDeck.shelf", compact: false)
            }
        }
    }

    // MARK: - Layout helpers

    private func galleryRow<Content: View>(
        title: String,
        columns: Int = 3,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(SettingsChrome.Font.label)
                .foregroundStyle(SettingsChrome.onSurfaceVariant)
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(), spacing: 10),
                    count: columns
                ),
                alignment: .leading,
                spacing: 10
            ) {
                content()
            }
        }
    }

    private func tipCell<Content: View>(
        label: String,
        hugs: Bool = true,
        outline: IslandOutlineStyle = .panel,
        stageMinHeight: CGFloat = 72,
        onTap: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        galleryCell(label: label, stageMinHeight: stageMinHeight, onTap: onTap) {
            WidgetIslandPreviewShell(
                compact: true,
                outlineStyle: outline,
                hugsContent: hugs
            ) {
                content()
            }
            .fixedSize(horizontal: true, vertical: true)
        }
    }

    /// 半岛样张：卡片自带 flush 黑胶囊，不再套满岛预览壳，也不画并排另一侧。
    private func flushCell<Content: View>(
        label: String,
        onTap: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        galleryCell(label: label, stageMinHeight: 56, onTap: onTap) {
            content()
                .fixedSize(horizontal: true, vertical: true)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private func panelCell<Content: View>(
        label: String,
        maxWidth: CGFloat? = nil,
        hugs: Bool = true,
        contentProvidesOpaqueShell: Bool = false,
        onTap: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        galleryCell(label: label, stageMinHeight: 120, onTap: onTap) {
            WidgetIslandPreviewShell(
                compact: false,
                hugsContent: hugs,
                contentProvidesOpaqueShell: contentProvidesOpaqueShell
            ) {
                content()
            }
            .frame(maxWidth: maxWidth)
        }
    }

    @ViewBuilder
    private func galleryCell<Content: View>(
        label: String,
        stageMinHeight: CGFloat,
        onTap: (() -> Void)?,
        @ViewBuilder island: @escaping () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(SettingsChrome.Font.footnote)
                .foregroundStyle(SettingsChrome.onSurfaceVariant)
                .lineLimit(1)
            if let onTap {
                Button(action: onTap) {
                    island()
                        .frame(maxWidth: .infinity, minHeight: stageMinHeight, alignment: .top)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 8)
                        .background(
                            RoundedRectangle(cornerRadius: SettingsChrome.Radius.card, style: .continuous)
                                .fill(SettingsChrome.surfaceContainer)
                        )
                        .contentShape(Rectangle())
                        .allowsHitTesting(false)
                }
                .buttonStyle(.plain)
                .help(L10n.TestLab.galleryTapHint)
            } else {
                island()
                    .frame(maxWidth: .infinity, minHeight: stageMinHeight, alignment: .top)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 8)
                    .background(
                        RoundedRectangle(cornerRadius: SettingsChrome.Radius.card, style: .continuous)
                            .fill(SettingsChrome.surfaceContainer)
                    )
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func focusTabTitle(_ tab: FocusTimerPreviewTab) -> String {
        switch tab {
        case .standby: return L10n.FocusTimer.phaseStandby
        case .picking: return L10n.FocusTimer.phasePicking
        case .overtime: return L10n.FocusTimer.phaseOvertime
        case .countUp: return L10n.FocusTimer.phaseCountUp
        case .completed: return L10n.FocusTimer.phaseCompleted
        }
    }

    /// 同态整岛 / 半岛标签：`从容 · 整岛` / `从容 · 半岛`。
    private func pairedLabel(_ base: String, half: Bool) -> String {
        half ? L10n.TestLab.galleryLabelHalf(base) : L10n.TestLab.galleryLabelFull(base)
    }
}
#endif
