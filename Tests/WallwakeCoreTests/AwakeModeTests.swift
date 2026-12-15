import Testing
@testable import WallwakeCore

@Suite("AwakeMode")
struct AwakeModeTests {
    @Test("Round-trips through AwakePolicy", arguments: AwakeMode.allCases)
    func roundTrip(mode: AwakeMode) {
        #expect(AwakeMode(policy: mode.policy) == mode)
    }

    @Test("Off ignores the display flag")
    func offIgnoresDisplay() {
        #expect(AwakeMode(policy: AwakePolicy(enabled: false, keepDisplayAwake: false)) == .off)
    }

    @Test("Mac-only holds the system but not the display on AC")
    func macOnlyDecision() {
        #expect(AwakeMode.macOnly.policy.decision(onACPower: true) == AwakeDecision(holdSystemAwake: true, holdDisplayAwake: false))
    }

    @Test("Headlines match the pill wording")
    func headlines() {
        #expect(AwakeStatus.displayAwake.headline(onACPower: true, mode: .macAndScreen) == "● Awake: screen won't sleep or lock")
        #expect(AwakeStatus.systemAwakeOnly.headline(onACPower: true, mode: .macOnly) == "◐ Mac awake: screen can sleep and lock")
        #expect(AwakeStatus.sleepAllowed.headline(onACPower: false, mode: .macAndScreen) == "○ On battery: normal sleep")
        #expect(AwakeStatus.sleepAllowed.headline(onACPower: true, mode: .off) == "○ Wallwake off: normal sleep")
    }
}
