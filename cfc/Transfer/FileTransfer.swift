import SwiftUI
import UniformTypeIdentifiers

nonisolated extension ReceivedFile: FileDocument {
    static var readableContentTypes: [UTType] { [.data] }

    var contentType: UTType {
        let suffix = (name as NSString).pathExtension
        return suffix.isEmpty ? .data : UTType(filenameExtension: suffix, conformingTo: .data) ?? .data
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw TransferFailure.unreadable }
        self.init(name: configuration.file.preferredFilename ?? "", data: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        exportFile
    }

    var exportFile: FileWrapper {
        let wrapper = FileWrapper(regularFileWithContents: data)
        wrapper.preferredFilename = name
        return wrapper
    }
}

actor Transmission {
    private var encoder: TransferEncoder?

    func open(_ url: URL) throws {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let length = try file.seekToEnd()
        guard length <= CFCFileLimit else { throw TransferFailure.tooLarge }
        try file.seek(toOffset: 0)
        var data = Data(capacity: Int(length))
        while data.count < length {
            try Task.checkCancellation()
            guard let part = try file.read(upToCount: min(Int(length) - data.count, 1024 * 1024)),
                  !part.isEmpty else { throw TransferFailure.unreadable }
            data.append(part)
        }
        guard try file.read(upToCount: 1)?.isEmpty != false else { throw TransferFailure.unreadable }
        try Task.checkCancellation()
        encoder = try TransferEncoder(data: data, name: url.lastPathComponent)
    }

    func next() throws -> CGImage {
        guard let encoder else { throw TransferFailure.encoding }
        let data = try encoder.nextFrame()
        let format = CGBitmapInfo.byteOrder32Little.union(
            CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue)
        )
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(
                width: encoder.width, height: encoder.height,
                bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: encoder.width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: format, provider: provider,
                decode: nil, shouldInterpolate: false, intent: .defaultIntent
              ) else { throw TransferFailure.encoding }
        return image
    }
}

struct SendingView: View {
    let url: URL
    let failed: (TransferFailure) -> Void

    @Environment(\.scenePhase) private var phase
    @State private var frame: CGImage?
    @State private var sender = Transmission()

    var body: some View {
        ZStack {
            Color.black
            if let frame {
                Image(decorative: frame, scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .padding(8)
                    .accessibilityElement()
                    .accessibilityLabel("正在发送 \(url.lastPathComponent)")
            } else {
                ProgressView().tint(.white)
            }
        }
        .task(id: phase) {
            guard phase == .active else { return }
            do {
                if frame == nil { try await sender.open(url) }
                while !Task.isCancelled {
                    let deadline = ContinuousClock.now.advanced(by: .milliseconds(100))
                    let image = try await sender.next()
                    try Task.checkCancellation()
                    frame = image
                    try await Task.sleep(until: deadline, clock: .continuous)
                }
            } catch {
                guard !Task.isCancelled else { return }
                failed(error as? TransferFailure ?? .unreadable)
            }
        }
    }
}
