import SwiftUI

struct SwipeBack: ViewModifier {
    let back: () -> Void
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState(resetTransaction: Transaction(animation: .easeOut(duration: 0.2)))
    private var distance: CGFloat = 0
    @State private var closing = false

    func body(content: Content) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            content
                .overlay(alignment: .leading) {
                    // 只占用列表外侧的留白，避免干扰选项点击和纵向滚动。
                    Color.clear
                        .frame(width: 20)
                        .contentShape(.rect)
                        .gesture(drag(width: width))
                        .accessibilityHidden(true)
                }
                .allowsHitTesting(!closing)
                .offset(x: closing ? width : distance)
        }
    }

    private func drag(width: CGFloat) -> some Gesture {
        let sign: CGFloat = direction == .rightToLeft ? -1 : 1
        return DragGesture(minimumDistance: 6, coordinateSpace: .global)
            .updating($distance) { value, distance, transaction in
                transaction.animation = nil
                let dx = sign * value.translation.width
                guard distance > 0 || dx > abs(value.translation.height) else { return }
                distance = min(width, max(0, dx))
            }
            .onEnded { value in
                let dx = sign * value.translation.width
                let projected = sign * value.predictedEndTranslation.width
                guard Self.shouldReturn(width: width, distance: dx, vertical: value.translation.height,
                                        projected: projected) else { return }

                // 跟手移动后只走完剩余行程，避免再次播放整页退出动画。
                let duration = 0.24 * max(0, 1 - dx / width)
                withAnimation(reduceMotion ? nil : .easeOut(duration: duration)) {
                    closing = true
                } completion: {
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction, back)
                }
            }
    }

    static func shouldReturn(width: CGFloat, distance: CGFloat, vertical: CGFloat, projected: CGFloat) -> Bool {
        guard width > 0, distance > abs(vertical) else { return false }
        return distance >= width / 2 || (distance > 20 && projected >= width * 0.65)
    }
}
