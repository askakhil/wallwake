import Foundation
import IOKit.pwr_mgt
import WallwakeCore

@MainActor
final class AssertionScanner {
    private(set) var snapshot = AssertionSnapshot(holders: [])
    var onChange: ((AssertionSnapshot) -> Void)?
    private var timer: Timer?

    func start(interval: TimeInterval = 2) {
        scan()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.scan() }
        }
        timer?.tolerance = interval / 4
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func scan() {
        let latest = AssertionSnapshot(records: Self.readRecords(), ownPID: ProcessInfo.processInfo.processIdentifier)
        guard latest != snapshot else { return }
        snapshot = latest
        onChange?(latest)
    }

    nonisolated static func readRecords() -> [AssertionRecord] {
        var unmanaged: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&unmanaged) == kIOReturnSuccess,
              let byProcess = unmanaged?.takeRetainedValue() as? [Int: [[String: Any]]] else { return [] }
        return byProcess.flatMap { pid, assertions in
            assertions.map { assertion in
                AssertionRecord(
                    pid: Int32(truncatingIfNeeded: pid),
                    processName: assertion["Process Name"] as? String ?? "pid \(pid)",
                    type: assertion["AssertType"] as? String ?? "",
                    name: assertion["AssertName"] as? String ?? "",
                    level: assertion["AssertLevel"] as? Int ?? 255
                )
            }
        }
    }
}
