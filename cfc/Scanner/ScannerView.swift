import SwiftUI
import UniformTypeIdentifiers

struct ScannerView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var camera = CameraSession()
    @State private var state: CameraSession.State = .stopped
    @State private var mode: CimbarMode?
    @State private var lastMode = CimbarMode.standard
    @State private var restart = 0
    @State private var progress: Float = 0
    @State private var signal = Color.white
    @State private var lastFrame: ContinuousClock.Instant?
    @State private var previousID: UInt32 = 0
    @State private var received: ReceivedFile?
    @State private var exporting = false
    @State private var choosing = false
    @State private var sending: URL?
    @State private var failure: TransferFailure?

    private struct Request: Equatable {
        let active: Bool
        let restart: Int
    }

    private var request: Request {
        Request(
            active: scenePhase == .active && sending == nil && !choosing && !exporting && failure == nil,
            restart: restart
        )
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            CameraPreview(camera: camera, isRunning: state == .running)
                .ignoresSafeArea()
                .opacity(state == .running ? 1 : 0)
                .accessibilityHidden(true)
            if let sending {
                SendingView(url: sending) { error in
                    failure = error
                    self.sending = nil
                }
                .id(sending)
                .ignoresSafeArea()
            } else {
                scanner
            }
        }
        .foregroundStyle(.white)
        .statusBarHidden()
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 40).onEnded { gesture in
            guard abs(gesture.translation.height) > 80,
                  abs(gesture.translation.height) > abs(gesture.translation.width) else { return }
            switchDirection()
        })
        .accessibilityAction(named: sending == nil ? "选择发送文件" : "返回扫描") {
            switchDirection()
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.data]) { result in
            switch result {
            case .success(let url): sending = url
            case .failure: failure = .unreadable
            }
        }
        .fileExporter(
            isPresented: $exporting, document: received,
            contentType: received?.contentType ?? .data, defaultFilename: received?.name
        ) { result in
            if case .failure = result { failure = .export }
        }
        .onChange(of: exporting) {
            if !exporting { received = nil }
        }
        .alert(failure?.message ?? "", isPresented: Binding(
            get: { failure != nil },
            set: { if !$0 { failure = nil } }
        )) {
            Button("确定", role: .cancel) {}
        }
        .task(id: request) { await scan() }
        .task(id: lastFrame) {
            guard let lastFrame else { return }
            try? await Task.sleep(until: lastFrame.advanced(by: .milliseconds(500)), clock: .continuous)
            if !Task.isCancelled { signal = .white }
        }
        .onChange(of: scenePhase == .active && (state == .running || sending != nil)) { _, active in
            UIApplication.shared.isIdleTimerDisabled = active
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            Task { await camera.stop() }
        }
    }

    @ViewBuilder private var scanner: some View {
        switch state {
        case .running:
            ScanGuide(color: signal).ignoresSafeArea()
            if progress > 0 {
                GeometryReader { geometry in
                    let length = geometry.size.height * 0.75
                    Rectangle()
                        .frame(width: 4, height: length * CGFloat(progress))
                        .frame(height: length, alignment: .bottom)
                        .background(.black.opacity(0.65))
                        .frame(maxHeight: .infinity)
                        .padding(.leading, 4)
                }
                .accessibilityElement()
                .accessibilityLabel("接收进度")
                .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
            }
            Button {
                mode = mode == nil ? lastMode : nil
                previousID = 0
                restart += 1
            } label: {
                Text(mode?.label ?? "自动")
                    .font(.body.monospacedDigit().weight(.medium))
                    .frame(minWidth: 48, minHeight: 44)
                    .background(.black.opacity(0.55), in: .capsule)
            }
            .accessibilityLabel(mode == nil ? "锁定模式 \(lastMode.label)" : "恢复自动识别")
            .padding(.trailing, 16)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        case .denied:
            VStack {
                Text("相机访问已关闭")
                Button("打开设置") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(.bordered)
            }
        case .restricted:
            Text("相机访问受限")
        case .unavailable:
            Text("相机不可用")
        case .stopped:
            EmptyView()
        }
    }

    private func switchDirection() {
        guard !choosing, !exporting, failure == nil else { return }
        if sending == nil {
            choosing = true
        } else {
            mode = nil
            previousID = 0
            sending = nil
        }
    }

    private func scan() async {
        guard !Task.isCancelled else { return }
        progress = 0
        signal = .white
        guard request.active else {
            state = .stopped
            await camera.stop()
            return
        }
        let (events, continuation) = AsyncStream.makeStream(of: ScanEvent.self, bufferingPolicy: .bufferingNewest(1))
        let result = await camera.start(mode: mode, previousID: previousID, events: continuation)
        guard !Task.isCancelled else { return }
        state = result
        guard result == .running else { return }
        for await event in events {
            guard !Task.isCancelled, request.active else { return }
            switch event {
            case let .progress(detected, fraction, strong):
                lastMode = detected
                mode = detected
                progress = fraction
                signal = strong ? .green : .yellow
                lastFrame = .now
            case let .received(id, detected, file):
                lastMode = detected
                mode = nil
                previousID = id
                received = file
                exporting = true
            case let .failed(id, error):
                previousID = id
                failure = error
            }
        }
    }
}
