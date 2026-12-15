import AppKit
import SwiftUI
import WallwakeCore

final class OverlayPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class OverlayController {
    let model = OverlayModel()
    private let leftPanel = OverlayPanel()
    private let rightPanel = OverlayPanel()
    private let leftHost: NSHostingView<StatusPill>
    private let rightHost: NSHostingView<PowerPill>
    private var lastScreenKey: String?
    private var timer: Timer?

    init() {
        leftHost = NSHostingView(rootView: StatusPill(model: model))
        rightHost = NSHostingView(rootView: PowerPill(model: model))
        leftPanel.contentView = leftHost
        rightPanel.contentView = rightHost
    }

    func start() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.relayout() }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.relayoutIfScreenChanged() }
        }
        relayout()
    }

    func contentChanged() {
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.relayout() }
        }
    }

    private func dockScreen() -> NSScreen? {
        NSScreen.screens.first { $0.visibleFrame.minY > $0.frame.minY } ?? NSScreen.main
    }

    private func relayoutIfScreenChanged() {
        guard let screen = dockScreen() else { return }
        if "\(screen.frame)|\(screen.visibleFrame)" != lastScreenKey { relayout() }
    }

    func relayout() {
        guard let screen = dockScreen() else { return }
        lastScreenKey = "\(screen.frame)|\(screen.visibleFrame)"
        leftHost.layoutSubtreeIfNeeded()
        rightHost.layoutSubtreeIfNeeded()
        let layout = OverlayLayout.compute(
            screen: screen.frame,
            visible: screen.visibleFrame,
            leftSize: leftHost.fittingSize,
            rightSize: rightHost.fittingSize
        )
        place(leftPanel, at: layout.left)
        place(rightPanel, at: layout.right)
    }

    private func place(_ panel: OverlayPanel, at frame: CGRect?) {
        guard let frame else {
            panel.orderOut(nil)
            return
        }
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }
}
