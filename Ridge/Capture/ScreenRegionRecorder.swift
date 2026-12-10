import AVFoundation
import AppKit
import CoreMedia
import CoreVideo
import Foundation
import ScreenCaptureKit

/// 指定 AppKit 全局矩形的区域录屏（ScreenCaptureKit + AVAssetWriter）。
/// 成片默认写入「影片 / Ridge」。
@MainActor
final class ScreenRegionRecorder: NSObject {
    enum RecorderError: Error {
        case noDisplay
        case writerFailed(String)
        case streamFailed(String)
        case notRecording
    }

    private let engine = RecordingWriterEngine()
    private var stream: SCStream?
    private(set) var isRecording = false
    private var isStopping = false

    /// 开始录制 `appKitRect`（左下原点全局坐标）。
    func start(appKitRect: CGRect) async throws {
        guard !isRecording else {
            throw RecorderError.streamFailed("alreadyRecording")
        }
        isStopping = false

        let cgRect = ScreenshotWindowHitTest.cgRect(fromAppKit: appKitRect).integral
        guard cgRect.width >= 2, cgRect.height >= 2 else {
            throw RecorderError.streamFailed("rectTooSmall")
        }

        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )
        guard let display = Self.display(containing: cgRect, in: content.displays) else {
            throw RecorderError.noDisplay
        }

        let scale = Self.backingScale(forDisplayID: display.displayID)
        let pixelW = max(2, Int((cgRect.width * scale).rounded(.toNearestOrAwayFromZero)))
        let pixelH = max(2, Int((cgRect.height * scale).rounded(.toNearestOrAwayFromZero)))
        let evenW = pixelW - (pixelW % 2)
        let evenH = pixelH - (pixelH % 2)

        let filter = SCContentFilter(display: display, excludingWindows: [])
        let config = SCStreamConfiguration()
        config.width = evenW
        config.height = evenH
        config.scalesToFit = false
        config.showsCursor = true
        config.queueDepth = 8
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.minimumFrameInterval = CMTime(value: 1, timescale: 30)

        let displayFrame = CGRect(
            x: display.frame.origin.x,
            y: display.frame.origin.y,
            width: CGFloat(display.width),
            height: CGFloat(display.height)
        )
        let local = cgRect.intersection(displayFrame)
        let source = CGRect(
            x: local.origin.x - displayFrame.origin.x,
            y: local.origin.y - displayFrame.origin.y,
            width: local.width,
            height: local.height
        ).integral
        config.sourceRect = source.intersection(
            CGRect(x: 0, y: 0, width: displayFrame.width, height: displayFrame.height)
        )

        let url = try Self.makeOutputURL()
        try engine.prepareWriter(url: url, width: evenW, height: evenH)

        let stream = SCStream(filter: filter, configuration: config, delegate: self)
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: engine.queue)
        self.stream = stream

        try await stream.startCapture()
        isRecording = true
        AppLog.warn("ScreenCapture", "区域录屏已开始", [
            "w": evenW,
            "h": evenH,
            "scale": scale,
            "path": url.lastPathComponent
        ])
    }

    /// 停止并返回成片 URL。
    @discardableResult
    func stop() async throws -> URL {
        guard isRecording, !isStopping else {
            throw RecorderError.notRecording
        }
        isStopping = true
        isRecording = false

        let stream = self.stream
        self.stream = nil
        if let stream {
            try? await stream.stopCapture()
        }

        do {
            let url = try await engine.finishWriting()
            isStopping = false
            AppLog.warn("ScreenCapture", "区域录屏已停止", ["path": url.path])
            return url
        } catch {
            isStopping = false
            throw error
        }
    }

    func cancel() async {
        guard isRecording || engine.hasWriter else { return }
        isStopping = true
        isRecording = false
        let stream = self.stream
        self.stream = nil
        try? await stream?.stopCapture()
        await engine.cancelWriting()
        isStopping = false
        AppLog.warn("ScreenCapture", "区域录屏已取消并删除临时文件")
    }

    private static func display(
        containing rect: CGRect,
        in displays: [SCDisplay]
    ) -> SCDisplay? {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        if let hit = displays.first(where: {
            CGRect(
                x: $0.frame.origin.x,
                y: $0.frame.origin.y,
                width: CGFloat($0.width),
                height: CGFloat($0.height)
            ).contains(center)
        }) {
            return hit
        }
        return displays.max(by: {
            $0.width * $0.height < $1.width * $1.height
        })
    }

    private static func backingScale(forDisplayID id: CGDirectDisplayID) -> CGFloat {
        for screen in NSScreen.screens {
            if let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
               num.uint32Value == id
            {
                return screen.backingScaleFactor
            }
        }
        return NSScreen.main?.backingScaleFactor ?? 2
    }

    static func makeOutputURL() throws -> URL {
        let movies = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = movies.appendingPathComponent("Ridge", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let name = "Ridge Recording \(formatter.string(from: Date())).mov"
        return dir.appendingPathComponent(name, isDirectory: false)
    }

    nonisolated static var recordingsDirectory: URL {
        let movies = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return movies.appendingPathComponent("Ridge", isDirectory: true)
    }
}

extension ScreenRegionRecorder: SCStreamDelegate {
    nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
        AppLog.error("ScreenCapture", "录屏流异常停止", ["error": "\(error)"])
    }
}

extension ScreenRegionRecorder: SCStreamOutput {
    nonisolated func stream(
        _ stream: SCStream,
        didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
        of type: SCStreamOutputType
    ) {
        guard type == .screen else { return }
        engine.append(sampleBuffer)
    }
}

// MARK: - Writer（非 MainActor）

/// AVAssetWriter 状态机：仅在 `queue` 上读写。
final class RecordingWriterEngine: @unchecked Sendable {
    let queue = DispatchQueue(label: "app.daphnis.Ridge.ScreenRegionRecorder.writer")

    private var writer: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
    private var adaptor: AVAssetWriterInputPixelBufferAdaptor?
    private var outputURL: URL?
    private var sessionStarted = false

    var hasWriter: Bool {
        queue.sync { writer != nil }
    }

    func prepareWriter(url: URL, width: Int, height: Int) throws {
        try queue.sync {
            sessionStarted = false
            let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
            let settings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: width,
                AVVideoHeightKey: height,
                AVVideoCompressionPropertiesKey: [
                    AVVideoAverageBitRateKey: max(1_500_000, width * height * 4),
                    AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
                ]
            ]
            let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
            input.expectsMediaDataInRealTime = true
            let adaptor = AVAssetWriterInputPixelBufferAdaptor(
                assetWriterInput: input,
                sourcePixelBufferAttributes: [
                    kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
                    kCVPixelBufferWidthKey as String: width,
                    kCVPixelBufferHeightKey as String: height
                ]
            )
            guard writer.canAdd(input) else {
                throw ScreenRegionRecorder.RecorderError.writerFailed("cannotAddInput")
            }
            writer.add(input)
            guard writer.startWriting() else {
                throw ScreenRegionRecorder.RecorderError.writerFailed(
                    writer.error?.localizedDescription ?? "startWriting"
                )
            }
            self.writer = writer
            self.videoInput = input
            self.adaptor = adaptor
            self.outputURL = url
        }
    }

    func append(_ sampleBuffer: CMSampleBuffer) {
        queue.async {
            guard CMSampleBufferIsValid(sampleBuffer),
                  let pixelBuffer = sampleBuffer.imageBuffer,
                  let writer = self.writer,
                  let input = self.videoInput,
                  let adaptor = self.adaptor,
                  writer.status == .writing
            else { return }

            let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            if !self.sessionStarted {
                writer.startSession(atSourceTime: pts)
                self.sessionStarted = true
            }
            guard input.isReadyForMoreMediaData else { return }
            _ = adaptor.append(pixelBuffer, withPresentationTime: pts)
        }
    }

    func finishWriting() async throws -> URL {
        try await withCheckedThrowingContinuation { cont in
            queue.async {
                guard let writer = self.writer, let url = self.outputURL else {
                    cont.resume(throwing: ScreenRegionRecorder.RecorderError.notRecording)
                    return
                }
                self.videoInput?.markAsFinished()
                writer.finishWriting {
                    let status = writer.status
                    let error = writer.error
                    self.writer = nil
                    self.videoInput = nil
                    self.adaptor = nil
                    self.outputURL = nil
                    self.sessionStarted = false
                    if status == .completed {
                        cont.resume(returning: url)
                    } else {
                        cont.resume(
                            throwing: ScreenRegionRecorder.RecorderError.writerFailed(
                                error?.localizedDescription ?? "finishWriting"
                            )
                        )
                    }
                }
            }
        }
    }

    func cancelWriting() async {
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            queue.async {
                self.videoInput?.markAsFinished()
                self.writer?.cancelWriting()
                if let url = self.outputURL {
                    try? FileManager.default.removeItem(at: url)
                }
                self.writer = nil
                self.videoInput = nil
                self.adaptor = nil
                self.outputURL = nil
                self.sessionStarted = false
                cont.resume()
            }
        }
    }
}
