import AppKit
import WallwakeCore

@MainActor
final class StatusItemController: NSObject {
    var onPolicyChange: ((AwakePolicy) -> Void)?
    private(set) var policy: AwakePolicy
    private var item: NSStatusItem?
    private let headlineItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private var modeItems: [AwakeMode: NSMenuItem] = [:]
    private let loginItem = NSMenuItem(title: "Start at login", action: #selector(toggleLogin), keyEquivalent: "")

    init(policy: AwakePolicy) {
        self.policy = policy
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
        let symbol = mode == .off ? "bolt.slash.circle" : (active ? "bolt.circle.fill" : "bolt.circle")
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
    }

    @objc private func selectMode(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let mode = AwakeMode(rawValue: raw) else { return }
        policy = mode.policy
        onPolicyChange?(policy)
    }

    @objc private func toggleLogin() {
        LoginItem.set(enabled: !LoginItem.isEnabled)
        loginItem.state = LoginItem.isEnabled ? .on : .off
    }
}
