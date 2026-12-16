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
    private let sampler = MetricsSampler()
    private let lid = LidModeController()
    private var lidPolicy = PolicyStore.lidMode
    private var policy = AwakePolicy()
    private var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        log.notice("Wallwake \(WallwakeInfo.version, privacy: .public) started")
        PolicyStore.registerDefaults()
        policy = PolicyStore.load()
        LoginItem.setUpOnFirstLaunch()
        applyModules(PolicyStore.loadModules())

        if PolicyStore.showMenuBarIcon {
            let controller = StatusItemController(policy: policy, modules: overlay.state.modules)
            controller.onPolicyChange = { [weak self] newPolicy in
                self?.policy = newPolicy
                PolicyStore.save(newPolicy)
                self?.reevaluate()
            }
            controller.onLidModeChange = { [weak self] enabled in
                guard let self else { return false }
                if enabled, !LidModeController.isSetUp { return false }
                self.lidPolicy = LidModePolicy(enabled: enabled)
                PolicyStore.lidMode = self.lidPolicy
                self.reevaluate()
                return true
            }
            controller.lidModeEnabled = lidPolicy.enabled
            controller.onModulesChange = { [weak self] modules in
                PolicyStore.saveModules(modules)
                self?.applyModules(modules)
                self?.overlay.render()
            }
            controller.install()
            statusItem = controller
        }
        if !DockFrameReader.isTrusted, !UserDefaults.standard.bool(forKey: "didAskAccessibility") {
            UserDefaults.standard.set(true, forKey: "didAskAccessibility")
            DockFrameReader.requestTrust()
        }

        power.onChange = { [weak self] reading in
            self?.log.notice("Power changed: AC=\(reading.onACPower)")
            self?.reevaluate()
        }
        scanner.onChange = { [weak self] _ in self?.refreshOverlay() }
        sampler.onSample = { [weak self] values in
            self?.overlay.state.update(metrics: values)
            self?.overlay.render()
        }
        lid.clearStaleFlag(keepIfWanted: lidPolicy.shouldDisableSleep(onACPower: power.reading.onACPower))
        power.start()
        scanner.start()
        overlay.start()
        sampler.start()
        reevaluate()
    }

    func applicationWillTerminate(_ notification: Notification) {
        engine.apply(.release)
        if lid.applied { lid.set(disabled: false) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        false
    }

    private func applyModules(_ modules: ModuleConfig) {
        overlay.state.modules = modules
        sampler.enabled = modules.enabledKinds
    }

    private func reevaluate() {
        engine.apply(policy.decision(onACPower: power.reading.onACPower))
        let wanted = lidPolicy.shouldDisableSleep(onACPower: power.reading.onACPower)
        if lid.applied != wanted, !lid.set(disabled: wanted), wanted {
            lidPolicy = LidModePolicy(enabled: false)
            PolicyStore.lidMode = lidPolicy
            statusItem?.lidModeEnabled = false
            statusItem?.showLidError(lid.lastError)
        }
        refreshOverlay()
    }

    private func refreshOverlay() {
        overlay.state.lidClosedActive = lid.applied
        statusItem?.lidActive = lid.applied
        overlay.state.update(power: power.reading, holding: engine.holding, snapshot: scanner.snapshot, mode: AwakeMode(policy: policy))
        overlay.render()
        statusItem?.refresh(
            onACPower: power.reading.onACPower,
            holding: engine.holding,
            status: scanner.snapshot.status(wallwake: engine.holding)
        )
    }
}
