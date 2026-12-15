import AppKit
import ApplicationServices

/// Reads the Dock's icon strip frame through Accessibility, in AppKit screen coordinates.
/// Returns nil without Accessibility permission; callers fall back to corner placement.
@MainActor
enum DockFrameReader {
    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Shows macOS's own "allow Accessibility" prompt (once per launch at most).
    static func requestTrust() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func frame() -> CGRect? {
        guard isTrusted,
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        else { return nil }
        let app = AXUIElementCreateApplication(dock.processIdentifier)
        guard let children = copy(app, kAXChildrenAttribute) as? [AXUIElement],
              let list = children.first(where: { copy($0, kAXRoleAttribute) as? String == kAXListRole }),
              let position = point(list, kAXPositionAttribute),
              let size = size(list, kAXSizeAttribute),
              size.width > 0, size.height > 0,
              let primary = NSScreen.screens.first
        else { return nil }
        let flippedY = primary.frame.maxY - position.y - size.height
        return CGRect(x: position.x, y: flippedY, width: size.width, height: size.height)
    }

    private static func copy(_ element: AXUIElement, _ attribute: String) -> AnyObject? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }

    private static func point(_ element: AXUIElement, _ attribute: String) -> CGPoint? {
        guard let value = copy(element, attribute), CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        return AXValueGetValue(value as! AXValue, .cgPoint, &point) ? point : nil
    }

    private static func size(_ element: AXUIElement, _ attribute: String) -> CGSize? {
        guard let value = copy(element, attribute), CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var size = CGSize.zero
        return AXValueGetValue(value as! AXValue, .cgSize, &size) ? size : nil
    }
}
