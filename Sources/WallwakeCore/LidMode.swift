import Foundation

/// Decides whether the system-wide "SleepDisabled" flag (`pmset disablesleep`) should be on.
/// It is on only when the user asked for it. On AC it stays on. On battery it stays on until
/// the charge drops to `minimumBatteryPercent`, or until `batteryLimit` seconds pass without
/// activity if the user picked a limit. A voice call counts as activity.
public struct LidModePolicy: Equatable, Sendable {
    public static let defaultBatteryLimit: TimeInterval = .infinity
    /// At this charge the Mac may sleep, so open work survives instead of the battery dying.
    public static let minimumBatteryPercent = 5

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

    /// Seconds left before the idle limit ends the override on battery; nil when no countdown applies.
    public func remaining(onACPower: Bool, idle: TimeInterval) -> TimeInterval? {
        guard enabled, allowOnBattery, !onACPower, batteryLimit.isFinite else { return nil }
        return max(0, batteryLimit - idle)
    }

    /// `idle` is seconds since the last activity. It and `batteryPercent` only matter on battery.
    public func shouldDisableSleep(onACPower: Bool, idle: TimeInterval = 0, batteryPercent: Int? = nil) -> Bool {
        guard enabled else { return false }
        if onACPower { return true }
        if let batteryPercent, batteryPercent <= Self.minimumBatteryPercent { return false }
        return allowOnBattery && idle < batteryLimit
    }
}

/// Keeps the system flag matching what the policy wants. The real flag is read back every time,
/// so a reset by another tool is repaired and a failed change is retried on the next sync.
public struct LidOverride: Equatable, Sendable {
    /// Wallwake turned the flag on and it was still on at the last sync.
    public private(set) var applied = false
    /// The override is wanted but could not be turned on.
    public private(set) var failing = false

    public init() {}

    public mutating func sync(wanted: Bool, readFlag: () -> Bool, setFlag: (Bool) -> Bool) {
        if wanted {
            if !readFlag() { _ = setFlag(true) }
            applied = readFlag()
            failing = !applied
        } else {
            // Only undo our own change; another app may have set the flag.
            if applied, readFlag() { _ = setFlag(false) }
            applied = applied && readFlag()
            failing = false
        }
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
