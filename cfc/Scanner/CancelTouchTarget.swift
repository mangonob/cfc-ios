import SwiftUI
import UIKit

// 只在取消按钮上直接接收触摸，不等待滚动视图向子视图分发按下事件。
struct CancelTouchTarget: UIViewRepresentable {
    let onTouch: (CancelSlide.Touch) -> Void

    func makeCoordinator() -> Recognizer {
        Recognizer(target: nil, action: nil)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.addGestureRecognizer(context.coordinator)
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.onTouch = onTouch
    }

    final class Recognizer: UIGestureRecognizer {
        var onTouch: (CancelSlide.Touch) -> Void = { _ in }
        private var tracking = false

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesBegan(touches, with: event)
            guard !tracking, touches.count == 1, let touch = touches.first else {
                let nextState: State = tracking ? .cancelled : .failed
                cancelTracking()
                state = nextState
                return
            }
            // 滑块自身会移动，始终使用窗口坐标计算手指位移。
            tracking = true
            onTouch(.began(touch.location(in: nil).x))
            state = .began
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesMoved(touches, with: event)
            guard tracking, let touch = touches.first else { return }
            onTouch(.moved(touch.location(in: nil).x))
            state = .changed
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesEnded(touches, with: event)
            guard tracking, let touch = touches.first else { return }
            tracking = false
            onTouch(.ended(touch.location(in: nil).x))
            state = .ended
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            super.touchesCancelled(touches, with: event)
            cancelTracking()
            state = .cancelled
        }

        override func reset() {
            super.reset()
            cancelTracking()
        }

        private func cancelTracking() {
            guard tracking else { return }
            tracking = false
            onTouch(.cancelled)
        }
    }
}
