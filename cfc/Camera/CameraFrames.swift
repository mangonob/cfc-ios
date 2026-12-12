import AVFoundation

nonisolated final class CameraFrames: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let decoder: TransferDecoder
    private let events: AsyncStream<ScanEvent>.Continuation
    private var finished = false

    init?(mode: CimbarMode?, previousID: UInt32, events: AsyncStream<ScanEvent>.Continuation) {
        guard let decoder = TransferDecoder(mode: mode, previousID: previousID) else { return nil }
        self.decoder = decoder
        self.events = events
    }

    deinit { events.finish() }

    func captureOutput(
        _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection
    ) {
        guard !finished, let image = CMSampleBufferGetImageBuffer(sampleBuffer),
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
