@preconcurrency import AVFoundation

actor CameraSession {
    enum State: Equatable {
        case stopped, running, denied, restricted, unavailable
    }

    // 仅在启动前把会话绑定到主线程上的预览层。输入配置和启停均由此 actor 串行执行。
    private nonisolated let session = AVCaptureSession()

    private let output = AVCaptureVideoDataOutput()
    private let frameQueue = DispatchQueue(label: "cfc.frames", qos: .userInitiated)
    private var frames: CameraFrames?

    @MainActor
    func connect(to layer: AVCaptureVideoPreviewLayer) {
        layer.session = session
    }

    func start(
        mode: CimbarMode?, previousID: UInt32, events: AsyncStream<ScanEvent>.Continuation
    ) async -> State {
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            return .unavailable
        }

        if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .video)
        }
        guard !Task.isCancelled else { return .stopped }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .denied:
            return .denied
        case .restricted:
            return .restricted
        default:
            return .unavailable
        }

        if session.inputs.isEmpty {
            guard let input = try? AVCaptureDeviceInput(device: camera), session.canAddInput(input) else {
                return .unavailable
            }
            session.beginConfiguration()
            defer { session.commitConfiguration() }
            if session.canSetSessionPreset(.hd1920x1080) {
                session.sessionPreset = .hd1920x1080
            }
            session.addInput(input)
            output.alwaysDiscardsLateVideoFrames = true
            output.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            guard session.canAddOutput(output) else {
                session.removeInput(input)
                return .unavailable
            }
            session.addOutput(output)
        }
        guard let frames = CameraFrames(mode: mode, previousID: previousID, events: events) else {
            return .unavailable
        }
        self.frames = frames
        output.setSampleBufferDelegate(frames, queue: frameQueue)
        if Task.isCancelled {
            stop()
            return .stopped
        }
        if !session.isRunning {
            session.startRunning()
        }
        return session.isRunning ? .running : .unavailable
    }

    func stop() {
        output.setSampleBufferDelegate(nil, queue: nil)
        frames = nil
        if session.isRunning {
            session.stopRunning()
        }
    }
}
