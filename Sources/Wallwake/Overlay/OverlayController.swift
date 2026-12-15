import AppKit
import SwiftUI
import WallwakeCore

final class OverlayPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) - 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Places the status pill left of the Dock and the stats pill right of it. Each pill picks the
/// richest variant that fits the room beside the Dock, and glides to new frames.
@MainActor
final class OverlayController {
    var state = OverlayState()
    private(set) var dockFrame: CGRect?
    private var pillHeight: CGFloat?

    private let leftPanel = OverlayPanel()
    private let rightPanel = OverlayPanel()
    private let leftHost = NSHostingView(rootView: AnyView(EmptyView()))
    private let rightHost = NSHostingView(rootView: AnyView(EmptyView()))
    private let scratch = NSHostingView(rootView: AnyView(EmptyView()))
    private var timer: Timer?

    init() {
        leftPanel.contentView = leftHost
        rightPanel.contentView = rightHost
    }

    func start() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshDockAndRender() }
        }
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                // The Dock animates its resize; read it again once it has settled.
                for delay in [0.35, 0.9] {
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                        MainActor.assumeIsolated { self?.refreshDockAndRender() }
                    }
                }
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshDockAndRender() }
        }
        refreshDockAndRender()
    }

    func refreshDockAndRender() {
        dockFrame = DockFrameReader.frame()
        render()
    }

    func render() {
        guard let screen = dockScreen() else { return }
        let room = OverlayLayout.availableWidths(screen: screen.frame, dock: dockFrame)
        pillHeight = OverlayLayout.isBottomDock(dockFrame, on: screen.frame) ? dockFrame?.height.rounded() : nil
        let height = pillHeight

        let left = StatusVariant.allCases.lazy
            .map { AnyView(StatusPill(state: self.state, variant: $0, height: height)) }
            .first { self.measure($0).width <= room.left }
        let right = statsView(fitting: room.right)

        if let left { leftHost.rootView = left }
        if let right { rightHost.rootView = right }
        leftHost.layoutSubtreeIfNeeded()
        rightHost.layoutSubtreeIfNeeded()

        let layout = OverlayLayout.compute(
            screen: screen.frame,
            visible: screen.visibleFrame,
            leftSize: left == nil ? CGSize(width: CGFloat.greatestFiniteMagnitude, height: 0) : leftHost.fittingSize,
            rightSize: right == nil ? CGSize(width: CGFloat.greatestFiniteMagnitude, height: 0) : rightHost.fittingSize,
            dock: dockFrame
        )
        place(leftPanel, at: left == nil ? nil : layout.left)
        place(rightPanel, at: right == nil ? nil : layout.right)
    }

    /// Full labels, then compact, then compact with modules dropped from the end of the longer row.
    private func statsView(fitting width: CGFloat) -> AnyView? {
        let all = state.modules.rows
        guard !all.isEmpty else { return nil }
        let full = AnyView(StatsPill(values: state.metrics, rows: all, height: pillHeight))
        if measure(full).width <= width { return full }
        var rows = all
        while !rows.isEmpty {
            let view = AnyView(StatsPill(values: state.metrics, rows: rows, compact: true, hidden: all.count - rows.count, height: pillHeight))
            if measure(view).width <= width { return view }
            rows = rows.droppingOne()
        }
        return nil
    }

    private func measure(_ view: AnyView) -> CGSize {
        scratch.rootView = view
        return scratch.fittingSize
    }

    private func dockScreen() -> NSScreen? {
        if let dockFrame, let screen = NSScreen.screens.first(where: { $0.frame.intersects(dockFrame) }) { return screen }
        return NSScreen.screens.first { $0.visibleFrame.minY > $0.frame.minY } ?? NSScreen.main
    }

    private func place(_ panel: OverlayPanel, at frame: CGRect?) {
        guard let frame else {
            panel.orderOut(nil)
            return
        }
        if !panel.isVisible {
            panel.setFrame(frame, display: true)
            panel.orderFrontRegardless()
        } else if panel.frame != frame {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(frame, display: true)
            }
        }
    }
}
