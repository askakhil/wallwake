import Foundation

/// Decides whether the system-wide "SleepDisabled" flag (`pmset disablesleep`) should be on.
/// It is on only when the user asked for it. On AC it stays on; on battery it needs the
/// separate opt-in and stops once the Mac has had no keyboard/mouse input for `batteryLimit` seconds.
public struct LidModePolicy: Equatable, Sendable {
    public static let defaultBatteryLimit: TimeInterval = 3600

    public var enabled: Bool
    public var allowOnBattery: Bool
    public var batteryLimit: TimeInterval
    /// On battery, let the screen turn off and lock while the Mac stays awake.
    public var allowLock: Bool

    public init(enabled: Bool = false, allowOnBattery: Bool = false, batteryLimit: TimeInterval = LidModePolicy.defaultBatteryLimit, allowLock: Bool = false) {
        self.enabled = enabled
        self.allowOnBattery = allowOnBattery
        self.batteryLimit = batteryLimit
        self.allowLock = allowLock
    }

    /// Minutes left before the idle limit ends the override on battery; nil when no countdown applies.
    public func remaining(onACPower: Bool, batteryElapsed: TimeInterval) -> TimeInterval? {
        guard enabled, allowOnBattery, !onACPower, batteryLimit.isFinite else { return nil }
        return max(0, batteryLimit - batteryElapsed)
    }

    /// `batteryElapsed` is seconds since the last keyboard/mouse input (only used on battery).
    public func shouldDisableSleep(onACPower: Bool, batteryElapsed: TimeInterval = 0) -> Bool {
        guard enabled else { return false }
        if onACPower { return true }
        return allowOnBattery && batteryElapsed < batteryLimit
    }
}

public enum LidModeSetup {
    public static let pmsetPath = "/usr/bin/pmset"

    /// Exact arguments the sudoers rule allows; sudo matches them literally.
    public static func pmsetArguments(disable: Bool) -> [String] {
        ["-a", "disablesleep", disable ? "1" : "0"]
    }

    /// The sudoers file contents for `user`. Only these two commands are allowed, nothing else.
    public static func sudoersRule(user: String) -> String {
        let on = "\(pmsetPath) " + pmsetArguments(disable: true).joined(separator: " ")
        let off = "\(pmsetPath) " + pmsetArguments(disable: false).joined(separator: " ")
        return "\(user) ALL=(root) NOPASSWD: \(on), \(off)\n"
    }

    /// True if a `pmset -g` dump says the sleep-disabled flag is currently set.
    public static func isSleepDisabled(pmsetOutput: String) -> Bool {
        for line in pmsetOutput.split(separator: "\n") {
            let parts = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            if parts.count >= 2, parts[0] == "SleepDisabled" { return parts[1] == "1" }
        }
        return false
    }
}
