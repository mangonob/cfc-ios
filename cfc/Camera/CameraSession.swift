@preconcurrency import AVFoundation

actor CameraSession {
    enum State: Equatable {
        case stopped, running, denied, restricted, unavailable
    }

    // 仅在启动前把会话绑定到主线程上的预览层。输入配置和启停均由此 actor 串行执行。
    private nonisolated let session = AVCaptureSession()

    @MainActor
    func connect(to layer: AVCaptureVideoPreviewLayer) {
        layer.session = session
    }

    func start() async -> State {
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
            session.addInput(input)
        }
        if !session.isRunning {
            session.startRunning()
        }
        return session.isRunning ? .running : .unavailable
    }

    func stop() {
        if session.isRunning {
            session.stopRunning()
        }
    }
}
