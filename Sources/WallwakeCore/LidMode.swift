import Foundation

/// Decides whether the system-wide "SleepDisabled" flag (`pmset disablesleep`) should be on.
/// It is on only when the user asked for it AND the Mac is on AC power, so a closed MacBook
/// that gets unplugged goes back to normal sleep.
public struct LidModePolicy: Equatable, Sendable {
    public var enabled: Bool

    public init(enabled: Bool = false) {
        self.enabled = enabled
    }

    public func shouldDisableSleep(onACPower: Bool) -> Bool {
        enabled && onACPower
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
