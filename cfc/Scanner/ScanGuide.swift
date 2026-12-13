import SwiftUI

struct ScanGuide: View {
    let locked: Bool

    var body: some View {
        GeometryReader { proxy in
            let bounds = Self.bounds(in: proxy.size)
            let scale = bounds.width / 276
            ZStack {
                Image(.guideOutline)
                    .resizable()
                    .frame(width: 281 * scale, height: 281 * scale)
                Image(locked ? .guideLocked : .guideIdle)
                    .resizable()
                    .frame(width: 280 * scale, height: 280 * scale)
                    .contentTransition(.opacity)
            }
            .position(x: bounds.midX, y: bounds.midY)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // 设计稿以 362 pt 正方形为基准，四角的中心比预览中心高 8 pt。
    static func bounds(in size: CGSize) -> CGRect {
        let scale = min(size.width, size.height) / 362
        let side = 276 * scale
        return CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2 - 8 * scale,
                      width: side, height: side)
    }
}
