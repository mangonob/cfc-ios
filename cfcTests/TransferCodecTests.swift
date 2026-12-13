import CoreGraphics
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import cfc

struct TransferCodecTests {
    private func read(_ frame: Data, using decoder: TransferDecoder, from encoder: TransferEncoder) -> ScanEvent? {
        frame.withUnsafeBytes {
            decoder.read($0, width: encoder.width, height: encoder.height, stride: encoder.width * 4)
        }
    }

    @Test(arguments: CimbarMode.allCases)
    func smallFilesRoundTripAndDoNotExportTwice(mode: CimbarMode) throws {
        let bytes = Data([0, 255, 1])
        let encoder = try TransferEncoder(data: bytes, name: "测试.bin", mode: mode)
        let frame = try encoder.nextFrame()
        let decoder = try #require(TransferDecoder(mode: nil))
        guard case let .received(id, detected, file) = read(frame, using: decoder, from: encoder) else {
            Issue.record("未能自动识别并还原小文件")
            return
        }
        #expect(detected == mode)
        #expect(file.name == "测试.bin")
        #expect(file.data == bytes)
        let resumed = try #require(TransferDecoder(mode: mode, previousID: id))
        #expect(read(frame, using: resumed, from: encoder) == nil)
    }

    @Test(arguments: CimbarMode.allCases)
    func missingAndRepeatedFramesPreserveContents(mode: CimbarMode) throws {
        var seed: UInt32 = 0x23456789
        let original = Data((0..<27000).map { _ -> UInt8 in
            seed = seed &* 1664525 &+ 1013904223
            return UInt8(seed >> 24)
        })
        let encoder = try TransferEncoder(data: original, name: "payload", mode: mode)
        let decoder = try #require(TransferDecoder(mode: nil))
        let first = try encoder.nextFrame()
        guard case let .progress(detected, progress) = read(first, using: decoder, from: encoder),
              case let .progress(_, repeated) = read(first, using: decoder, from: encoder) else {
            Issue.record("分块不完整时应继续接收")
            return
        }
        #expect(detected == mode)
        #expect(progress.received > 0 && progress.received < progress.total)
        #expect(progress.fraction == Double(progress.received) / Double(progress.total))
        #expect(repeated == progress)

        // 丢掉一帧，确认可通过后续冗余分块恢复。
        _ = try encoder.nextFrame()
        for _ in 0..<20 {
            if case let .received(id, _, file) = try read(encoder.nextFrame(), using: decoder, from: encoder) {
                #expect(id == progress.id)
                #expect(file.data == original)
                return
            }
        }
        Issue.record("缺帧后无法还原文件")
    }

    @Test
    func lockedModeRejectsOtherGridsAndDamagedInput() throws {
        let encoder = try TransferEncoder(data: Data(), name: "empty", mode: .micro)
        let frame = try encoder.nextFrame()
        let decoder = try #require(TransferDecoder(mode: .standard))
        #expect(read(frame, using: decoder, from: encoder) == nil)
        let unlocked = try #require(TransferDecoder(mode: nil))
        #expect(read(Data(frame.dropLast()), using: unlocked, from: encoder) == nil)
        var damaged = frame
        let row = encoder.width * 4
        damaged.resetBytes(in: row * 60..<row * (encoder.height - 60))
        #expect(read(damaged, using: unlocked, from: encoder) == nil)
        guard case let .received(_, _, file) = read(frame, using: unlocked, from: encoder) else {
            Issue.record("恢复自动模式后未接收到空文件")
            return
        }
        #expect(file.data.isEmpty)
    }

    @Test
    func rotatedCameraFrameWithRowPadding() throws {
        let data = Data("旋转".utf8)
        let encoder = try TransferEncoder(data: data, name: "rotated", mode: .micro)
        let frame = try encoder.nextFrame()
        let width = encoder.height + 120
        let height = encoder.width + 80
        let stride = width + 16
        var camera = [UInt32](repeating: 0, count: stride * height)
        frame.withUnsafeBytes { bytes in
            let pixels = bytes.bindMemory(to: UInt32.self)
            for y in 0..<encoder.height {
                for x in 0..<encoder.width {
                    camera[(40 + x) * stride + 60 + encoder.height - 1 - y] = pixels[y * encoder.width + x]
                }
            }
        }
        let decoder = try #require(TransferDecoder(mode: nil))
        let event = camera.withUnsafeBytes {
            decoder.read($0, width: width, height: height, stride: stride * 4)
        }
        guard case let .received(_, .micro, file) = event else {
            Issue.record("未能识别带有行填充的旋转画面")
            return
        }
        #expect(file.data == data)
    }

    @Test
    func selectedFileSurvivesDisplayDecodingAndExport() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).txt")
        let data = Data("文件内容".utf8)
        try data.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let sender = Transmission()
        try await sender.open(url)
        let image = try await sender.next()
        let pixels = try #require(image.dataProvider?.data) as Data
        let decoder = try #require(TransferDecoder(mode: nil))
        let event = pixels.withUnsafeBytes {
            decoder.read($0, width: image.width, height: image.height, stride: image.bytesPerRow)
        }
        guard case let .received(_, .standard, file) = event else {
            Issue.record("未能还原发送画面")
            return
        }
        #expect(file.name == url.lastPathComponent)
        #expect(file.contentType.conforms(to: .data))
        #expect(file.contentType.preferredFilenameExtension == "txt")
        let output = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: output) }
        let wrapper = file.exportFile
        #expect(wrapper.preferredFilename == file.name)
        try wrapper.write(to: output, options: .atomic, originalContentsURL: nil)
        let exported = try Data(contentsOf: output)
        #expect(exported == data)
    }

    @Test
    func oversizedFileIsRejectedBeforeEncoding() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data().write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }
        try file.truncate(atOffset: UInt64(CFCFileLimit) + 1)
        let sender = Transmission()
        await #expect(throws: TransferFailure.tooLarge) { try await sender.open(url) }
    }

    @Test
    func exportNameCannotSupplyAPath() {
        for (name, expected) in [
            ("../../相片.png", "相片.png"), ("C:\\folder\\a.txt", "a.txt"),
            ("..", "cimbar.bin"), ("\n", "cimbar.bin"), ("", "cimbar.bin"),
        ] {
            #expect(ReceivedFile(name: name, data: Data()).name == expected)
        }
    }
}
