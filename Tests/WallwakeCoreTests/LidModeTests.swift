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
        let on = LidModePolicy(enabled: true, allowOnBattery: true, batteryLimit: 3600)
        #expect(on.shouldDisableSleep(onACPower: false, idle: 0))
        #expect(on.shouldDisableSleep(onACPower: false, idle: 3599))
        #expect(!on.shouldDisableSleep(onACPower: false, idle: 3600))
        #expect(on.shouldDisableSleep(onACPower: true, idle: 99999))
        #expect(!LidModePolicy(enabled: false, allowOnBattery: true).shouldDisableSleep(onACPower: false))
    }

    @Test("Countdown only on battery with a finite limit")
    func remaining() {
        let p = LidModePolicy(enabled: true, allowOnBattery: true, batteryLimit: 3600)
        #expect(p.remaining(onACPower: false, idle: 600) == 3000)
        #expect(p.remaining(onACPower: true, idle: 600) == nil)
        #expect(p.remaining(onACPower: false, idle: 9999) == 0)
        #expect(LidModePolicy(enabled: true, allowOnBattery: true, batteryLimit: .infinity).remaining(onACPower: false, idle: 1) == nil)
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

    @Test("Default has no time limit, but stops at a nearly empty battery")
    func alwaysOn() {
        let p = LidModePolicy(enabled: true, allowOnBattery: true)
        #expect(p.shouldDisableSleep(onACPower: false, idle: 1_000_000, batteryPercent: 6))
        #expect(!p.shouldDisableSleep(onACPower: false, idle: 0, batteryPercent: 5))
        #expect(p.shouldDisableSleep(onACPower: true, idle: 0, batteryPercent: 1))
        #expect(p.shouldDisableSleep(onACPower: false, idle: 0, batteryPercent: nil))
    }

    @Test("Repairs the flag when something else resets it")
    func repairsReset() {
        var flag = false
        var o = LidOverride()
        o.sync(wanted: true, readFlag: { flag }, setFlag: { flag = $0; return true })
        #expect(o.applied && flag)
        flag = false
        o.sync(wanted: true, readFlag: { flag }, setFlag: { flag = $0; return true })
        #expect(o.applied && flag)
    }

    @Test("A failure is reported, then recovers on a later sync")
    func retries() {
        var flag = false
        var o = LidOverride()
        o.sync(wanted: true, readFlag: { flag }, setFlag: { _ in false })
        #expect(o.failing && !o.applied)
        o.sync(wanted: true, readFlag: { flag }, setFlag: { _ in true })
        #expect(o.failing && !o.applied)
        o.sync(wanted: true, readFlag: { flag }, setFlag: { flag = $0; return true })
        #expect(!o.failing && o.applied)
    }

    @Test("Turning off undoes only its own change, and retries if that fails")
    func turnsOff() {
        var flag = true
        var o = LidOverride()
        o.sync(wanted: false, readFlag: { flag }, setFlag: { flag = $0; return true })
        #expect(flag)
        o.sync(wanted: true, readFlag: { flag }, setFlag: { flag = $0; return true })
        o.sync(wanted: false, readFlag: { flag }, setFlag: { _ in false })
        #expect(o.applied && flag)
        o.sync(wanted: false, readFlag: { flag }, setFlag: { flag = $0; return true })
        #expect(!o.applied && !flag)
    }

    @Test("Only a running microphone counts as a call")
    func microphone() {
        func record(_ process: String, _ name: String) -> AssertionRecord {
            AssertionRecord(pid: 1, processName: process, type: "PreventUserIdleSystemSleep", name: name)
        }
        #expect(AssertionSnapshot.microphoneInUse(records: [record("coreaudiod", "com.apple.audio.AA-BB:input.context.preventuseridlesleep")]))
        #expect(AssertionSnapshot.microphoneInUse(records: [record("coreaudiod", "com.apple.audio.BuiltInMicrophoneDevice.context.preventuseridlesleep")]))
        #expect(!AssertionSnapshot.microphoneInUse(records: [record("coreaudiod", "com.apple.audio.AA-BB:output.context.preventuseridlesleep")]))
        #expect(!AssertionSnapshot.microphoneInUse(records: [record("Muse", "Microphone")]))
    }
}
