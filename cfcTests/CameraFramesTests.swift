import CoreVideo
import Foundation
import Testing
@testable import cfc

@MainActor
struct CameraFramesTests {
    @Test
    func pauseKeepsPreviewAndDecodedBlocks() async throws {
        var seed: UInt32 = 91
        let data = Data((0..<96_000).map { _ -> UInt8 in
            seed = seed &* 1664525 &+ 1013904223
            return UInt8(seed >> 24)
        })
        let encoder = try TransferEncoder(data: data, name: "test.bin")
        var scanner = ScannerState()
        let feed = scanner.feed
        let frames = try #require(CameraFrames(feed: feed))
        let first = try encoder.nextFrame()
        let reference = try #require(TransferDecoder(mode: nil))
        let event = first.withUnsafeBytes {
            reference.read($0, width: encoder.width, height: encoder.height, stride: encoder.width * 4)
        }
        guard case let .progress(_, initial) = event else {
            Issue.record("首帧应产生部分进度")
            return
        }

        frames.process(try buffer(first, encoder))
        scanner.handle(.progress(.standard, initial))
        scanner.togglePause()
        #expect(scanner.request(active: true) == .preview)
        #expect(scanner.request(active: false) == .suspend)
        #expect(scanner.feed.id == frames.feedID)
        scanner.togglePause()
        #expect(scanner.request(active: true) == .scan(feed.id))

        frames.process(try buffer(encoder.nextFrame(), encoder))
        feed.events.continuation.finish()
        var iterator = feed.events.stream.makeAsyncIterator()
        guard case let .progress(_, resumed) = await iterator.next() else {
            Issue.record("恢复取景后应继续产生进度")
            return
        }
        #expect(resumed.id == initial.id)
        #expect(resumed.received == initial.received * 2)
        #expect(resumed.total == initial.total)
    }

    @Test
    func dismissingExportCreatesFreshStreamForSameCode() async throws {
        let data = Data([1, 2, 3])
        let encoder = try TransferEncoder(data: data, name: "same.bin")
        let image = try buffer(encoder.nextFrame(), encoder)
        var scanner = ScannerState()

        for _ in 0..<2 {
            let feed = scanner.feed
            let frames = try #require(CameraFrames(feed: feed))
            frames.process(image)
            feed.events.continuation.finish()
            var events = feed.events.stream.makeAsyncIterator()
            let event = try #require(await events.next())
            scanner.handle(event)
            #expect(scanner.exporting)
            #expect(scanner.received?.data == data)
            #expect(scanner.request(active: true) == .stop)

            // 系统可能先回写展示状态，真正关闭面板前不应启动新一轮。
            scanner.exporting = false
            #expect(scanner.request(active: true) == .stop)
            scanner.finishExport()
            #expect(scanner.received == nil)
            #expect(scanner.feed.id != feed.id)
            #expect(scanner.mode == nil)
            #expect(scanner.request(active: true) == .scan(scanner.feed.id))
        }
    }

    private func buffer(_ data: Data, _ encoder: TransferEncoder) throws -> CVPixelBuffer {
        var result: CVPixelBuffer?
        let status = CVPixelBufferCreate(
            nil, encoder.width, encoder.height, kCVPixelFormatType_32BGRA, nil, &result
        )
        try #require(status == kCVReturnSuccess)
        let image = try #require(result)
        try #require(CVPixelBufferLockBaseAddress(image, []) == kCVReturnSuccess)
        defer { CVPixelBufferUnlockBaseAddress(image, []) }
        let base = try #require(CVPixelBufferGetBaseAddress(image))
        let stride = CVPixelBufferGetBytesPerRow(image)
        let row = encoder.width * 4
        data.withUnsafeBytes { bytes in
            for y in 0..<encoder.height {
                base.advanced(by: y * stride).copyMemory(from: bytes.baseAddress! + y * row, byteCount: row)
            }
        }
        return image
    }
}
