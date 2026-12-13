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

    func start(feed: CameraFeed, previewOnly: Bool) async -> State {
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
        if frames?.feedID != feed.id {
            frames = CameraFrames(feed: feed)
        }
        guard let frames else {
            stop()
            return .unavailable
        }
        guard !Task.isCancelled else { return .stopped }
        // 预览层和解码输出独立。暂停接收只断开后者，保留当前解码器。
        if previewOnly {
            output.setSampleBufferDelegate(nil, queue: nil)
        } else {
            output.setSampleBufferDelegate(frames, queue: frameQueue)
        }
        if !session.isRunning {
            session.startRunning()
        }
        return session.isRunning ? .running : .unavailable
    }

    func suspend() {
        output.setSampleBufferDelegate(nil, queue: nil)
        if session.isRunning {
            session.stopRunning()
        }
    }

    func stop() {
        suspend()
        frames = nil
    }
}
