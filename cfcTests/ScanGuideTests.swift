import SwiftUI
import Testing
@testable import cfc

@MainActor
struct ScanGuideTests {
    @Test
    func guideMatchesDesignWithinSquarePreview() {
        let bounds = ScanGuide.bounds(in: CGSize(width: 362, height: 362))
        #expect(bounds == CGRect(x: 43, y: 35, width: 276, height: 276))
    }

    @Test(arguments: [240, 280, 335, 362, 390, 400])
    func guideScalesWithPreview(side: CGFloat) {
        let bounds = ScanGuide.bounds(in: CGSize(width: side, height: side))
        #expect(abs(bounds.midX - side / 2) < 0.001)
        #expect(abs(bounds.midY / side - 173.0 / 362) < 0.001)
        #expect(bounds.width == bounds.height)
        #expect(abs(bounds.height / side - 276.0 / 362) < 0.001)
    }
}
