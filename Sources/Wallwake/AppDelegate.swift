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
    private var lidTimer: Timer?
    private var lastCall: Date?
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
                self.lidPolicy.enabled = enabled
                PolicyStore.lidMode = self.lidPolicy
                self.reevaluate(userAction: true)
                return true
            }
            controller.onLidLimitChange = { [weak self] limit in
                guard let self else { return }
                self.lidPolicy.batteryLimit = limit
                PolicyStore.lidBatteryLimit = limit
                self.reevaluate()
            }
            controller.onLidLockChange = { [weak self] allow in
                guard let self else { return }
                self.lidPolicy.allowLock = allow
                PolicyStore.lidMode = self.lidPolicy
                self.reevaluate()
            }
            controller.lidAllowLock = lidPolicy.allowLock
            controller.lidBatteryLimit = lidPolicy.batteryLimit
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
        lid.clearStaleFlag(keepIfWanted: lidPolicy.shouldDisableSleep(onACPower: power.reading.onACPower, batteryPercent: power.reading.batteryPercent))
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reevaluate() }
        }
        power.start()
        scanner.start()
        overlay.start()
        sampler.start()
        reevaluate()
    }

    func applicationWillTerminate(_ notification: Notification) {
        engine.apply(.release)
        lid.sync(wanted: false)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        false
    }

    private func applyModules(_ modules: ModuleConfig) {
        overlay.state.modules = modules
        sampler.enabled = modules.enabledKinds
    }

    /// `userAction`: the user just clicked, so a failure may show an alert. Otherwise it only
    /// shows in the pill and menu, because the lid may be shut.
    private func reevaluate(userAction: Bool = false) {
        let onAC = power.reading.onACPower
        let idle = lidPolicy.enabled && !onAC ? idleSeconds() : 0
        lid.sync(wanted: lidPolicy.shouldDisableSleep(onACPower: onAC, idle: idle, batteryPercent: power.reading.batteryPercent))
        updateLidTimer()
        if lid.failing, userAction { statusItem?.showLidError(lid.lastError) }
        engine.apply(policy.decision(onACPower: onAC, lidModeActive: lid.applied, lidAllowsLock: lidPolicy.allowLock))
        statusItem?.lidRemaining = lidPolicy.remaining(onACPower: onAC, idle: idle)
        refreshOverlay()
    }

    /// While lid-closed mode is on, re-check every 30 s, also while a menu is open.
    private func updateLidTimer() {
        guard lidPolicy.enabled || lid.applied else {
            lidTimer?.invalidate()
            lidTimer = nil
            return
        }
        guard lidTimer == nil else { return }
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.reevaluate() }
        }
        timer.tolerance = 5
        RunLoop.main.add(timer, forMode: .common)
        lidTimer = timer
    }

    /// Seconds since the last keyboard or mouse input, or since a microphone was last in use.
    private func idleSeconds() -> TimeInterval {
        if AssertionSnapshot.microphoneInUse(records: AssertionScanner.readRecords()) { lastCall = Date() }
        let input = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
        return min(input, lastCall.map { Date().timeIntervalSince($0) } ?? .infinity)
    }

    private func refreshOverlay() {
        overlay.state.lidClosedActive = lid.applied
        overlay.state.lidFailing = lid.failing
        statusItem?.lidActive = lid.applied
        statusItem?.lidFailing = lid.failing
        statusItem?.batteryPercent = power.reading.batteryPercent
        overlay.state.update(power: power.reading, holding: engine.holding, snapshot: scanner.snapshot, mode: AwakeMode(policy: policy))
        overlay.render()
        statusItem?.refresh(
            onACPower: power.reading.onACPower,
            holding: engine.holding,
            status: scanner.snapshot.status(wallwake: engine.holding)
        )
    }
}
