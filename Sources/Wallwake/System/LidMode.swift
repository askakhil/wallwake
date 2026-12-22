import Foundation
import IOKit
import OSLog
import WallwakeCore

/// Drives `pmset -a disablesleep` through a narrowly scoped sudo rule installed once by
/// scripts/setup-lid-mode.sh. Without the rule nothing here can change anything.
@MainActor
final class LidModeController {
    private let log = Logger(subsystem: WallwakeInfo.bundleIdentifier, category: "lidmode")
    private var state = LidOverride()
    var applied: Bool { state.applied }
    var failing: Bool { state.failing }
    private(set) var lastError = ""

    nonisolated static func run(_ launchPath: String, _ arguments: [String]) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return (-1, "") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }

    /// True when the sudo rule is installed (`sudo -n -l` succeeds for exactly the allowed command).
    static var isSetUp: Bool {
        let args = ["-n", "-l", LidModeSetup.pmsetPath] + LidModeSetup.pmsetArguments(disable: true)
        return run("/usr/bin/sudo", args).status == 0
    }

    /// The kernel's live value, not what Wallwake last asked for.
    static var systemFlagIsOn: Bool {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return false }
        defer { IOObjectRelease(root) }
        return IORegistryEntryCreateCFProperty(root, "SleepDisabled" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Bool ?? false
    }

    func sync(wanted: Bool) {
        let before = state
        state.sync(wanted: wanted, readFlag: { Self.systemFlagIsOn }, setFlag: { self.setFlag($0) })
        if state != before {
            log.notice("Lid-closed mode \(self.applied ? "on" : (self.failing ? "FAILING" : "off"), privacy: .public)")
        }
    }

    private func setFlag(_ disabled: Bool) -> Bool {
        let args = ["-n", LidModeSetup.pmsetPath] + LidModeSetup.pmsetArguments(disable: disabled)
        let result = Self.run("/usr/bin/sudo", args)
        lastError = "pmset ran, but macOS did not change the setting."
        log.notice("Set SleepDisabled \(disabled ? 1 : 0): exit \(result.status)")
        guard result.status != 0 else {
            // powerd may apply the change a moment after pmset returns.
            for _ in 0..<20 where Self.systemFlagIsOn != disabled { usleep(50_000) }
            return true
        }
        lastError = "sudo exited \(result.status): \(result.output.trimmingCharacters(in: .whitespacesAndNewlines))"
        log.error("pmset via sudo failed: \(self.lastError, privacy: .public)")
        return false
    }

    /// On launch: clear a flag left behind by a crash, unless the user wants it on right now.
    func clearStaleFlag(keepIfWanted wanted: Bool) {
        guard !wanted, Self.systemFlagIsOn, Self.isSetUp else { return }
        _ = setFlag(false)
    }
}
