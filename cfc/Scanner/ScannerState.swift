import Foundation

struct ScannerState {
    enum Request: Equatable {
        case scan(UUID), preview, suspend, stop
    }

    private(set) var feed = CameraFeed(mode: nil, previousID: 0)
    private(set) var mode: CimbarMode?
    private(set) var lastMode = CimbarMode.standard
    private(set) var reception = Reception()
    private(set) var received: ReceivedFile?
    private var pendingEvent: ScanEvent?
    var exporting = false
    var failure: TransferFailure?
    private(set) var showingSettings = false

    var canSwitchMode: Bool {
        // 暂停和暂时丢失信号都会保留进度，不能在此时重建解码器。
        reception.progress == nil && received == nil
    }

    func request(active: Bool) -> Request {
        guard received == nil, failure == nil else { return .stop }
        guard active, !showingSettings else { return .suspend }
        return reception.isPaused ? .preview : .scan(feed.id)
    }

    mutating func toggleMode() {
        guard canSwitchMode else { return }
        reset(mode: mode == nil ? lastMode : nil)
    }

    mutating func openSettings() {
        guard canSwitchMode else { return }
        showingSettings = true
    }

    mutating func closeSettings() {
        showingSettings = false
        consumePendingEvent()
    }

    mutating func togglePause() {
        reception.togglePause()
        consumePendingEvent()
    }

    private mutating func consumePendingEvent() {
        guard !showingSettings, !reception.isPaused, let event = pendingEvent else { return }
        pendingEvent = nil
        handle(event)
    }

    mutating func cancelReception() {
        guard reception.isPaused else { return }
        reset()
    }

    mutating func resetTiming() {
        reception.resetTiming()
    }

    mutating func handle(_ event: ScanEvent) {
        // 进入设置或暂停时可能仍有一帧在解码，回到接收状态再处理。
        guard !showingSettings, !reception.isPaused else {
            pendingEvent = event
            return
        }
        switch event {
        case let .progress(detected, progress):
            lastMode = detected
            mode = detected
            reception.record(progress)
        case let .received(_, detected, file):
            lastMode = detected
            received = file
            exporting = true
        case let .failed(id, error):
            reset(mode: mode, previousID: id)
            failure = error
        }
    }

    mutating func finishExport() {
        guard received != nil else { return }
        received = nil
        exporting = false
        // 保存和取消都开启新一轮，允许再次读取仍在播放的同一组码。
        reset()
    }

    private mutating func reset(mode: CimbarMode? = nil, previousID: UInt32 = 0) {
        self.mode = mode
        reception = Reception()
        pendingEvent = nil
        feed = CameraFeed(mode: mode, previousID: previousID)
    }
}
