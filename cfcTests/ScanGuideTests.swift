import SwiftUI
import Testing
@testable import cfc

@MainActor
struct ScanGuideTests {
    @Test(arguments: [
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
        let path = ScanGuide.path(in: CGSize(width: 800, height: 400))
        let stroke = path.strokedPath(StrokeStyle(lineWidth: 4))
        #expect(stroke.contains(CGPoint(x: 220, y: 12.5)))
        #expect(!stroke.contains(CGPoint(x: 400, y: 12.5)))
        #expect(!stroke.contains(CGPoint(x: 400, y: 200)))
    }
}
