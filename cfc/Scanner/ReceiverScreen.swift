import SwiftUI

struct ReceiverScreen<Preview: View>: View {
    let reception: Reception
    let mode: CimbarMode?
    let lastMode: CimbarMode
    let canSwitchMode: Bool
    let toggleMode: () -> Void
    let openSettings: () -> Void
    let togglePause: () -> Void
    let cancelReception: () -> Void
    @ViewBuilder let preview: () -> Preview

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let insets = proxy.safeAreaInsets
            let height = proxy.size.height + insets.top + insets.bottom
            let compact = height < 760
            let top = max(0, (compact ? 20 : 60) - insets.top)
            let bottom = max(12, (compact ? 24 : 57) - insets.bottom)
            let available = proxy.size.height - top - bottom
            // 默认字号下，为标题、进度卡、主操作与最小间距预留 352 pt。
            let side = min(proxy.size.width - 40, max(240, available - 352))

            ScrollView {
                VStack(spacing: 0) {
                    header
                        .contentTransition(.identity)
                        .transaction(value: mode) { transaction in
                            transaction.animation = nil
                            transaction.disablesAnimations = true
                        }
                        .padding(.bottom, 16)

                    preview()
                        .frame(width: side, height: side)
                        .background(.black)
                        .clipShape(.rect(cornerRadius: 28))
                        .contentTransition(.opacity)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.20), value: reception.progress != nil)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: reception.isPaused)
                        .padding(.bottom, 20)

                    TimelineView(.animation(minimumInterval: 1, paused: reception.lastFrame == nil)) { _ in
                        ReceptionCard(reception: reception)
                    }
                    Spacer(minLength: 20)
                    action
                }
                .frame(minHeight: available)
                .padding(.horizontal, 20)
                .padding(.top, top)
                .padding(.bottom, bottom)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Color(uiColor: .systemGroupedBackground))
        }
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                title
                Spacer(minLength: 0)
                headerActions
            }
            VStack(alignment: .leading, spacing: 8) {
                title
                headerActions
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 44)
    }

    private var title: some View {
        Text("接收文件")
            .font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
    }

    private var headerActions: some View {
        HStack(spacing: 8) {
            modeButton
            Button(action: openSettings) {
                Image(.settingsMore)
                    .frame(width: 44, height: 44)
                    .navigationButtonSurface()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("设置")
        }
        .disabled(!canSwitchMode)
    }

    private var modeButton: some View {
        Button(action: toggleMode) {
            HStack(spacing: 7) {
                Image(mode == nil ? .modeAuto : .modeLock)
                    .accessibilityHidden(true)
                Group {
                    if let mode {
                        Text("\(mode.label) 模式")
                    } else {
                        Text("自动")
                    }
                }
                .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .navigationButtonSurface()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mode == nil ? Text("锁定模式 \(lastMode.label)") : Text("恢复自动识别"))
        .accessibilityValue(mode.map { Text(verbatim: $0.label) } ?? Text("自动"))
    }

    private var action: some View {
        Button(action: togglePause) {
            HStack(spacing: 8) {
                Image(reception.isPaused ? .resumeTransfer : .pauseTransfer)
                    .accessibilityHidden(true)
                Text(reception.isPaused ? LocalizedStringKey("继续接收") : "暂停接收")
                    .font(.headline)
            }
            // 仅阻止标签继承按压动画，背景仍由按钮样式响应按下和松开。
            .contentTransition(.identity)
            .transaction { transaction in
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
            .padding(.vertical, typeSize.isAccessibilitySize ? 12 : 0)
            .frame(maxWidth: .infinity, minHeight: 52)
        }
        .buttonStyle(ReceiveActionStyle())
        .disabled(reception.progress == nil)
        .modifier(CancelReceptionControl(isPaused: reception.isPaused, cancel: cancelReception))
    }
}

private struct ReceiveActionStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let fill = configuration.isPressed ? Color(.actionPressed) : Color(.actionPrimary)
        configuration.label
            .foregroundStyle(isEnabled ? Color(uiColor: .systemBackground) : Color(.textMuted))
            .background(isEnabled ? fill : Color(uiColor: .systemGray5), in: .capsule)
            .contentShape(.capsule)
    }
}
