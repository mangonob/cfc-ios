import SwiftUI

struct ScanGuide: View {
    var color: Color = .white

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let corners = Self.path(in: geometry.size)
            corners.stroke(.black, lineWidth: side * 3 / 256)
            corners.stroke(color, lineWidth: side / 128)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // 沿用 cfc 0.6.8 的短边比例，让四角始终围成居中的正方形。
    static func path(in size: CGSize) -> Path {
        let side = min(size.width, size.height)
        let radius = side / 2 - side / 32
        let length = side / 16
        return Path { path in
            for dx: CGFloat in [-1, 1] {
                for dy: CGFloat in [-1, 1] {
                    let x = size.width / 2 + dx * radius
                    let y = size.height / 2 + dy * radius
                    path.move(to: CGPoint(x: x - dx * length, y: y))
                    path.addLine(to: CGPoint(x: x, y: y))
                    path.addLine(to: CGPoint(x: x, y: y - dy * length))
                }
            }
        }
    }
}

#Preview("取景框", traits: .portrait) {
    ScanGuide().background(.black).ignoresSafeArea()
}
