import Foundation
import Testing
@testable import WallwakeCore

@Suite("ModuleConfig")
struct ModulesTests {
    @Test("Default: power, battery, network on top; CPU, GPU, RAM, temp below")
    func defaults() {
        let rows = ModuleConfig.default.rows
        #expect(rows.top == [.power, .battery, .download, .upload])
        #expect(rows.bottom == [.cpu, .gpu, .ram, .temp])
    }

    @Test("Turning a module off removes it from its row")
    func toggle() {
        var config = ModuleConfig.default
        config.setEnabled(.gpu, false)
        #expect(config.rows.bottom == [.cpu, .ram, .temp])
        #expect(!config.enabledKinds.contains(.gpu))
    }

    @Test("Moving to the other row appends at its end")
    func changeRow() {
        var config = ModuleConfig.default
        config.setRow(.temp, .top)
        #expect(config.rows.top == [.power, .battery, .download, .upload, .temp])
        #expect(config.rows.bottom == [.cpu, .gpu, .ram])
    }

    @Test("Move left/right swaps with the visible neighbour, skipping hidden ones")
    func move() {
        var config = ModuleConfig.default
        config.setEnabled(.gpu, false)
        config.move(.ram, by: -1)
        #expect(config.rows.bottom == [.ram, .cpu, .temp])
        config.move(.ram, by: -1)
        #expect(config.rows.bottom == [.ram, .cpu, .temp])
        config.move(.temp, by: 1)
        #expect(config.rows.bottom == [.ram, .cpu, .temp])
    }

    @Test("Survives a JSON round-trip")
    func codable() throws {
        var config = ModuleConfig.default
        config.setRow(.cpu, .top)
        let decoded = try JSONDecoder().decode(ModuleConfig.self, from: JSONEncoder().encode(config))
        #expect(decoded == config)
    }

    @Test("Normalizing adds missing modules (off) and drops duplicates")
    func normalized() {
        let saved = ModuleConfig(modules: [
            .init(kind: .cpu, enabled: true, row: .top),
            .init(kind: .cpu, enabled: false, row: .bottom),
        ])
        let config = saved.normalized()
        #expect(config.modules.count == MetricKind.allCases.count)
        #expect(config.rows.top == [.cpu])
        #expect(config.rows.bottom.isEmpty)
    }

    @Test("Dropping trims the longer row first")
    func dropping() {
        let rows = StatsRows(top: [.power, .battery], bottom: [.cpu, .gpu, .ram])
        #expect(rows.droppingOne() == StatsRows(top: [.power, .battery], bottom: [.cpu, .gpu]))
        #expect(rows.droppingOne().droppingOne() == StatsRows(top: [.power, .battery], bottom: [.cpu]))
        #expect(rows.droppingOne().droppingOne().droppingOne() == StatsRows(top: [.power], bottom: [.cpu]))
    }
}

@Suite("MetricFormat")
struct MetricFormatTests {
    @Test("Formats each value")
    func values() {
        var v = MetricValues()
        v.systemWatts = 22.41
        v.batteryPercent = 87
        v.downloadBytesPerSecond = 1_234_000
        v.uploadBytesPerSecond = 340_000
        v.cpuPercent = 12.4
        v.gpuPercent = 64
        v.memoryUsedBytes = 22_871_000_000
        v.temperatureCelsius = 44.2
        #expect(MetricFormat.value(.power, v) == "22.4 W")
        #expect(MetricFormat.value(.battery, v) == "87%")
        #expect(MetricFormat.value(.download, v) == "1.2 MB/s")
        #expect(MetricFormat.value(.upload, v) == "340 KB/s")
        #expect(MetricFormat.value(.cpu, v) == "12%")
        #expect(MetricFormat.value(.gpu, v) == "64%")
        #expect(MetricFormat.value(.ram, v) == "21.3 GB")
        #expect(MetricFormat.value(.temp, v) == "44°C")
    }

    @Test("Missing values show a dash; power falls back to adapter watts")
    func fallbacks() {
        var v = MetricValues()
        #expect(MetricFormat.value(.cpu, v) == "—")
        v.onACPower = true
        v.adapterWatts = 20
        #expect(MetricFormat.value(.power, v) == "20 W in")
    }

    @Test("Rates", arguments: [(0.0, "0 KB/s"), (999, "0 KB/s"), (45_600, "46 KB/s"), (9_990_000, "10.0 MB/s"), (25_000_000, "25 MB/s")])
    func rates(input: Double, expected: String) {
        #expect(MetricFormat.rate(input) == expected)
    }

    @Test("CPU percent from tick deltas")
    func cpu() {
        #expect(MetricFormat.cpuPercent(previous: (100, 1000), current: (150, 1200)) == 25)
        #expect(MetricFormat.cpuPercent(previous: (100, 1000), current: (100, 1000)) == nil)
    }

    @Test("Counter delta survives a 32-bit wrap")
    func wrap() {
        #expect(MetricFormat.counterDelta(previous: 10, current: 25) == 15)
        #expect(MetricFormat.counterDelta(previous: 4_294_967_290, current: 4) == 10)
    }
}
