import AppKit
import WallwakeCore

struct HolderBadge: Identifiable, Equatable {
    let id: Int32
    let name: String
    let icon: NSImage
    let holdsDisplay: Bool
}

struct OverlayState {
    var status: AwakeStatus = .sleepAllowed
    var mode: AwakeMode = .macAndScreen
    var wallwakeHolding = false
    var lidClosedActive = false
    var lidFailing = false
    var badges: [HolderBadge] = []
    var metrics = MetricValues()
    var modules = ModuleConfig.default

    mutating func update(power: PowerMonitor.Reading, holding: AwakeDecision, snapshot: AssertionSnapshot, mode: AwakeMode) {
        status = snapshot.status(wallwake: holding)
        self.mode = mode
        wallwakeHolding = holding.holdDisplayAwake || holding.holdSystemAwake
        metrics.onACPower = power.onACPower
        metrics.adapterWatts = power.adapterWatts
        metrics.batteryPercent = power.batteryPercent
        badges = snapshot.holders.compactMap { holder in
            guard let app = NSRunningApplication(processIdentifier: holder.pid),
                  app.bundleURL?.pathExtension == "app",
                  app.bundleIdentifier != WallwakeInfo.bundleIdentifier,
                  let icon = app.icon else { return nil }
            return HolderBadge(id: holder.pid, name: app.localizedName ?? holder.processName, icon: icon, holdsDisplay: holder.holdsDisplay)
        }
    }

    mutating func update(metrics sample: MetricValues) {
        let power = (metrics.onACPower, metrics.adapterWatts, metrics.batteryPercent)
        metrics = sample
        (metrics.onACPower, metrics.adapterWatts, metrics.batteryPercent) = power
    }
}
