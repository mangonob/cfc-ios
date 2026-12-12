import AVFoundation
import SwiftUI

struct CameraPreview: UIViewRepresentable {
    let camera: CameraSession
    let isRunning: Bool

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.videoGravity = .resizeAspectFill
        camera.connect(to: view.previewLayer)
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {
        if isRunning {
            view.alignPortraitPreview()
        }
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }

        func alignPortraitPreview() {
            // 仅将 iPhone 后置广角相机的预览转为竖屏，保留解码帧的原始方向。
            let angle: CGFloat = 90
            guard let connection = previewLayer.connection,
                  connection.videoRotationAngle != angle,
                  connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }
    }
}
