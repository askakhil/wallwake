import AppKit
import WallwakeCore

/// Samples only the enabled stats once a second; pauses while the displays sleep.
@MainActor
final class MetricsSampler {
    var onSample: ((MetricValues) -> Void)?
    var enabled: Set<MetricKind> = Set(MetricKind.allCases)
    private(set) var values = MetricValues()

    private var timer: Timer?
    private var lastCPU: (busy: UInt64, total: UInt64)?
    private var lastNet: (received: UInt64, sent: UInt64, at: Date)?
    private lazy var temperature = TemperatureReader()

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.pause() }
        }
        center.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.resume() }
        }
        resume()
    }

    private func resume() {
        guard timer == nil else { return }
        sample()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.sample() }
        }
        timer?.tolerance = 0.2
    }

    private func pause() {
        timer?.invalidate()
        timer = nil
        lastNet = nil
    }

    func sample() {
        var next = values
        if enabled.contains(.cpu), let ticks = SystemMetrics.cpuTicks() {
            if let lastCPU { next.cpuPercent = MetricFormat.cpuPercent(previous: lastCPU, current: ticks) ?? next.cpuPercent }
            lastCPU = ticks
        }
        if enabled.contains(.ram) { next.memoryUsedBytes = SystemMetrics.memoryUsedBytes() }
        if enabled.contains(.gpu) { next.gpuPercent = SystemMetrics.gpuPercent() }
        if enabled.contains(.power) { next.systemWatts = SystemMetrics.systemWatts() }
        if enabled.contains(.temp) { next.temperatureCelsius = temperature?.celsius() }
        if enabled.contains(.download) || enabled.contains(.upload) {
            let now = Date()
            let bytes = SystemMetrics.networkBytes()
            if let lastNet {
                let seconds = max(now.timeIntervalSince(lastNet.at), 0.1)
                next.downloadBytesPerSecond = Double(MetricFormat.counterDelta(previous: lastNet.received, current: bytes.received)) / seconds
                next.uploadBytesPerSecond = Double(MetricFormat.counterDelta(previous: lastNet.sent, current: bytes.sent)) / seconds
            }
            lastNet = (bytes.received, bytes.sent, now)
        }
        values = next
        onSample?(next)
    }
}
