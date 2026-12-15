import Foundation
import OSLog
import ServiceManagement
import WallwakeCore

@MainActor
enum LoginItem {
    private static let log = Logger(subsystem: WallwakeInfo.bundleIdentifier, category: "login")
    private static let setUpKey = "didSetUpLoginItem"

    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    nonisolated static var statusText: String {
        switch SMAppService.mainApp.status {
        case .enabled: "on (starts at login)"
        case .requiresApproval: "needs approval in System Settings → General → Login Items"
        case .notRegistered: "off"
        case .notFound: "unavailable (run from an .app bundle)"
        @unknown default: "unknown"
        }
    }

    /// Registers Wallwake as a login item the first time it runs, so it comes back after restarts.
    static func setUpOnFirstLaunch() {
        guard !UserDefaults.standard.bool(forKey: setUpKey) else { return }
        if set(enabled: true) { UserDefaults.standard.set(true, forKey: setUpKey) }
    }

    @discardableResult
    static func set(enabled: Bool) -> Bool {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            log.notice("Login item \(enabled ? "registered" : "unregistered", privacy: .public)")
            return true
        } catch {
            log.error("Login item change failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}
