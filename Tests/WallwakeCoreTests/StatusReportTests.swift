import Testing
@testable import WallwakeCore

@Suite("StatusReport")
struct StatusReportTests {
    @Test("Battery with no holders")
    func batteryIdle() {
        let text = StatusReport.text(onACPower: false, adapterWatts: nil, snapshot: .init(holders: []))
        #expect(text == "Power:   Battery\nStatus:  ○ nothing holding: Mac can sleep")
    }

    @Test("AC with holders lists display holders first")
    func acWithHolders() {
        let snapshot = AssertionSnapshot(records: AssertionSnapshotTests.observed)
        let text = StatusReport.text(onACPower: true, adapterWatts: 140, snapshot: snapshot)
        let lines = text.split(separator: "\n").map(String.init)
        #expect(lines[0] == "Power:   AC (140 W adapter)")
        #expect(lines[1].hasPrefix("Status:  ● display awake"))
        #expect(lines[3].hasPrefix("  Google Chrome (18522)  display"))
        #expect(lines.count == 6)
    }
}
