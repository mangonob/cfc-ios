import Foundation

nonisolated enum CimbarMode: Int32, CaseIterable, Sendable {
    case fourColor = 4
    case micro = 66
    case mini = 67
    case standard = 68

    var label: String {
        switch self {
        case .fourColor: "4C"
        case .micro: "Bu"
        case .mini: "Bm"
        case .standard: "B"
        }
    }
}

nonisolated struct ReceivedFile: Sendable {
    let name: String
    let data: Data

    init(name: String, data: Data) {
        // 无论对端提供什么路径，只把最后一段作为系统导出面板的文件名建议。
        let leaf = name.replacingOccurrences(of: "\\", with: "/")
            .components(separatedBy: "/").last ?? ""
        let cleaned = leaf.components(separatedBy: .controlCharacters).joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        self.name = cleaned.isEmpty || cleaned.hasPrefix(".") || cleaned.utf8.count > 255
            ? "cimbar.bin" : cleaned
        self.data = data
    }
}

nonisolated enum TransferFailure: Error, Sendable {
    case unreadable, tooLarge, encoding, decoding, export

    var message: String {
        switch self {
        case .unreadable: "无法读取文件"
        case .tooLarge: "文件超过 64 MiB 限制"
        case .encoding: "无法编码文件，请检查压缩后大小是否小于 32 MiB"
        case .decoding: "无法还原接收到的文件"
        case .export: "无法保存文件"
        }
    }
}

nonisolated struct TransferProgress: Sendable, Equatable {
    let id: UInt32
    let received: Int
    let total: Int

    // 喷泉码可能需要额外的冗余块，完成解码前不报告 100%。
    var fraction: Double { min(0.99, Double(received) / Double(total)) }
}

nonisolated enum ScanEvent: Sendable {
    case progress(CimbarMode, TransferProgress)
    case received(UInt32, CimbarMode, ReceivedFile)
    case failed(UInt32, TransferFailure)
}

// 仅由相机帧串行队列访问，不跨线程共享解码器。
nonisolated final class TransferDecoder {
    private let handle: OpaquePointer

    init?(mode: CimbarMode?, previousID: UInt32 = 0) {
        guard let handle = cfc_receiver_create(previousID) else { return nil }
        self.handle = handle
        if let mode { cfc_receiver_set_mode(handle, mode.rawValue) }
    }

    deinit { cfc_receiver_destroy(handle) }

    func read(_ pixels: UnsafeRawBufferPointer, width: Int, height: Int, stride: Int) -> ScanEvent? {
        guard let address = pixels.baseAddress, (180...4096).contains(width),
              (180...4096).contains(height), (width * 4...65536).contains(stride),
              pixels.count >= height * stride else { return nil }
        let result = cfc_receive(
            handle, address.assumingMemoryBound(to: UInt8.self), Int32(width), Int32(height), Int32(stride)
        )
        if result.state < 0 {
            return .failed(result.transferID, result.state == -2 ? .tooLarge : .decoding)
        }
        guard result.totalBytes > 0, let mode = CimbarMode(rawValue: result.mode) else { return nil }
        if result.state == 1 {
            let bytes = result.data.map { Data(bytes: $0, count: result.length) } ?? Data()
            let name = result.name.flatMap { String(validatingCString: $0) } ?? ""
            return .received(result.transferID, mode, ReceivedFile(name: name, data: bytes))
        }
        return .progress(mode, TransferProgress(
            id: result.transferID, received: result.receivedBytes, total: result.totalBytes
        ))
    }
}

nonisolated final class TransferEncoder {
    private let handle: OpaquePointer
    let width: Int
    let height: Int

    init(data: Data, name: String, mode: CimbarMode = .standard) throws {
        guard data.count <= CFCFileLimit else { throw TransferFailure.tooLarge }
        let handle = data.withUnsafeBytes { buffer in
            cfc_transmitter_create(
                buffer.bindMemory(to: UInt8.self).baseAddress, buffer.count,
                name, mode.rawValue, .random(in: 0...127)
            )
        }
        guard let handle else { throw TransferFailure.encoding }
        self.handle = handle
        width = Int(cfc_width(handle))
        height = Int(cfc_height(handle))
    }

    deinit { cfc_transmitter_destroy(handle) }

    func nextFrame() throws -> Data {
        var bytes = Data(count: width * height * 4)
        let success = bytes.withUnsafeMutableBytes { buffer in
            cfc_render(handle, buffer.bindMemory(to: UInt32.self).baseAddress, width * height)
        }
        guard success == 1 else { throw TransferFailure.encoding }
        return bytes
    }
}
