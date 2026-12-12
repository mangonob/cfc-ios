import SwiftUI
import Testing
@testable import cfc

@MainActor
struct ScanGuideTests {
    @Test(arguments: [
        CGSize(width: 393, height: 852),
        CGSize(width: 375, height: 667),
        CGSize(width: 852, height: 393),
        CGSize(width: 667, height: 375),
        CGSize(width: 512, height: 512),
    ])
    func guideStaysCenteredAndSquare(size: CGSize) {
        let bounds = ScanGuide.path(in: size).boundingRect
        #expect(bounds.midX == size.width / 2)
        #expect(bounds.midY == size.height / 2)
        #expect(bounds.width == bounds.height)
        #expect(bounds.height == min(size.width, size.height) * 15 / 16)
    }

    @Test
    func guideLeavesTheCenterOpen() {
        let path = ScanGuide.path(in: CGSize(width: 400, height: 800))
        let stroke = path.strokedPath(StrokeStyle(lineWidth: 4))
        #expect(stroke.contains(CGPoint(x: 20, y: 212.5)))
        #expect(!stroke.contains(CGPoint(x: 200, y: 212.5)))
        #expect(!stroke.contains(CGPoint(x: 200, y: 400)))
    }
}
