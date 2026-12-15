import AppKit
import Observation
import WallwakeCore

struct HolderBadge: Identifiable, Equatable {
    let id: Int32
    let name: String
    let icon: NSImage
    let holdsDisplay: Bool
}

@MainActor
@Observable
final class OverlayModel {
    var status: AwakeStatus = .sleepAllowed
    var wallwakeHolding = false
    var onACPower = false
    var adapterWatts: Int?
    var batteryPercent: Int?
    var badges: [HolderBadge] = []

    func update(power: PowerMonitor.Reading, holding: AwakeDecision, snapshot: AssertionSnapshot) {
        status = snapshot.status(wallwake: holding)
        wallwakeHolding = holding.holdDisplayAwake || holding.holdSystemAwake
        onACPower = power.onACPower
        adapterWatts = power.adapterWatts
        batteryPercent = power.batteryPercent
        badges = snapshot.holders.compactMap { holder in
            guard let app = NSRunningApplication(processIdentifier: holder.pid),
                  app.bundleURL?.pathExtension == "app",
                  app.bundleIdentifier != WallwakeInfo.bundleIdentifier,
                  let icon = app.icon else { return nil }
            return HolderBadge(
                id: holder.pid,
                name: app.localizedName ?? holder.processName,
                icon: icon,
                holdsDisplay: holder.holdsDisplay
            )
        }
    }
}
