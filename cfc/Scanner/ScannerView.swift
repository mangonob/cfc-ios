import SwiftUI

struct ScannerView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var camera = CameraSession()
    @State private var state: CameraSession.State = .stopped

    var body: some View {
        ZStack {
            Color.black
            CameraPreview(camera: camera, isRunning: state == .running)
                .opacity(state == .running ? 1 : 0)
                .accessibilityHidden(true)
            switch state {
            case .running:
                ScanGuide()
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
        .foregroundStyle(.white)
        .ignoresSafeArea()
        .statusBarHidden()
        .task(id: scenePhase) {
            guard scenePhase == .active else {
                state = .stopped
                await camera.stop()
                return
            }
            let result = await camera.start()
            guard !Task.isCancelled else { return }
            state = result
        }
        .onDisappear {
            Task { await camera.stop() }
        }
    }
}
