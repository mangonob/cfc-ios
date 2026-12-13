import Foundation

struct Reception {
    private(set) var progress: TransferProgress?
    private(set) var isPaused = false
    private(set) var lastFrame: ContinuousClock.Instant?
    private var samples: [(time: ContinuousClock.Instant, bytes: Int)] = []

    var status: String {
        if isPaused { return "已暂停" }
        return progress == nil ? "等待识别" : "正在接收"
    }

    mutating func record(_ update: TransferProgress, at now: ContinuousClock.Instant = .now) {
        guard !isPaused else { return }
        if update.id != progress?.id { samples.removeAll() }
        progress = update
        lastFrame = now
        // 仅统计最近三秒新增的有效载荷。重复识别同一帧不能刷新估算。
        samples.removeAll { $0.time.duration(to: now) > .seconds(3) }
        if samples.last?.bytes != update.received {
            samples.append((now, update.received))
        }
    }

    mutating func togglePause() {
        guard progress != nil else { return }
        isPaused.toggle()
        resetTiming()
    }

    mutating func resetTiming() {
        samples.removeAll()
        lastFrame = nil
    }

    struct Estimate {
        let bytesPerSecond: Double
        let secondsRemaining: Int
    }

    func estimate(at now: ContinuousClock.Instant = .now) -> Estimate? {
        guard !isPaused, let progress, progress.received < progress.total,
              let first = samples.first, let last = samples.last,
              last.time.duration(to: now) < .seconds(3) else { return nil }
        let elapsed = first.time.duration(to: last.time)
        guard elapsed >= .milliseconds(500), last.bytes > first.bytes else { return nil }
        let speed = Double(last.bytes - first.bytes) / (elapsed / .seconds(1))
        let remaining = Double(progress.total - progress.received) / speed
        return Estimate(bytesPerSecond: speed, secondsRemaining: Int(remaining.rounded(.up)))
    }
}
