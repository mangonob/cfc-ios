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
            view.alignPreview()
        }
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }

        private var rotation: AVCaptureDevice.RotationCoordinator?
        private var observation: NSKeyValueObservation?

        func alignPreview() {
            if rotation == nil,
               let input = previewLayer.connection?.inputPorts.first?.input as? AVCaptureDeviceInput {
                let coordinator = AVCaptureDevice.RotationCoordinator(device: input.device, previewLayer: previewLayer)
                rotation = coordinator
                observation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview) { [weak self] _, _ in
                    Task { @MainActor in self?.applyRotation() }
                }
            }
            applyRotation()
        }

        private func applyRotation() {
            guard let connection = previewLayer.connection,
                  let angle = rotation?.videoRotationAngleForHorizonLevelPreview,
                  connection.isVideoRotationAngleSupported(angle) else { return }
            connection.videoRotationAngle = angle
        }
    }
}
