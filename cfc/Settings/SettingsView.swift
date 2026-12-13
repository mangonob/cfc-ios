import SwiftUI

struct SettingsView: View {
    @Binding var theme: AppTheme
    @Binding var language: AppLanguage
    let close: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var showingLanguages = false

    var body: some View {
        page("设置", back: close) {
            VStack(alignment: .leading, spacing: 0) {
                Text("主题")
                    .font(.subheadline.weight(.medium))
                    .frame(minHeight: 20)
                    .foregroundStyle(Color(.textSecondary))
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 16)
                    .padding(.top, 36)
                    .padding(.bottom, 10)
                options(AppTheme.allCases, selected: theme) { choice in
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) {
                        theme = choice
                    }
                } label: { Text($0.title) }

                Button { showingLanguages = true } label: {
                    HStack(spacing: 5) {
                        Text("语言")
                        Spacer(minLength: 0)
                        languageLabel(language)
                            .foregroundStyle(Color(.textSecondary))
                            .multilineTextAlignment(.trailing)
                        Image(.settingsDisclosure)
                            .flipsForRightToLeftLayoutDirection(true)
                            .foregroundStyle(Color(.textSecondary))
                            .accessibilityHidden(true)
                    }
                    .settingsRow()
                }
                .buttonStyle(.plain)
                .settingsGroup()
                .padding(.top, 28)
            }
        }
        .allowsHitTesting(!showingLanguages)
        .accessibilityHidden(showingLanguages)
        .overlay {
            ZStack {
                if showingLanguages {
                    page("语言", back: { showingLanguages = false }) {
                        options(AppLanguage.allCases, selected: language) { choice in
                            language = choice
                            showingLanguages = false
                        } label: { languageLabel($0) }
                        .padding(.top, 24)
                    }
                    .transition(.move(edge: .trailing))
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.24), value: showingLanguages)
        }
    }

    private func languageLabel(_ choice: AppLanguage) -> Text {
        if let name = choice.nativeName { return Text(verbatim: name) }
        return Text("language.system")
    }

    private func page<Content: View>(
        _ title: LocalizedStringKey, back: @escaping () -> Void, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        GeometryReader { proxy in
            let height = proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom
            let top = max(0, (height < 760 ? 20 : 60) - proxy.safeAreaInsets.top)
            VStack(spacing: 0) {
                ZStack(alignment: .leading) {
                    Text(title)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 52)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)
                    Button(action: back) {
                        Image(.settingsBack)
                            .flipsForRightToLeftLayoutDirection(true)
                            .frame(width: 44, height: 44)
                            .navigationButtonSurface()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("返回")
                }
                .padding(.horizontal, 20)

                ScrollView {
                    content()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .padding(.top, top)
            // 文案直接替换，页面的滑动转场由外层独立控制。
            .contentTransition(.identity)
            .transaction(value: language) { transaction in
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        .background {
            Color(uiColor: .systemGroupedBackground)
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.6 : 0.26), radius: 12)
                .ignoresSafeArea()
        }
        .accessibilityAction(.escape, back)
        .modifier(SwipeBack(back: back))
    }

    private func options<Choice: Hashable, Label: View>(
        _ choices: [Choice], selected: Choice, select: @escaping (Choice) -> Void,
        @ViewBuilder label: @escaping (Choice) -> Label
    ) -> some View {
        VStack(spacing: 0) {
            ForEach(choices, id: \.self) { choice in
                Button { select(choice) } label: {
                    HStack(spacing: 8) {
                        label(choice)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        if choice == selected {
                            Image(.settingsCheck)
                                .foregroundStyle(Color(.actionPrimary))
                                .accessibilityHidden(true)
                        }
                    }
                    .settingsRow()
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(choice == selected ? .isSelected : [])
                .overlay(alignment: .bottom) {
                    if choice != choices.last {
                        Color(uiColor: .opaqueSeparator)
                            .frame(height: 0.5)
                            .padding(.leading, 18)
                    }
                }
            }
        }
        .settingsGroup()
    }
}

private extension View {
    func settingsRow() -> some View {
        font(.body)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .frame(minHeight: 54)
            .contentShape(.rect)
    }

    func settingsGroup() -> some View {
        background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 26))
    }
}
