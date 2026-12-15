import Foundation

public struct MetricValues: Equatable, Sendable {
    public var onACPower = false
    public var adapterWatts: Int?
    public var systemWatts: Double?
    public var batteryPercent: Int?
    public var downloadBytesPerSecond: Double?
    public var uploadBytesPerSecond: Double?
    public var cpuPercent: Double?
    public var gpuPercent: Double?
    public var memoryUsedBytes: UInt64?
    public var temperatureCelsius: Double?

    public init() {}
}

public enum MetricFormat {
    public static func label(_ kind: MetricKind) -> String {
        switch kind {
        case .power: "PWR"
        case .battery: "BAT"
        case .download: "DN"
        case .upload: "UP"
        case .cpu: "CPU"
        case .gpu: "GPU"
        case .ram: "RAM"
        case .temp: "TMP"
        }
    }

    public static func value(_ kind: MetricKind, _ v: MetricValues) -> String {
        switch kind {
        case .power:
            if let watts = v.systemWatts { return String(format: "%.1f W", watts) }
            if v.onACPower, let adapter = v.adapterWatts { return "\(adapter) W in" }
            return "—"
        case .battery:
            return v.batteryPercent.map { "\($0)%" } ?? "—"
        case .download:
            return v.downloadBytesPerSecond.map(rate) ?? "—"
        case .upload:
            return v.uploadBytesPerSecond.map(rate) ?? "—"
        case .cpu:
            return v.cpuPercent.map(percent) ?? "—"
        case .gpu:
            return v.gpuPercent.map(percent) ?? "—"
        case .ram:
            return v.memoryUsedBytes.map { String(format: "%.1f GB", Double($0) / 1_073_741_824) } ?? "—"
        case .temp:
            return v.temperatureCelsius.map { String(format: "%.0f°C", $0) } ?? "—"
        }
    }

    public static func percent(_ value: Double) -> String {
        "\(Int(min(max(value, 0), 100).rounded()))%"
    }

    public static func rate(_ bytesPerSecond: Double) -> String {
        let value = max(bytesPerSecond, 0)
        switch value {
        case ..<1_000: return "0 KB/s"
        case ..<1_000_000: return String(format: "%.0f KB/s", value / 1_000)
        case ..<10_000_000: return String(format: "%.1f MB/s", value / 1_000_000)
        default: return String(format: "%.0f MB/s", value / 1_000_000)
        }
    }

    /// CPU busy % from two cumulative (busy, total) tick readings.
    public static func cpuPercent(previous: (busy: UInt64, total: UInt64), current: (busy: UInt64, total: UInt64)) -> Double? {
        guard current.total > previous.total, current.busy >= previous.busy else { return nil }
        return Double(current.busy - previous.busy) / Double(current.total - previous.total) * 100
    }

    /// Byte-counter delta that tolerates 32-bit interface counters wrapping.
    public static func counterDelta(previous: UInt64, current: UInt64) -> UInt64 {
        current >= previous ? current - previous : (current &+ (1 << 32)) &- previous
    }
}
