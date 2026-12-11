import AppKit
import Carbon.HIToolbox
import CoreGraphics
import SwiftUI

/// 同页同时只录一行；新开一行 / 失焦会结束上一行录制（未提交则保持原 chord）。
@MainActor
enum HotKeyRecordingFocus {
    static var activeOwner: HotKeyOwnerID?
}

/// 行内录制会话：用 class 承接按键回调；优先 CGEvent HID tap（能看见 ⌃⌘D 等系统保留键）。
/// 凡录不上 → 只闪红录制框，不写原因文案。
@MainActor
final class HotKeyRecorderSession: ObservableObject {
    @Published var isRecording = false
    /// 录不上时闪红；不展示说明文案。
    @Published var rejectFlash = false

    private var monitor: Any?
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var flashTask: Task<Void, Never>?
    private var blurEndTask: Task<Void, Never>?
    private var lastHandledKey: String?
    private var lastHandledAt = Date.distantPast
    private let owner: HotKeyOwnerID
    private var onCommit: ((HotKeyChord) -> Void)?

    init(owner: HotKeyOwnerID) {
        self.owner = owner
    }

    func bindCommit(_ handler: @escaping (HotKeyChord) -> Void) {
        onCommit = handler
    }

    func start() {
        stop(commit: nil, reason: "restart")
        isRecording = true
        HotKeyRecordingFocus.activeOwner = owner
        CaptureHotKeyCoordinator.shared.pauseForSettingsRecording()
        NotificationCenter.default.post(name: .ridgeHotKeyRecordingDidBegin, object: owner)
        AppLog.warn("HotKey", "开始录制快捷键", ["owner": owner.rawValue])
        installKeyCapture()
    }

    func stop(commit: HotKeyChord?, reason: String) {
        blurEndTask?.cancel()
        blurEndTask = nil
        removeKeyCapture()
        let wasRecording = isRecording

        if let commit {
            if HotKeySystemReserved.isReserved(commit)
                || HotKeyOwnerID.conflict(for: commit, excluding: owner) != nil
            {
                isRecording = true
                HotKeyRecordingFocus.activeOwner = owner
                installKeyCapture()
                presentReject(reason: HotKeySystemReserved.isReserved(commit)
                    ? "systemReserved"
                    : "conflict")
                return
            }
            isRecording = false
            if HotKeyRecordingFocus.activeOwner == owner {
                HotKeyRecordingFocus.activeOwner = nil
            }
            onCommit?(commit)
            if wasRecording {
                CaptureHotKeyCoordinator.shared.resumeAfterSettingsRecording()
            }
            AppLog.warn("HotKey", "快捷键已录制", [
                "owner": owner.rawValue,
                "chord": commit.displayString,
                "reason": reason
            ])
            return
        }

        isRecording = false
        if HotKeyRecordingFocus.activeOwner == owner {
            HotKeyRecordingFocus.activeOwner = nil
        }
        if wasRecording, HotKeyRecordingFocus.activeOwner == nil {
            CaptureHotKeyCoordinator.shared.resumeAfterSettingsRecording()
        }
        if wasRecording {
            AppLog.debug("HotKey", "录制结束未提交，保持原快捷键", [
                "owner": owner.rawValue,
                "reason": reason
            ])
        }
    }

    func handleOtherRowBegan() {
        guard isRecording else { return }
        stop(commit: nil, reason: "otherRow")
    }

    /// 指针离开本行：短暂防抖后再结束，避免按键时微移就取消。
    func scheduleBlurEnd() {
        guard isRecording else { return }
        blurEndTask?.cancel()
        blurEndTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard let self, !Task.isCancelled, self.isRecording else { return }
            self.stop(commit: nil, reason: "blur")
        }
    }

    func cancelBlurEnd() {
        blurEndTask?.cancel()
        blurEndTask = nil
    }

    func dispose() {
        flashTask?.cancel()
        blurEndTask?.cancel()
        stop(commit: nil, reason: "disappear")
    }

    /// 本地 monitor / HID tap 共用入口。
    func handleCandidate(_ chord: HotKeyChord, source: String) {
        guard isRecording else { return }
        let identity = "\(chord.keyCode)-\(chord.carbonModifiers)"
        let now = Date()
        if identity == lastHandledKey, now.timeIntervalSince(lastHandledAt) < 0.12 {
            return
        }
        lastHandledKey = identity
        lastHandledAt = now

        AppLog.debug("HotKey", "录制收到按键", [
            "owner": owner.rawValue,
            "chord": chord.displayString,
            "source": source,
            "hasMods": chord.hasModifiers
        ])

        if chord.keyCode == UInt32(kVK_Escape), !chord.hasModifiers {
            stop(commit: nil, reason: "escape")
            AppLog.warn("HotKey", "录制已取消（Esc）", ["owner": owner.rawValue])
            return
        }
        // 凡录不上（系统保留 / 缺修饰键 / 功能冲突）→ 只闪红，不写文案。
        if HotKeySystemReserved.isReserved(chord) {
            presentReject(reason: "systemReserved:\(source)")
            return
        }
        guard chord.hasModifiers else {
            presentReject(reason: "noModifiers")
            return
        }
        if let other = HotKeyOwnerID.conflict(for: chord, excluding: owner) {
            presentReject(reason: "conflict:\(other.rawValue)")
            AppLog.warn("HotKey", "快捷键冲突，未保存", [
                "owner": owner.rawValue,
                "chord": chord.displayString,
                "occupiedBy": other.rawValue
            ])
            return
        }
        stop(commit: chord, reason: "commit:\(source)")
    }

    private func installKeyCapture() {
        removeKeyCapture()
        if installEventTap() {
            AppLog.warn("HotKey", "录制监听：CGEvent HID tap", ["owner": owner.rawValue])
            return
        }
        AppLog.warn("HotKey", "录制监听：回退本地 monitor（系统保留键可能无反馈）", [
            "owner": owner.rawValue,
            "ax": AXIsProcessTrusted()
        ])
        installLocalMonitor()
    }

    private func installLocalMonitor() {
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            guard let next = HotKeyChord.from(nsEvent: event) else { return nil }
            DispatchQueue.main.async {
                self.handleCandidate(next, source: "local")
            }
            return nil
        }
    }

    private func installEventTap() -> Bool {
        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                    return Unmanaged.passUnretained(event)
                }
                guard type == .keyDown else { return Unmanaged.passUnretained(event) }
                let session = Unmanaged<HotKeyRecorderSession>.fromOpaque(refcon).takeUnretainedValue()
                guard let chord = HotKeyChord.from(cgEvent: event) else {
                    return Unmanaged.passUnretained(event)
                }
                let reserved = HotKeySystemReserved.isReserved(chord)
                let swallow = reserved || chord.hasModifiers
                    || (chord.keyCode == UInt32(kVK_Escape) && !chord.hasModifiers)
                DispatchQueue.main.async {
                    session.handleCandidate(chord, source: "hidTap")
                }
                return swallow ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: refcon
        ) else {
            return false
        }
        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        if let source {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    private func removeKeyCapture() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        runLoopSource = nil
        eventTap = nil
    }

    private func presentReject(reason: String) {
        flashRejectChrome()
        NSSound.beep()
        AppLog.warn("HotKey", "录制未接受（闪红）", [
            "owner": owner.rawValue,
            "reason": reason
        ])
    }

    private func flashRejectChrome() {
        flashTask?.cancel()
        rejectFlash = true
        flashTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard let self, !Task.isCancelled else { return }
            self.rejectFlash = false
            try? await Task.sleep(nanoseconds: 120_000_000)
            guard !Task.isCancelled else { return }
            self.rejectFlash = true
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            self.rejectFlash = false
        }
    }
}

/// 设置页快捷键录制行：录不上只闪红，不展示原因文案。
struct SettingsHotKeyRecorder: View {
    @Binding var chord: HotKeyChord
    var owner: HotKeyOwnerID
    var title: String
    var subtitle: String? = nil

    @StateObject private var session: HotKeyRecorderSession

    @ObservedObject private var colorPickSettings = ColorPickSettings.shared
    @ObservedObject private var ocrSelectSettings = OCRSelectSettings.shared
    @ObservedObject private var downloadCompleteSettings = DownloadCompleteSettings.shared
    @ObservedObject private var screenCaptureSettings = ScreenCaptureSettings.shared

    init(
        chord: Binding<HotKeyChord>,
        owner: HotKeyOwnerID,
        title: String,
        subtitle: String? = nil
    ) {
        _chord = chord
        self.owner = owner
        self.title = title
        self.subtitle = subtitle
        _session = StateObject(wrappedValue: HotKeyRecorderSession(owner: owner))
    }

    private var occupiedByOther: HotKeyOwnerID? {
        _ = colorPickSettings.hotKey
        _ = ocrSelectSettings.hotKey
        _ = downloadCompleteSettings.hotKey
        _ = screenCaptureSettings.screenshotHotKey
        _ = screenCaptureSettings.longScreenshotHotKey
        _ = screenCaptureSettings.screenRecordHotKey
        return HotKeyOwnerID.conflict(for: chord, excluding: owner)
    }

    /// 已存组合冲突或正在闪红 → 录制框红色。
    private var showsErrorChrome: Bool {
        session.rejectFlash || occupiedByOther != nil
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(SettingsChrome.Font.rowTitle)
                    .foregroundStyle(SettingsChrome.onSurface)
                if let subtitle {
                    Text(subtitle)
                        .font(SettingsChrome.Font.caption)
                        .foregroundStyle(SettingsChrome.onSurfaceVariant)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                if session.isRecording {
                    session.stop(commit: nil, reason: "toggleOff")
                } else {
                    session.start()
                }
            } label: {
                Text(session.isRecording ? L10n.HotKey.recording : chord.displayString)
                    .font(SettingsChrome.Font.monoValue)
                    .foregroundStyle(buttonForeground)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(buttonFill)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(buttonStroke, lineWidth: session.rejectFlash ? 2 : 1)
                            )
                    )
                    .animation(.easeInOut(duration: 0.1), value: session.rejectFlash)
            }
            .buttonStyle(.plain)
            .help(session.isRecording ? L10n.HotKey.recordingHelp : L10n.HotKey.recordHelp)
        }
        .contentShape(Rectangle())
        .onAppear {
            session.bindCommit { chord = $0 }
        }
        .onHover { hovering in
            if hovering {
                session.cancelBlurEnd()
            } else if session.isRecording {
                session.scheduleBlurEnd()
            }
        }
        .onDisappear {
            session.dispose()
        }
        .onReceive(NotificationCenter.default.publisher(for: .ridgeHotKeyRecordingDidBegin)) { note in
            guard let other = note.object as? HotKeyOwnerID, other != owner else { return }
            session.handleOtherRowBegan()
        }
    }

    private var buttonForeground: Color {
        if showsErrorChrome { return SettingsChrome.error }
        if session.isRecording { return SettingsChrome.primary }
        return SettingsChrome.onSurface
    }

    private var buttonFill: Color {
        if showsErrorChrome { return SettingsChrome.error.opacity(session.rejectFlash ? 0.22 : 0.12) }
        if session.isRecording { return SettingsChrome.primary.opacity(0.12) }
        return SettingsChrome.surfaceContainer
    }

    private var buttonStroke: Color {
        if showsErrorChrome { return SettingsChrome.error.opacity(session.rejectFlash ? 0.9 : 0.55) }
        if session.isRecording { return SettingsChrome.primary.opacity(0.45) }
        return SettingsChrome.cardStroke
    }
}

extension Notification.Name {
    static let ridgeHotKeyRecordingDidBegin = Notification.Name(
        "app.daphnis.Ridge.hotKeyRecordingDidBegin"
    )
}
