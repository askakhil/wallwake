import CoreGraphics
import Testing
@testable import WallwakeCore

@Suite("OverlayLayout")
struct OverlayLayoutTests {
    // 16" MacBook Pro at default scaling, Dock at bottom (measured 2026-12-15).
    let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    let visible = CGRect(x: 0, y: 90, width: 1728, height: 993)
    let size = CGSize(width: 200, height: 44)

    @Test("Corner fallback: centers both pills in the Dock strip")
    func dockStrip() {
        let layout = OverlayLayout.compute(screen: screen, visible: visible, leftSize: size, rightSize: size)
        #expect(layout.left == CGRect(x: 12, y: 23, width: 200, height: 44))
        #expect(layout.right == CGRect(x: 1516, y: 23, width: 200, height: 44))
    }

    @Test("Corner fallback: bottom edge when the Dock is hidden")
    func hiddenDock() {
        let layout = OverlayLayout.compute(screen: screen, visible: CGRect(x: 0, y: 0, width: 1728, height: 1083), leftSize: size, rightSize: size)
        #expect(layout.left?.minY == 12)
        #expect(layout.right?.minY == 12)
    }

    @Test("Anchored: pills hug the Dock's edges, centered on its height")
    func anchored() {
        let dock = CGRect(x: 300, y: 4, width: 1100, height: 82)
        let layout = OverlayLayout.compute(screen: screen, visible: visible, leftSize: size, rightSize: size, dock: dock)
        #expect(layout.left == CGRect(x: 92, y: 23, width: 200, height: 44))
        #expect(layout.right == CGRect(x: 1408, y: 23, width: 200, height: 44))
    }

    @Test("Anchored: a pill wider than its gap is dropped")
    func tooWide() {
        let dock = CGRect(x: 150, y: 4, width: 1500, height: 82)
        let layout = OverlayLayout.compute(screen: screen, visible: visible, leftSize: size, rightSize: size, dock: dock)
        #expect(layout.left == nil)
        #expect(layout.right == nil)
    }

    @Test("Available widths follow the Dock")
    func widths() {
        let dock = CGRect(x: 300, y: 4, width: 1100, height: 82)
        let room = OverlayLayout.availableWidths(screen: screen, dock: dock)
        #expect(room.left == 280)
        #expect(room.right == 308)
    }

    @Test("A side Dock falls back to corners")
    func sideDock() {
        let dock = CGRect(x: 0, y: 200, width: 80, height: 700)
        #expect(!OverlayLayout.isBottomDock(dock, on: screen))
        let layout = OverlayLayout.compute(screen: screen, visible: visible, leftSize: size, rightSize: size, dock: dock)
        #expect(layout.left?.minX == 12)
    }

    @Test("Works on a secondary screen with a non-zero origin")
    func offsetScreen() {
        let s = CGRect(x: 1728, y: -200, width: 1920, height: 1080)
        let v = CGRect(x: 1728, y: -120, width: 1920, height: 1055)
        let layout = OverlayLayout.compute(screen: s, visible: v, leftSize: size, rightSize: size)
        #expect(layout.left == CGRect(x: 1740, y: -182, width: 200, height: 44))
    }
}
