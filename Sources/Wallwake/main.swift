import AppKit
import WallwakeCore

if CommandLine.arguments.contains("--status") {
    let reading = PowerMonitor.read()
    let snapshot = AssertionSnapshot(records: AssertionScanner.readRecords())
    print(StatusReport.text(onACPower: reading.onACPower, adapterWatts: reading.adapterWatts, snapshot: snapshot))
    print("Login:   \(LoginItem.statusText)")
    let dock = MainActor.assumeIsolated { DockFrameReader.frame() }
    print("Dock:    " + (dock.map { "x \(Int($0.minX)) y \(Int($0.minY)) w \(Int($0.width)) h \(Int($0.height))" } ?? "unknown (no Accessibility permission)"))
    exit(0)
}

let app = NSApplication.shared

if let flag = CommandLine.arguments.firstIndex(of: "--render-pills") {
    let arguments = CommandLine.arguments
    let path = arguments.indices.contains(flag + 1) ? arguments[flag + 1] : "docs/screenshots"
    do {
        try PillRenderer.run(outputDirectory: URL(fileURLWithPath: path))
        exit(0)
    } catch {
        print("render failed: \(error)")
        exit(1)
    }
}

let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
