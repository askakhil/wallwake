import Testing
@testable import WallwakeCore

@Suite("AwakePolicy")
struct AwakePolicyTests {
    @Test("Holds system and display awake on AC power")
    func holdsBothOnAC() {
        let decision = AwakePolicy().decision(onACPower: true)
        #expect(decision == AwakeDecision(holdSystemAwake: true, holdDisplayAwake: true))
    }

    @Test("Releases everything on battery")
    func releasesOnBattery() {
        #expect(AwakePolicy().decision(onACPower: false) == .release)
    }

    @Test("Releases everything when disabled, even on AC")
    func releasesWhenDisabled() {
        #expect(AwakePolicy(enabled: false).decision(onACPower: true) == .release)
    }

    @Test("Lets the display sleep when display hold is off")
    func systemOnlyWhenDisplayHoldOff() {
        let decision = AwakePolicy(keepDisplayAwake: false).decision(onACPower: true)
        #expect(decision == AwakeDecision(holdSystemAwake: true, holdDisplayAwake: false))
    }

    @Test("Lid-closed mode on battery holds system and display")
    func lidModeOnBattery() {
        let p = AwakePolicy()
        #expect(p.decision(onACPower: false, lidModeActive: true) == AwakeDecision(holdSystemAwake: true, holdDisplayAwake: true))
        #expect(p.decision(onACPower: false, lidModeActive: false) == .release)
        #expect(p.decision(onACPower: false, lidModeActive: true, lidAllowsLock: true) == AwakeDecision(holdSystemAwake: true, holdDisplayAwake: false))
        #expect(p.decision(onACPower: true, lidModeActive: true, lidAllowsLock: true) == AwakeDecision(holdSystemAwake: true, holdDisplayAwake: true))
    }
}
