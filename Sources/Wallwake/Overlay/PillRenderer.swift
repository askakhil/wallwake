import AppKit
import SwiftUI
import WallwakeCore

/// Renders the pills off-screen to PNG, for docs and visual checks
/// (`Wallwake --render-pills <dir>`). The live blur can't be captured
/// off-screen, so pills are drawn over a dark Dock-like backdrop.
@MainActor
enum PillRenderer {
    static func run(outputDirectory: URL) throws {
        let model = OverlayModel()
        let power = PowerMonitor.read()
        let holding = AwakePolicy().decision(onACPower: power.onACPower)
        model.update(power: power, holding: holding, snapshot: AssertionSnapshot(records: AssertionScanner.readRecords()))

        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        try write(StatusPill(model: model), to: outputDirectory.appendingPathComponent("pill-status.png"))
        try write(PowerPill(model: model), to: outputDirectory.appendingPathComponent("pill-power.png"))
    }

    private static func write<V: View>(_ view: V, to url: URL) throws {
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
