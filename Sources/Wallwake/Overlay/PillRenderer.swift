import AppKit
import SwiftUI
import WallwakeCore

/// Renders the pills off-screen to PNG, for docs and visual checks
/// (`Wallwake --render-pills <dir>`). The live blur can't be captured
/// off-screen, so pills are drawn over a dark Dock-like backdrop.
@MainActor
enum PillRenderer {
    static func run(outputDirectory: URL) throws {
        var state = OverlayState()
        let power = PowerMonitor.read()
        let mode = AwakeMode.macAndScreen
        let holding = mode.policy.decision(onACPower: power.onACPower)
        state.update(power: power, holding: holding, snapshot: AssertionSnapshot(records: AssertionScanner.readRecords()), mode: mode)

        let sampler = MetricsSampler()
        sampler.sample()
        Thread.sleep(forTimeInterval: 1)
        sampler.sample()
        state.update(metrics: sampler.values)

        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        let rows = ModuleConfig.default.rows
        try write(StatusPill(state: state), to: outputDirectory, "pill-status.png")
        try write(StatusPill(state: state, variant: .iconsOnly), to: outputDirectory, "pill-status-icons.png")
        try write(StatusPill(state: state, variant: .dotOnly), to: outputDirectory, "pill-status-dot.png")
        try write(StatsPill(values: state.metrics, rows: rows), to: outputDirectory, "pill-stats.png")
        try write(StatsPill(values: state.metrics, rows: rows, compact: true), to: outputDirectory, "pill-stats-compact.png")
        try write(StatsPill(values: state.metrics, rows: rows.droppingOne().droppingOne(), compact: true, hidden: 2), to: outputDirectory, "pill-stats-tight.png")
        try write(StatusPill(state: state, height: 66), to: outputDirectory, "pill-status-dock-height.png")
        var lidState = state
        lidState.lidClosedActive = true
        try write(StatusPill(state: lidState, height: 66), to: outputDirectory, "pill-status-lid.png")
        try write(StatusPill(state: lidState, variant: .iconsOnly, height: 66), to: outputDirectory, "pill-status-lid-icons.png")
        var failState = state
        failState.lidFailing = true
        try write(StatusPill(state: failState, height: 66), to: outputDirectory, "pill-status-lid-failed.png")
        try write(StatsPill(values: state.metrics, rows: rows, height: 66), to: outputDirectory, "pill-stats-dock-height.png")
        try MainActor.assumeIsolated {
            try write(panel { $0.onACPower = true; $0.batteryPercent = 95 }, to: outputDirectory, "menu-laptop-open.png")
            try write(panel { $0.batteryPercent = 64; $0.lidModeEnabled = true; $0.lidActive = true; $0.limit = 3600; $0.remaining = 2820 }, to: outputDirectory, "menu-laptop-closed-battery.png")
            try write(panel { $0.batteryPercent = 18; $0.lidModeEnabled = true; $0.lidActive = true; $0.limit = .infinity; $0.allowLock = true }, to: outputDirectory, "menu-laptop-closed-nolimit.png")
        }
    }

    @MainActor
    private static func panel(_ configure: (LaptopPanelModel) -> Void) -> some View {
        let model = LaptopPanelModel()
        configure(model)
        return LaptopPanelView(model: model)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(white: 0.16)))
            .environment(\.colorScheme, .dark)
    }

    private static func write<V: View>(_ view: V, to directory: URL, _ name: String) throws {
        let url = directory.appendingPathComponent(name)
        let host = NSHostingView(rootView: view.padding(14).background(Color(red: 0.07, green: 0.16, blue: 0.13)))
        host.frame.size = host.fittingSize
        host.layoutSubtreeIfNeeded()
        let scale: CGFloat = 2
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(host.bounds.width * scale), pixelsHigh: Int(host.bounds.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return }
        rep.size = host.bounds.size
        host.cacheDisplay(in: host.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])?.write(to: url)
        print("wrote \(url.path) (\(rep.pixelsWide)×\(rep.pixelsHigh))")
    }
}
