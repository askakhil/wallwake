import Testing
@testable import WallwakeCore

@Suite("LidMode")
struct LidModeTests {
    @Test("Disables sleep only when enabled and on AC")
    func policy() {
        #expect(LidModePolicy(enabled: true).shouldDisableSleep(onACPower: true))
        #expect(!LidModePolicy(enabled: true).shouldDisableSleep(onACPower: false))
        #expect(!LidModePolicy(enabled: false).shouldDisableSleep(onACPower: true))
        #expect(!LidModePolicy().shouldDisableSleep(onACPower: true))
    }

    @Test("Sudoers rule allows exactly the two pmset commands")
    func sudoers() {
        let rule = LidModeSetup.sudoersRule(user: "sam")
        #expect(rule == "sam ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 1, /usr/bin/pmset -a disablesleep 0\n")
    }

    @Test("Reads SleepDisabled from pmset output")
    func parse() {
        #expect(LidModeSetup.isSleepDisabled(pmsetOutput: "System-wide power settings:\n SleepDisabled\t\t1\nCurrently in use:\n sleep 1"))
        #expect(!LidModeSetup.isSleepDisabled(pmsetOutput: "System-wide power settings:\n SleepDisabled\t\t0\n"))
        #expect(!LidModeSetup.isSleepDisabled(pmsetOutput: "System-wide power settings:\n sleep 1\n"))
    }
}
