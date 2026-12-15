import AppKit
import OSLog
import WallwakeCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let log = Logger(subsystem: WallwakeInfo.bundleIdentifier, category: "app")
    private let power = PowerMonitor()
    private let engine = AwakeEngine()
    private let scanner = AssertionScanner()
    private let overlay = OverlayController()
    private var policy = AwakePolicy()
    private var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        log.notice("Wallwake \(WallwakeInfo.version, privacy: .public) started")
        PolicyStore.registerDefaults()
        policy = PolicyStore.load()
        LoginItem.setUpOnFirstLaunch()
        if PolicyStore.showMenuBarIcon {
            let controller = StatusItemController(policy: policy)
            controller.onPolicyChange = { [weak self] newPolicy in
                self?.policy = newPolicy
                PolicyStore.save(newPolicy)
                self?.reevaluate()
            }
            controller.install()
            statusItem = controller
        }
        power.onChange = { [weak self] reading in
            self?.log.notice("Power changed: AC=\(reading.onACPower)")
            self?.reevaluate()
        }
        scanner.onChange = { [weak self] snapshot in
            let names = snapshot.holders.map(\.processName).joined(separator: ", ")
            self?.log.notice("Holders: \(names, privacy: .public)")
            self?.refreshOverlay()
        }
        power.start()
        scanner.start()
        overlay.start()
        reevaluate()
    }

    func applicationWillTerminate(_ notification: Notification) {
        engine.apply(.release)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        log.notice("Reopen requested; settings window arrives in M4")
        return false
    }

    private func reevaluate() {
        engine.apply(policy.decision(onACPower: power.reading.onACPower))
        refreshOverlay()
    }

    private func refreshOverlay() {
        overlay.model.update(power: power.reading, holding: engine.holding, snapshot: scanner.snapshot)
        overlay.contentChanged()
        statusItem?.refresh(
            onACPower: power.reading.onACPower,
            holding: engine.holding,
            status: scanner.snapshot.status(wallwake: engine.holding)
        )
    }
}
