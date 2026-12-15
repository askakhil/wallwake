import Foundation
import IOKit.pwr_mgt
import OSLog
import WallwakeCore

@MainActor
final class AwakeEngine {
    static let systemReason = "Wallwake is keeping this Mac awake while on power"
    static let displayReason = "Wallwake is keeping the display awake while on power"

    private let log = Logger(subsystem: WallwakeInfo.bundleIdentifier, category: "engine")
    private var systemAssertion: IOPMAssertionID?
    private var displayAssertion: IOPMAssertionID?

    var holding: AwakeDecision {
        AwakeDecision(holdSystemAwake: systemAssertion != nil, holdDisplayAwake: displayAssertion != nil)
    }

    func apply(_ decision: AwakeDecision) {
        systemAssertion = update(
            systemAssertion, want: decision.holdSystemAwake,
            type: kIOPMAssertionTypePreventUserIdleSystemSleep, reason: Self.systemReason
        )
        displayAssertion = update(
            displayAssertion, want: decision.holdDisplayAwake,
            type: kIOPMAssertionTypePreventUserIdleDisplaySleep, reason: Self.displayReason
        )
    }

    private func update(_ current: IOPMAssertionID?, want: Bool, type: String, reason: String) -> IOPMAssertionID? {
        switch (want, current) {
        case (true, nil):
            var id = IOPMAssertionID(0)
            let result = IOPMAssertionCreateWithName(
                type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), reason as CFString, &id
            )
            guard result == kIOReturnSuccess else {
                log.error("Could not create \(type, privacy: .public) assertion: \(result)")
                return nil
            }
            log.info("Holding \(type, privacy: .public)")
            return id
        case (false, let id?):
            IOPMAssertionRelease(id)
            log.info("Released \(type, privacy: .public)")
            return nil
        default:
            return current
        }
    }
}
