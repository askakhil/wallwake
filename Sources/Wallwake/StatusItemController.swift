import AppKit
import WallwakeCore

@MainActor
final class StatusItemController: NSObject {
    var onPolicyChange: ((AwakePolicy) -> Void)?
    private(set) var policy: AwakePolicy
    private var item: NSStatusItem?
    private let enabledItem = NSMenuItem(title: "Keep awake on power", action: #selector(toggleEnabled), keyEquivalent: "")
    private let displayItem = NSMenuItem(title: "Keep display awake (no lock)", action: #selector(toggleDisplay), keyEquivalent: "")
    private let stateItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Open at login", action: #selector(toggleLogin), keyEquivalent: "")

    init(policy: AwakePolicy) {
        self.policy = policy
        super.init()
    }

    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        stateItem.isEnabled = false
        enabledItem.target = self
        displayItem.target = self
        menu.addItem(stateItem)
        menu.addItem(.separator())
        menu.addItem(enabledItem)
        menu.addItem(displayItem)
        menu.addItem(.separator())
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Wallwake", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        self.item = item
        refresh(onACPower: false, holding: .release)
    }

    func refresh(onACPower: Bool, holding: AwakeDecision) {
        let active = holding.holdSystemAwake || holding.holdDisplayAwake
        let symbol = !policy.enabled ? "bolt.slash.circle" : (active ? "bolt.circle.fill" : "bolt.circle")
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Wallwake")
        image?.isTemplate = true
        item?.button?.image = image
        let text = stateText(onACPower: onACPower, holding: holding)
        item?.button?.toolTip = text
        stateItem.title = text
        enabledItem.state = policy.enabled ? .on : .off
        displayItem.state = policy.keepDisplayAwake ? .on : .off
        displayItem.isEnabled = policy.enabled
        loginItem.state = LoginItem.isEnabled ? .on : .off
    }

    @objc private func toggleLogin() {
        LoginItem.set(enabled: !LoginItem.isEnabled)
        loginItem.state = LoginItem.isEnabled ? .on : .off
    }

    private func stateText(onACPower: Bool, holding: AwakeDecision) -> String {
        if !policy.enabled { return "Wallwake: off" }
        if holding.holdDisplayAwake { return "Wallwake: keeping Mac + display awake" }
        if holding.holdSystemAwake { return "Wallwake: keeping Mac awake (screen can lock)" }
        return onACPower ? "Wallwake: idle" : "Wallwake: on battery, sleep allowed"
    }

    @objc private func toggleEnabled() {
        policy.enabled.toggle()
        onPolicyChange?(policy)
    }

    @objc private func toggleDisplay() {
        policy.keepDisplayAwake.toggle()
        onPolicyChange?(policy)
    }
}
