import Foundation
import ScreenCaptureKit
import CoreImage

/// 用 ScreenCaptureKit 对指定 app 的窗口起实时流。
/// 可以选单窗口模式(只抓最前的)或多窗口模式(抓所有可见窗口)。
@available(macOS 12.3, *)
final class WindowCapturer: NSObject, SCStreamOutput {

    /// 单窗口模式:每抓到一帧就回调
    var onFrame: ((CGImage) -> Void)?

    /// 多窗口模式:每抓到一批窗口帧就回调,数组顺序对应 windows 的层级顺序
    var onMultiFrame: (([CGImage]) -> Void)?

    private var stream: SCStream?
    private let ciContext = CIContext()
    private let sampleQueue = DispatchQueue(label: "dockpeek.capture")

    /// 多窗口模式:记录每个窗口的最新帧
    private var multiMode = false
    private var windowFrames: [UInt32: CGImage] = [:]
    private var targetWindowIDs: [UInt32] = []

    /// 给定一个进程 pid,找到它的窗口并开始捕获。
    /// multiWindow=true 时抓所有窗口(最多4个),false 时只抓最前的那个。
    func start(forPID pid: pid_t, multiWindow: Bool = false) {
        multiMode = multiWindow
        Task {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(
                    false, onScreenWindowsOnly: true
                )
                // 选该进程内、有实际尺寸、层级最靠前的窗口。
                var windows = content.windows
                    .filter { $0.owningApplication?.processID == pid }
                    .filter { $0.frame.width > 50 && $0.frame.height > 50 }
                    .sorted { $0.windowLayer < $1.windowLayer }

                guard !windows.isEmpty else { return }

                if multiWindow {
                    // 多窗口模式:最多取前 4 个窗口
                    windows = Array(windows.prefix(4))
                    targetWindowIDs = windows.map { $0.windowID }
                    try await startMultiStream(for: windows)
                } else {
                    // 单窗口模式:只取最前面那个
                    guard let target = windows.first else { return }
                    try await startSingleStream(for: target)
                }
            } catch {
                NSLog("[DockPeek] capture start failed: \(error)")
            }
        }
    }

    private func startSingleStream(for window: SCWindow) async throws {
        let filter = SCContentFilter(desktopIndependentWindow: window)

        let config = SCStreamConfiguration()
        let targetW = Settings.shared.previewWidth
        let scale = min(1.0, targetW / max(window.frame.width, 1))
        config.width = max(Int(window.frame.width * scale), 200)
        config.height = max(Int(window.frame.height * scale), 150)
        let fps = Int32(Settings.shared.frameRate)
        config.minimumFrameInterval = CMTime(value: 1, timescale: fps)
        config.queueDepth = 3
        config.showsCursor = false
        config.pixelFormat = kCVPixelFormatType_32BGRA

        let stream = SCStream(filter: filter, configuration: config, delegate: nil)
        try stream.addStreamOutput(self, type: SCStreamOutputType.screen, sampleHandlerQueue: sampleQueue)
        try await stream.startCapture()
        self.stream = stream
    }

    private func startMultiStream(for windows: [SCWindow]) async throws {
        // 多窗口流: ScreenCaptureKit 不直接支持多窗口 filter，
        // 退化为抓第一个窗口，后续版本可以优化成每个窗口开一条独立流再合成。
        guard let first = windows.first else { return }

        let filter = SCContentFilter(desktopIndependentWindow: first)

        let config = SCStreamConfiguration()
        config.width = 360
        config.height = 240
        let fps = Int32(Settings.shared.frameRate)
        config.minimumFrameInterval = CMTime(value: 1, timescale: fps)
        config.queueDepth = 3
        config.showsCursor = false
        config.pixelFormat = kCVPixelFormatType_32BGRA

        let stream = SCStream(filter: filter, configuration: config, delegate: nil)
        try stream.addStreamOutput(self, type: SCStreamOutputType.screen, sampleHandlerQueue: sampleQueue)
        try await stream.startCapture()
        self.stream = stream
    }

    /// 鼠标离开图标立即调用，停流。绝不让流常驻 —— 这是"占用最低"的关键。
    func stop() {
        guard let stream else { return }
        self.stream = nil
        windowFrames.removeAll()
        targetWindowIDs.removeAll()
        multiMode = false
        Task {
            try? await stream.stopCapture()
        }
    }

    // MARK: - SCStreamOutput

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen,
              sampleBuffer.isValid,
              let pixelBuffer = sampleBuffer.imageBuffer else {
            return
        }
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        guard let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) else {
            return
        }

        if multiMode {
            // 多窗口模式:尝试从 attachments 里拿 windowID,收集所有窗口帧再回调
            // 注意:SCStream 对多窗口的支持有限,attachments 可能为空,
            // 这种情况下只能把整个合成帧当单帧处理
            if let attachmentsArray = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[CFString: Any]],
               let first = attachmentsArray.first,
               let windowID = first[kCMSampleAttachmentKey_DisplayImmediately as CFString] as? UInt32 {
                windowFrames[windowID] = cgImage
                // 收集够了就回调
                if windowFrames.count == targetWindowIDs.count {
                    let orderedFrames = targetWindowIDs.compactMap { windowFrames[$0] }
                    if !orderedFrames.isEmpty {
                        DispatchQueue.main.async { [weak self] in
                            self?.onMultiFrame?(orderedFrames)
                        }
                    }
                }
            } else {
                // attachments 为空,当单帧处理
                DispatchQueue.main.async { [weak self] in
                    self?.onMultiFrame?([cgImage])
                }
            }
        } else {
            // 单窗口模式:直接回调
            DispatchQueue.main.async { [weak self] in
                self?.onFrame?(cgImage)
            }
        }
    }
}
