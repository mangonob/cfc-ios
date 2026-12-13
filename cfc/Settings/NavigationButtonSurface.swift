import SwiftUI

extension View {
    func navigationButtonSurface() -> some View {
        modifier(NavigationButtonSurface())
    }
}

private struct NavigationButtonSurface: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .background {
                Capsule()
                    .fill(Color(uiColor: .secondarySystemGroupedBackground).opacity(reduceTransparency ? 1 : 0.94))
                    .background(.thinMaterial, in: .capsule)
                    .clipShape(.capsule)
                    .overlay { Capsule().strokeBorder(.white.opacity(0.8), lineWidth: 0.7) }
                    .shadow(color: .black.opacity(0.06), radius: 5, y: 2)
                    .shadow(color: .black.opacity(0.05), radius: 0.8, y: 0.4)
            }
            .contentShape(.capsule)
    }
}
