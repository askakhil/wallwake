import AppKit
import WallwakeCore

@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    var onPolicyChange: ((AwakePolicy) -> Void)?
    var onModulesChange: ((ModuleConfig) -> Void)?
    /// Returns false when the one-time sudo rule is not installed.
    var onLidModeChange: ((Bool) -> Bool)?
    var onLidLimitChange: ((TimeInterval) -> Void)?
    var lidBatteryLimit: TimeInterval = 3600
    var lidModeEnabled = false
    var lidActive = false
    private(set) var policy: AwakePolicy
    private(set) var modules: ModuleConfig
    private var item: NSStatusItem?
    private let headlineItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private var modeItems: [AwakeMode: NSMenuItem] = [:]
    private let statsMenu = NSMenu(title: "Stats")
    private let dockItem = NSMenuItem(title: "", action: #selector(enableDockTracking), keyEquivalent: "")
    private let lidItem = NSMenuItem(title: "Keep awake with lid closed", action: #selector(toggleLidMode), keyEquivalent: "")
    private let lidNoteItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let lidLimitMenu = NSMenu()
    private static let lidLimits: [(String, TimeInterval)] = [("30 minutes", 1800), ("1 hour", 3600), ("2 hours", 7200), ("4 hours", 14400), ("No limit", .infinity)]
    private let loginItem = NSMenuItem(title: "Start at login", action: #selector(toggleLogin), keyEquivalent: "")

    init(policy: AwakePolicy, modules: ModuleConfig) {
        self.policy = policy
        self.modules = modules
        super.init()
    }

    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        menu.autoenablesItems = false

        headlineItem.isEnabled = false
        menu.addItem(headlineItem)
        menu.addItem(.separator())

        let header = NSMenuItem(title: "When plugged in:", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for mode in AwakeMode.allCases {
            let modeItem = NSMenuItem(title: mode.menuTitle, action: #selector(selectMode(_:)), keyEquivalent: "")
            modeItem.target = self
            modeItem.representedObject = mode.rawValue
            modeItem.indentationLevel = 1
            modeItem.onStateImage = NSImage(systemSymbolName: "largecircle.fill.circle", accessibilityDescription: "Selected")
            modeItem.offStateImage = NSImage(systemSymbolName: "circle", accessibilityDescription: "Not selected")
            modeItems[mode] = modeItem
            menu.addItem(modeItem)
        }
        menu.addItem(.separator())

        let statsItem = NSMenuItem(title: "Stats beside the Dock", action: nil, keyEquivalent: "")
        statsMenu.delegate = self
        statsMenu.autoenablesItems = false
        statsItem.submenu = statsMenu
        menu.addItem(statsItem)
        dockItem.target = self
        menu.addItem(dockItem)
        menu.addItem(.separator())

        lidItem.target = self
        menu.addItem(lidItem)
        lidNoteItem.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil)
        lidNoteItem.indentationLevel = 1
        lidNoteItem.submenu = lidLimitMenu
        for (title, value) in Self.lidLimits {
            let option = NSMenuItem(title: title, action: #selector(pickLidLimit(_:)), keyEquivalent: "")
            option.target = self
            option.representedObject = value
            lidLimitMenu.addItem(option)
        }
        menu.addItem(lidNoteItem)
        menu.addItem(.separator())
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(NSMenuItem(title: "Quit Wallwake", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        item.menu = menu
        self.item = item
        refresh(onACPower: false, holding: .release, status: .sleepAllowed)
    }

    func refresh(onACPower: Bool, holding: AwakeDecision, status: AwakeStatus) {
        let mode = AwakeMode(policy: policy)
        let active = holding.holdSystemAwake || holding.holdDisplayAwake
        let symbol = lidActive ? "laptopcomputer" : (mode == .off ? "bolt.slash.circle" : (active ? "bolt.circle.fill" : "bolt.circle"))
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Wallwake")
        image?.isTemplate = true
        item?.button?.image = image

        let headline = status.headline(onACPower: onACPower, mode: mode)
        item?.button?.toolTip = headline
        headlineItem.title = headline
        for (itemMode, menuItem) in modeItems {
            menuItem.state = itemMode == mode ? .on : .off
        }
        loginItem.state = LoginItem.isEnabled ? .on : .off
        lidItem.state = lidModeEnabled ? .on : .off
        refreshLidLimit()
        let trusted = DockFrameReader.isTrusted
        dockItem.title = trusted ? "Following the Dock's edges" : "Follow the Dock's edges (needs Accessibility)…"
        dockItem.state = trusted ? .on : .off
        dockItem.isEnabled = !trusted
    }

    // MARK: Stats submenu

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === statsMenu else { return }
        menu.removeAllItems()
        let hint = NSMenuItem(title: "Each stat: show, row, order", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)
        for setting in modules.modules {
            let kindItem = NSMenuItem(title: setting.kind.title, action: nil, keyEquivalent: "")
            kindItem.state = setting.enabled ? .on : .off
            kindItem.submenu = submenu(for: setting)
            menu.addItem(kindItem)
        }
        menu.addItem(.separator())
        menu.addItem(action("Reset stats layout", #selector(resetModules), kind: nil))
    }

    private func submenu(for setting: ModuleSetting) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        let show = action("Show", #selector(toggleModule(_:)), kind: setting.kind)
        show.state = setting.enabled ? .on : .off
        menu.addItem(show)
        menu.addItem(.separator())
        for row in MetricRow.allCases {
            let rowItem = action(row == .top ? "Top row" : "Bottom row", #selector(setModuleRow(_:)), kind: setting.kind)
            rowItem.tag = row == .top ? 0 : 1
            rowItem.state = setting.row == row ? .on : .off
            menu.addItem(rowItem)
        }
        menu.addItem(.separator())
        let left = action("Move left", #selector(moveModule(_:)), kind: setting.kind)
        left.tag = -1
        let right = action("Move right", #selector(moveModule(_:)), kind: setting.kind)
        right.tag = 1
        left.isEnabled = setting.enabled
        right.isEnabled = setting.enabled
        menu.addItem(left)
        menu.addItem(right)
        return menu
    }

    private func action(_ title: String, _ selector: Selector, kind: MetricKind?) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        item.target = self
        item.representedObject = kind?.rawValue
        return item
    }

    private func kind(of sender: NSMenuItem) -> MetricKind? {
        (sender.representedObject as? String).flatMap(MetricKind.init(rawValue:))
    }

    @objc private func toggleModule(_ sender: NSMenuItem) {
        guard let kind = kind(of: sender) else { return }
        modules.setEnabled(kind, !(modules.setting(for: kind)?.enabled ?? false))
        onModulesChange?(modules)
    }

    @objc private func setModuleRow(_ sender: NSMenuItem) {
        guard let kind = kind(of: sender) else { return }
        modules.setRow(kind, sender.tag == 0 ? .top : .bottom)
        onModulesChange?(modules)
    }

    @objc private func moveModule(_ sender: NSMenuItem) {
        guard let kind = kind(of: sender) else { return }
        modules.move(kind, by: sender.tag)
        onModulesChange?(modules)
    }

    @objc private func resetModules() {
        modules = .default
        onModulesChange?(modules)
    }

    // MARK: Other actions

    @objc private func enableDockTracking() {
        DockFrameReader.requestTrust()
        DockFrameReader.openAccessibilitySettings()
    }

    @objc private func selectMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let mode = AwakeMode(rawValue: raw) else { return }
        policy = mode.policy
        onPolicyChange?(policy)
    }

    @objc private func toggleLidMode() {
        let wanted = !lidModeEnabled
        if onLidModeChange?(wanted) == true {
            lidModeEnabled = wanted
            lidItem.state = wanted ? .on : .off
            return
        }
        let alert = NSAlert()
        alert.messageText = "One-time setup needed"
        alert.informativeText = """
        Lid-closed mode needs a rule that lets Wallwake run exactly two commands (pmset disablesleep 1 and 0) without a password. Run this once in Terminal from the Wallwake folder:

        scripts/setup-lid-mode.sh

        It asks for your password once, shows the rule before installing it, and can be removed with --remove.
        """
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    private func refreshLidLimit() {
        let name = Self.lidLimits.first { $0.1 == lidBatteryLimit }?.0.lowercased() ?? "1 hour"
        lidNoteItem.title = lidBatteryLimit.isFinite
            ? "On battery: stops after \(name) with no input"
            : "On battery: no time limit"
        for option in lidLimitMenu.items {
            option.state = (option.representedObject as? TimeInterval) == lidBatteryLimit ? .on : .off
        }
    }

    @objc private func pickLidLimit(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? TimeInterval else { return }
        lidBatteryLimit = value
        refreshLidLimit()
        onLidLimitChange?(value)
    }

    func showLidError(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Lid-closed mode could not turn on"
        alert.informativeText = "macOS refused the sleep override, so Wallwake switched it back off.\n\n\(message)"
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc private func toggleLogin() {
        LoginItem.set(enabled: !LoginItem.isEnabled)
        loginItem.state = LoginItem.isEnabled ? .on : .off
    }
}
