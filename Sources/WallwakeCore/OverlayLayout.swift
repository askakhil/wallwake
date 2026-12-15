import CoreGraphics

public struct OverlayLayout: Equatable, Sendable {
    public var left: CGRect?
    public var right: CGRect?

    public init(left: CGRect?, right: CGRect?) {
        self.left = left
        self.right = right
    }

    /// A bottom Dock is wider than tall; a side Dock isn't, and gets the corner fallback.
    public static func isBottomDock(_ dock: CGRect?, on screen: CGRect) -> Bool {
        guard let dock else { return false }
        return dock.width > dock.height && dock.minY < screen.minY + screen.height / 3
    }

    /// Room for each pill between the screen edge and the Dock.
    public static func availableWidths(
        screen: CGRect, dock: CGRect?, gap: CGFloat = 8, margin: CGFloat = 12
    ) -> (left: CGFloat, right: CGFloat) {
        guard isBottomDock(dock, on: screen), let dock else {
            let half = screen.width / 2 - margin * 2
            return (half, half)
        }
        return (
            max(0, dock.minX - gap - (screen.minX + margin)),
            max(0, screen.maxX - margin - (dock.maxX + gap))
        )
    }

    /// With a known bottom Dock, each pill hugs the Dock's edge (`gap` away) and is centered on
    /// its height. Otherwise pills sit in the screen corners, centered in the Dock strip
    /// (`visible.minY − screen.minY`) or `margin` above the bottom edge if the Dock is hidden.
    /// A pill wider than its room is dropped.
    public static func compute(
        screen: CGRect,
        visible: CGRect,
        leftSize: CGSize,
        rightSize: CGSize,
        dock: CGRect? = nil,
        gap: CGFloat = 8,
        margin: CGFloat = 12
    ) -> OverlayLayout {
        let room = availableWidths(screen: screen, dock: dock, gap: gap, margin: margin)

        if isBottomDock(dock, on: screen), let dock {
            func y(_ height: CGFloat) -> CGFloat { (dock.midY - height / 2).rounded() }
            let left = CGRect(x: dock.minX - gap - leftSize.width, y: y(leftSize.height), width: leftSize.width, height: leftSize.height)
            let right = CGRect(x: dock.maxX + gap, y: y(rightSize.height), width: rightSize.width, height: rightSize.height)
            return OverlayLayout(
                left: leftSize.width <= room.left ? left : nil,
                right: rightSize.width <= room.right ? right : nil
            )
        }

        let strip = max(0, visible.minY - screen.minY)
        func originY(_ height: CGFloat) -> CGFloat {
            guard strip >= height else { return screen.minY + margin }
            return (screen.minY + (strip - height) / 2).rounded()
        }
        let left = CGRect(x: screen.minX + margin, y: originY(leftSize.height), width: leftSize.width, height: leftSize.height)
        let right = CGRect(x: screen.maxX - margin - rightSize.width, y: originY(rightSize.height), width: rightSize.width, height: rightSize.height)
        return OverlayLayout(
            left: leftSize.width <= room.left ? left : nil,
            right: rightSize.width <= room.right ? right : nil
        )
    }
}
