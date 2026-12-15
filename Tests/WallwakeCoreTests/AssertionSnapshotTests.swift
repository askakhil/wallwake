import Testing
@testable import WallwakeCore

@Suite("AssertionSnapshot")
struct AssertionSnapshotTests {
    // Records captured from `pmset -g assertions` on an M1 Pro, 2026-12-15.
    static let observed: [AssertionRecord] = [
        .init(pid: 18522, processName: "Google Chrome", type: "NoDisplaySleepAssertion", name: "Blink Wake Lock"),
        .init(pid: 413, processName: "WindowServer", type: "UserIsActive", name: "com.apple.iohideventsystem.queue.tickle"),
        .init(pid: 1878, processName: "Muse", type: "PreventUserIdleSystemSleep", name: "Muse is set to keep this Mac awake"),
        .init(pid: 355, processName: "powerd", type: "PreventUserIdleSystemSleep", name: "Powerd - Prevent sleep while display is on"),
        .init(pid: 355, processName: "powerd", type: "InternalPreventDisplaySleep", name: "com.apple.powermanagement.delayDisplayOff"),
        .init(pid: 86689, processName: "Claude", type: "NoIdleSleepAssertion", name: "Electron"),
    ]

    @Test("Keeps app holders, drops system daemons and non-sleep types")
    func filtersObserved() {
        let snapshot = AssertionSnapshot(records: Self.observed)
        #expect(snapshot.holders.map(\.processName) == ["Google Chrome", "Claude", "Muse"])
        #expect(snapshot.holders.first?.kinds == [.display])
    }

    @Test("Merges several assertions from one process")
    func mergesPerProcess() {
        let snapshot = AssertionSnapshot(records: [
            .init(pid: 7, processName: "Player", type: "PreventUserIdleSystemSleep", name: "playing"),
            .init(pid: 7, processName: "Player", type: "PreventUserIdleDisplaySleep", name: "video"),
            .init(pid: 7, processName: "Player", type: "PreventUserIdleDisplaySleep", name: "video"),
        ])
        #expect(snapshot.holders.count == 1)
        #expect(snapshot.holders[0].kinds == [.system, .display])
        #expect(snapshot.holders[0].reasons == ["playing", "video"])
    }

    @Test("Skips released assertions and our own process")
    func skipsReleasedAndSelf() {
        let snapshot = AssertionSnapshot(records: [
            .init(pid: 1, processName: "Old", type: "PreventUserIdleSystemSleep", name: "", level: 0),
            .init(pid: 2, processName: "Wallwake", type: "PreventUserIdleDisplaySleep", name: "ours"),
        ], ownPID: 2)
        #expect(snapshot.holders.isEmpty)
    }

    @Test("Status: Muse and Claude alone still let the screen lock")
    func systemOnlyStatus() {
        let snapshot = AssertionSnapshot(records: Self.observed.filter { $0.processName != "Google Chrome" })
        #expect(snapshot.status() == .systemAwakeOnly)
    }

    @Test("Status: Wallwake's display hold makes it display-awake")
    func wallwakeDisplayStatus() {
        let snapshot = AssertionSnapshot(holders: [])
        #expect(snapshot.status(wallwake: AwakePolicy().decision(onACPower: true)) == .displayAwake)
        #expect(snapshot.status(wallwake: .release) == .sleepAllowed)
    }

    @Test("Status: another app's display hold counts")
    func otherDisplayStatus() {
        #expect(AssertionSnapshot(records: Self.observed).status() == .displayAwake)
    }
}
