import Foundation
import OSLog
import WallwakeCore

/// Drives `pmset -a disablesleep` through a narrowly scoped sudo rule installed once by
/// scripts/setup-lid-mode.sh. Without the rule nothing here can change anything.
@MainActor
final class LidModeController {
    private let log = Logger(subsystem: WallwakeInfo.bundleIdentifier, category: "lidmode")
    private(set) var applied = false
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

    static var systemFlagIsOn: Bool {
        LidModeSetup.isSleepDisabled(pmsetOutput: run(LidModeSetup.pmsetPath, ["-g"]).output)
    }

    /// Returns false if sudo refused (rule missing).
    @discardableResult
    func set(disabled: Bool) -> Bool {
        let args = ["-n", LidModeSetup.pmsetPath] + LidModeSetup.pmsetArguments(disable: disabled)
        let result = Self.run("/usr/bin/sudo", args)
        if result.status == 0 {
            applied = disabled
            log.notice("Lid-closed mode \(disabled ? "on" : "off", privacy: .public)")
            return true
        }
        lastError = "sudo exited \(result.status): \(result.output.trimmingCharacters(in: .whitespacesAndNewlines))"
        log.error("pmset via sudo failed: \(self.lastError, privacy: .public)")
        return false
    }

    /// Make the system flag match what the policy wants; only touches it when it differs.
    func reconcile(wanted: Bool) {
        if wanted != applied || (!wanted && Self.systemFlagIsOn && applied) {
            set(disabled: wanted)
        }
    }

    /// On launch: clear a flag left behind by a crash, unless the user wants it on right now.
    func clearStaleFlag(keepIfWanted wanted: Bool) {
        guard !wanted, Self.systemFlagIsOn, Self.isSetUp else { return }
        set(disabled: false)
    }
}
