import AVFoundation

// 事件流与一次接收绑定。切换模式或关闭导出面板时更换，暂停接收时保留。
nonisolated struct CameraFeed: Sendable {
    let id = UUID()
    let mode: CimbarMode?
    let previousID: UInt32
    let events = AsyncStream.makeStream(of: ScanEvent.self, bufferingPolicy: .bufferingNewest(1))
}

nonisolated final class CameraFrames: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    let feedID: UUID
    private let decoder: TransferDecoder
    private let events: AsyncStream<ScanEvent>.Continuation
    private var finished = false

    init?(feed: CameraFeed) {
        guard let decoder = TransferDecoder(mode: feed.mode, previousID: feed.previousID) else { return nil }
        feedID = feed.id
        self.decoder = decoder
        events = feed.events.continuation
    }

    func captureOutput(
        _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection
    ) {
        guard let image = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        process(image)
    }

    func process(_ image: CVPixelBuffer) {
        guard !finished,
              CVPixelBufferGetPixelFormatType(image) == kCVPixelFormatType_32BGRA,
              CVPixelBufferLockBaseAddress(image, .readOnly) == kCVReturnSuccess else { return }
        defer { CVPixelBufferUnlockBaseAddress(image, .readOnly) }

        guard let base = CVPixelBufferGetBaseAddress(image) else { return }
        let bytes = UnsafeRawBufferPointer(start: base, count: CVPixelBufferGetDataSize(image))
        guard let event = decoder.read(
            bytes, width: CVPixelBufferGetWidth(image), height: CVPixelBufferGetHeight(image),
            stride: CVPixelBufferGetBytesPerRow(image)
        ) else { return }
        events.yield(event)
        if case .progress = event { return }
        finished = true
        events.finish()
    }
}
