import Foundation
import Testing
@testable import cfc

@MainActor
struct ReceptionTests {
    private let start = ContinuousClock.now

    @Test
    func waitingCannotPause() {
        var reception = Reception()
        reception.togglePause()
        #expect(!reception.isPaused)
        #expect(reception.status == "等待识别")
        #expect(reception.estimate() == nil)
    }

    @Test(arguments: [false, true])
    func modeSwitchCannotDiscardActiveTransfer(paused: Bool) {
        var scanner = ScannerState()
        let progress = TransferProgress(id: 7, received: 10, total: 20)
        scanner.handle(.progress(.mini, progress))
        if paused { scanner.togglePause() }
        let feedID = scanner.feed.id
        #expect(!scanner.canSwitchMode)

        scanner.toggleMode()

        #expect(scanner.feed.id == feedID)
        #expect(scanner.mode == .mini)
        #expect(scanner.reception.progress == progress)
        #expect(scanner.reception.isPaused == paused)
    }

    @Test
    func modeSwitchWorksWhileWaitingAndAfterExport() {
        var scanner = ScannerState()
        #expect(scanner.canSwitchMode)
        scanner.toggleMode()
        #expect(scanner.mode == .standard)
        scanner.toggleMode()
        #expect(scanner.mode == nil)

        scanner.handle(.progress(.micro, .init(id: 3, received: 10, total: 20)))
        scanner.togglePause()
        scanner.togglePause()
        scanner.toggleMode()
        #expect(scanner.mode == .micro)

        scanner.handle(.received(3, .micro, ReceivedFile(name: "test.bin", data: Data([1]))))
        scanner.finishExport()
        #expect(scanner.canSwitchMode)
        #expect(scanner.mode == nil)
        scanner.toggleMode()
        #expect(scanner.mode == .micro)
    }

    @Test
    func queuedProgressCannotAdvancePausedReception() {
        var reception = Reception()
        let initial = TransferProgress(id: 1, received: 100, total: 500)
        reception.record(initial)
        reception.togglePause()
        reception.record(.init(id: 1, received: 200, total: 500))
        #expect(reception.progress == initial)
        #expect(reception.lastFrame == nil)
    }

    @Test
    func lastBlockDuringPauseWaitsForResumeBeforeOpeningExporter() {
        var scanner = ScannerState()
        scanner.handle(.progress(.micro, .init(id: 7, received: 10, total: 20)))
        scanner.togglePause()
        let file = ReceivedFile(name: "finished.bin", data: Data([1, 2, 3]))
        scanner.handle(.received(7, .micro, file))
        #expect(!scanner.exporting)
        #expect(scanner.received == nil)
        #expect(scanner.request(active: true) == .preview)

        scanner.togglePause()
        #expect(scanner.exporting)
        #expect(scanner.received?.data == file.data)
        scanner.finishExport()
        #expect(!scanner.exporting)
        #expect(scanner.reception.progress == nil)
        #expect(scanner.request(active: false) == .suspend)
        #expect(scanner.request(active: true) == .scan(scanner.feed.id))
    }

    @Test
    func pausePreservesProgressAndExcludesTimeUntilNewSamples() throws {
        var reception = Reception()
        reception.record(.init(id: 1, received: 5_060_000, total: 8_000_000), at: start)
        let update = TransferProgress(id: 1, received: 5_120_000, total: 8_000_000)
        reception.record(update, at: start + .seconds(1))
        let estimate = try #require(reception.estimate(at: start + .seconds(1)))
        #expect(estimate.bytesPerSecond == 60_000)
        #expect(estimate.secondsRemaining == 48)
        #expect(reception.progress?.fraction == 0.64)

        reception.togglePause()
        #expect(reception.status == "已暂停")
        #expect(reception.progress == update)
        #expect(reception.estimate(at: start + .seconds(1)) == nil)
        #expect(reception.lastFrame == nil)
        reception.togglePause()
        #expect(reception.status == "正在接收")
        #expect(reception.progress == update)
        reception.record(update, at: start + .seconds(60))
        #expect(reception.estimate(at: start + .seconds(60)) == nil)
        reception.record(.init(id: 1, received: 5_200_000, total: 8_000_000), at: start + .seconds(61))
        #expect(reception.estimate(at: start + .seconds(61))?.bytesPerSecond == 80_000)
    }

    @Test
    func repeatedFramesStallsAndNewStreamsDoNotReuseSpeed() {
        var reception = Reception()
        let update = TransferProgress(id: 1, received: 1_000, total: 10_000)
        reception.record(update, at: start)
        reception.record(update, at: start + .seconds(1))
        #expect(reception.estimate(at: start + .seconds(1)) == nil)
        reception.record(.init(id: 1, received: 2_000, total: 10_000), at: start + .seconds(2))
        #expect(reception.estimate(at: start + .seconds(2))?.bytesPerSecond == 500)
        #expect(reception.estimate(at: start + .seconds(5)) == nil)
        reception.record(.init(id: 2, received: 3_000, total: 12_000), at: start + .seconds(5))
        #expect(reception.estimate(at: start + .seconds(5)) == nil)
    }
}
