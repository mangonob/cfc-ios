import CoreGraphics
import Foundation
import Testing
@testable import cfc

@MainActor
struct CancelSlideTests {
    @Test
    func touchDownShowsSliderWithoutWaitingForMovement() {
        var press = CancelSlide.Press()
        #expect(press.slide == nil)
        let cancelledOnPress = press.handle(.began(40), width: 362)
        #expect(!cancelledOnPress)
        #expect(press.slide?.offset == 0)
        let cancelledOnTap = press.handle(.ended(40), width: 362)
        #expect(!cancelledOnTap)
        #expect(press.slide == nil)
    }

    @Test
    func onlyReleasingInsideConfirmationZoneCancels() {
        var press = CancelSlide.Press()
        for release in [CGFloat(180), 288] {
            let cancelledOnPress = press.handle(.began(40), width: 362)
            let cancelledOnDrag = press.handle(.moved(300), width: 362)
            #expect(!cancelledOnPress && !cancelledOnDrag)
            #expect(press.slide?.isReady == true)
            let cancelledOnRelease = press.handle(.ended(release), width: 362)
            #expect(cancelledOnRelease == (release == 288))
            #expect(press.slide == nil)
        }
    }

    @Test
    func interruptedTouchCannotFinishOrReopenSlider() {
        var press = CancelSlide.Press()
        let events: [CancelSlide.Touch] = [.began(40), .moved(300), .cancelled, .moved(310), .ended(310)]
        for (index, event) in events.enumerated() {
            let didCancel = press.handle(event, width: 362)
            #expect(!didCancel)
            if index >= 2 { #expect(press.slide == nil) }
        }
    }

    @Test
    func releaseUsesActualPositionOnDesignTrack() {
        #expect(CancelSlide(width: 362, translation: -50).offset == 0)
        #expect(!CancelSlide(width: 362, translation: 0).isReady)
        #expect(!CancelSlide(width: 362, translation: 247.9).isReady)
        #expect(CancelSlide(width: 362, translation: 248).isReady)
        #expect(CancelSlide(width: 362, translation: 400).offset == 310)
        #expect(!CancelSlide(width: 362, translation: 155).isReady)
    }

    @Test(arguments: [52, 280, 335, 362, 390])
    func thresholdScalesWithAvailableTravel(width: CGFloat) {
        let boundary = (width - 52) * 0.8
        #expect(!CancelSlide(width: width, translation: boundary - 1).isReady)
        #expect(CancelSlide(width: width, translation: boundary).isReady == (width > 52))
    }

    @Test(arguments: [280, 335, 362, 390])
    func sliderKeepsClearOfLargeText(width: CGFloat) {
        let travel = width - CancelSlide.diameter
        let start = CancelSlide(width: width, translation: 0)
        #expect(start.hintOpacity == 1)
        let atLabel = CancelSlide(width: width, translation: start.labelInset - CancelSlide.diameter)
        #expect(atLabel.hintOpacity == 0)
        let ready = CancelSlide(width: width, translation: travel * 0.8)
        #expect(ready.offset - (width - ready.labelInset) >= 8)
    }

    @Test
    func onlyPausedReceptionCanBeCancelled() {
        var scanner = ScannerState()
        let id = scanner.feed.id
        scanner.cancelReception()
        #expect(scanner.feed.id == id)
        let progress = TransferProgress(id: 9, received: 40, total: 100)
        scanner.handle(.progress(.mini, progress))
        scanner.cancelReception()
        #expect(scanner.reception.progress == progress)
        #expect(scanner.feed.id == id)

        scanner.togglePause()
        scanner.handle(.received(9, .mini, ReceivedFile(name: "old", data: Data([1]))))
        scanner.cancelReception()
        #expect(scanner.feed.id != id)
        #expect(scanner.mode == nil)
        #expect(scanner.lastMode == .mini)
        #expect(scanner.reception.progress == nil)
        #expect(!scanner.reception.isPaused)
        #expect(scanner.canSwitchMode)
        #expect(scanner.request(active: true) == .scan(scanner.feed.id))
        scanner.handle(.progress(.standard, .init(id: 10, received: 1, total: 2)))
        scanner.togglePause()
        scanner.togglePause()
        #expect(scanner.received == nil)
        #expect(!scanner.exporting)
    }
}
