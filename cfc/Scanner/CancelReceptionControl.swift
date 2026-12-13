import SwiftUI

struct CancelReceptionControl: ViewModifier {
    let isPaused: Bool
    let cancel: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var press = CancelSlide.Press()
    @AccessibilityFocusState private var isFocused: Bool
    @State private var awaitingAccessibleConfirmation = false

    func body(content: Content) -> some View {
        let canPress = isPaused && scenePhase == .active
        let activeSlide = canPress ? press.slide : nil
        content
            .opacity(activeSlide == nil ? 1 : 0)
            .allowsHitTesting(activeSlide == nil)
            .accessibilityHidden(activeSlide != nil)
            .modifier(ReceiveActionLayout(animatableData: isPaused ? 1 : 0) {
                cancelButton(isHolding: activeSlide != nil)
                    .allowsHitTesting(isPaused)
                    .accessibilityHidden(!isPaused)
            })
            .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: isPaused)
            .overlay {
                if let activeSlide {
                    track(activeSlide)
                        .frame(height: CancelSlide.diameter)
                        .environment(\.layoutDirection, .leftToRight)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
            // 只在按下和松开时淡入淡出，手指移动不插值。
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: activeSlide != nil)
            .onChange(of: canPress) {
                if !canPress { press = CancelSlide.Press() }
            }
            .onDisappear { press = CancelSlide.Press() }
    }

    private func cancelButton(isHolding: Bool) -> some View {
        GeometryReader { proxy in
            // 触摸层始终留在原处，淡出按钮不会中断本次按压。
            handle
                .opacity(isHolding ? 0 : 1)
                .overlay {
                    CancelTouchTarget { [width = proxy.size.width] touch in
                        guard isPaused, scenePhase == .active else { return }
                        if press.handle(touch, width: width) { cancel() }
                    }
                    .accessibilityHidden(true)
                }
        }
        .frame(height: CancelSlide.diameter)
    }

    private var handle: some View {
        ZStack {
            Circle().fill(Color(.stateError))
            Image(.cancelTransfer)
                .foregroundStyle(Color(uiColor: .systemBackground))
        }
        .frame(width: CancelSlide.diameter, height: CancelSlide.diameter)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityFocused($isFocused)
        .accessibilityLabel(awaitingAccessibleConfirmation ? Text("确认取消接收") : Text("取消接收"))
        .accessibilityAction {
            guard scenePhase == .active else { return }
            if awaitingAccessibleConfirmation { cancel() }
            awaitingAccessibleConfirmation.toggle()
        }
        .accessibilityAction(.escape) { awaitingAccessibleConfirmation = false }
        .onChange(of: isFocused && scenePhase == .active) {
            if !isFocused || scenePhase != .active { awaitingAccessibleConfirmation = false }
        }
        .onDisappear { awaitingAccessibleConfirmation = false }
    }

    private func track(_ slide: CancelSlide) -> some View {
        ZStack {
            Capsule().fill(Color(.stateError).opacity(0.16))
            Capsule()
                .fill(Color(.stateError))
                .frame(width: CancelSlide.diameter + slide.offset)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("右滑取消")
                .opacity(slide.hintOpacity)
                .padding(.horizontal, slide.labelInset)
            Text("松开取消")
                .foregroundStyle(Color(uiColor: .systemBackground))
                .opacity(slide.isReady ? 1 : 0)
                .padding(.horizontal, slide.labelInset)
            Circle()
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .frame(width: 44, height: 44)
                .shadow(color: .black.opacity(0.14), radius: 2, y: 1)
                .overlay { Image(.cancelChevron).foregroundStyle(Color(.stateError)) }
                .frame(width: CancelSlide.diameter)
                .offset(x: slide.offset)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.headline)
        .lineLimit(1)
        .minimumScaleFactor(0.3)
    }
}

// 每帧用实际剩余宽度布局整个按钮，图文与胶囊背景共用同一个中心。
private struct ReceiveActionLayout<CancelButton: View>: ViewModifier, Animatable {
    @Environment(\.layoutDirection) private var direction
    var animatableData: CGFloat
    @ViewBuilder let cancelButton: () -> CancelButton

    func body(content: Content) -> some View {
        content
            .padding(direction == .rightToLeft ? .trailing : .leading, (CancelSlide.diameter + 12) * animatableData)
            .overlay {
                if animatableData > 0 {
                    cancelButton()
                        .environment(\.layoutDirection, .leftToRight)
                        .scaleEffect(animatableData, anchor: .leading)
                        .transition(.identity)
                }
            }
    }
}
