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

    @Test("On battery needs the opt-in and stops after the limit")
    func battery() {
        let off = LidModePolicy(enabled: true)
        #expect(!off.shouldDisableSleep(onACPower: false))
        let on = LidModePolicy(enabled: true, allowOnBattery: true)
        #expect(on.shouldDisableSleep(onACPower: false, batteryElapsed: 0))
        #expect(on.shouldDisableSleep(onACPower: false, batteryElapsed: 3599))
        #expect(!on.shouldDisableSleep(onACPower: false, batteryElapsed: 3600))
        #expect(on.shouldDisableSleep(onACPower: true, batteryElapsed: 99999))
        #expect(!LidModePolicy(enabled: false, allowOnBattery: true).shouldDisableSleep(onACPower: false))
    }

    @Test("Countdown only on battery with a finite limit")
    func remaining() {
        let p = LidModePolicy(enabled: true, allowOnBattery: true)
        #expect(p.remaining(onACPower: false, batteryElapsed: 600) == 3000)
        #expect(p.remaining(onACPower: true, batteryElapsed: 600) == nil)
        #expect(p.remaining(onACPower: false, batteryElapsed: 9999) == 0)
        #expect(LidModePolicy(enabled: true, allowOnBattery: true, batteryLimit: .infinity).remaining(onACPower: false, batteryElapsed: 1) == nil)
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
