import AppKit
import SwiftUI
import WallwakeCore

@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    var onPolicyChange: ((AwakePolicy) -> Void)?
    var onModulesChange: ((ModuleConfig) -> Void)?
    /// Returns false when the one-time sudo rule is not installed.
    var onLidModeChange: ((Bool) -> Bool)?
    var onLidLimitChange: ((TimeInterval) -> Void)?
    var onLidLockChange: ((Bool) -> Void)?
    var lidBatteryLimit = LidModePolicy.defaultBatteryLimit
    var lidAllowLock = false
    var lidModeEnabled = false
    var lidActive = false
    var lidFailing = false
    var batteryPercent: Int?
    var lidRemaining: TimeInterval?
    private(set) var policy: AwakePolicy
    private(set) var modules: ModuleConfig
    private var item: NSStatusItem?
    private let headlineItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private var modeItems: [AwakeMode: NSMenuItem] = [:]
    private let statsMenu = NSMenu(title: "Stats")
    private let dockItem = NSMenuItem(title: "", action: #selector(enableDockTracking), keyEquivalent: "")
    private let laptopModel = LaptopPanelModel()
    private let laptopItem = NSMenuItem()
    private let tabs = NSSegmentedControl()
    private var optionItems: [NSMenuItem] = []
    private let tabKey = "menuTab"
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
        menu.addItem(tabItem())

        laptopModel.toggleLid = { [weak self] in self?.toggleLidMode() }
        laptopModel.cycleLimit = { [weak self] in self?.cycleLidLimit() }
        laptopModel.toggleLock = { [weak self] in self?.toggleLidLock() }
        let host = NSHostingView(rootView: LaptopPanelView(model: laptopModel))
        host.frame = NSRect(origin: .zero, size: host.fittingSize)
        laptopItem.view = host
        menu.addItem(laptopItem)

        func option(_ menuItem: NSMenuItem) {
            optionItems.append(menuItem)
            menu.addItem(menuItem)
        }
        let header = NSMenuItem(title: "When plugged in:", action: nil, keyEquivalent: "")
        header.isEnabled = false
        option(header)
        for mode in AwakeMode.allCases {
            let modeItem = NSMenuItem(title: mode.menuTitle, action: #selector(selectMode(_:)), keyEquivalent: "")
            modeItem.target = self
            modeItem.representedObject = mode.rawValue
            modeItem.indentationLevel = 1
            modeItem.onStateImage = NSImage(systemSymbolName: "largecircle.fill.circle", accessibilityDescription: "Selected")
            modeItem.offStateImage = NSImage(systemSymbolName: "circle", accessibilityDescription: "Not selected")
            modeItems[mode] = modeItem
            option(modeItem)
        }
        option(.separator())

        let statsItem = NSMenuItem(title: "Stats beside the Dock", action: nil, keyEquivalent: "")
        statsMenu.delegate = self
        statsMenu.autoenablesItems = false
        statsItem.submenu = statsMenu
        option(statsItem)
        dockItem.target = self
        option(dockItem)
        option(.separator())
        loginItem.target = self
        option(loginItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Wallwake", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        tabs.selectedSegment = UserDefaults.standard.integer(forKey: tabKey)
        showTab(tabs.selectedSegment)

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
        laptopModel.onACPower = onACPower
        laptopModel.batteryPercent = batteryPercent
        laptopModel.lidModeEnabled = lidModeEnabled
        laptopModel.lidActive = lidActive
        laptopModel.lidFailing = lidFailing
        laptopModel.limit = lidBatteryLimit
        laptopModel.allowLock = lidAllowLock
        laptopModel.remaining = lidRemaining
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

    // MARK: Tabs

    private func tabItem() -> NSMenuItem {
        tabs.segmentCount = 2
        tabs.setImage(NSImage(systemSymbolName: "laptopcomputer", accessibilityDescription: nil), forSegment: 0)
        tabs.setLabel("Laptop", forSegment: 0)
        tabs.setImage(NSImage(systemSymbolName: "slider.horizontal.3", accessibilityDescription: nil), forSegment: 1)
        tabs.setLabel("Options", forSegment: 1)
        tabs.segmentDistribution = .fillEqually
        tabs.trackingMode = .selectOne
        tabs.target = self
        tabs.action = #selector(tabChanged)
        let width: CGFloat = 340
        let container = NSView(frame: NSRect(x: 0, y: 0, width: width, height: 34))
        tabs.frame = NSRect(x: 14, y: 4, width: width - 28, height: 26)
        container.addSubview(tabs)
        let tabItem = NSMenuItem()
        tabItem.view = container
        return tabItem
    }

    @objc private func tabChanged() {
        UserDefaults.standard.set(tabs.selectedSegment, forKey: tabKey)
        showTab(tabs.selectedSegment)
    }

    private func showTab(_ index: Int) {
        laptopItem.isHidden = index != 0
        for option in optionItems { option.isHidden = index == 0 }
    }

    // MARK: Lid-closed mode

    private func toggleLidMode() {
        let wanted = !lidModeEnabled
        if onLidModeChange?(wanted) == true {
            lidModeEnabled = wanted
            laptopModel.lidModeEnabled = wanted
            return
        }
        item?.menu?.cancelTracking()
        let alert = NSAlert()
        alert.messageText = "One-time setup needed"
        alert.informativeText = """
        Lid-closed mode needs a rule that lets Wallwake run exactly two commands (pmset disablesleep 1 and 0) without a password. Run this once in Terminal from the Wallwake folder:

        scripts/setup-lid-mode.sh

        It asks for your password once, shows the rule before installing it, and can be removed with --remove.
        """
        alert.addButton(withTitle: "OK")
        DispatchQueue.main.async { alert.runModal() }
    }

    private func cycleLidLimit() {
        let limits = LaptopPanelModel.limits
        let next = limits[((limits.firstIndex(of: lidBatteryLimit) ?? limits.count - 1) + 1) % limits.count]
        lidBatteryLimit = next
        laptopModel.limit = next
        onLidLimitChange?(next)
    }

    private func toggleLidLock() {
        lidAllowLock.toggle()
        laptopModel.allowLock = lidAllowLock
        onLidLockChange?(lidAllowLock)
    }

    func showLidError(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Lid-closed mode could not turn on"
        alert.informativeText = "macOS refused the sleep override, so the Mac can still sleep with the lid shut. Wallwake keeps retrying every 30 seconds.\n\n\(message)"
        alert.addButton(withTitle: "OK")
        item?.menu?.cancelTracking()
        DispatchQueue.main.async { alert.runModal() }
    }

    @objc private func toggleLogin() {
        LoginItem.set(enabled: !LoginItem.isEnabled)
        loginItem.state = LoginItem.isEnabled ? .on : .off
    }
}
