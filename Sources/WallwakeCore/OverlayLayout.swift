import CoreGraphics

public struct OverlayLayout: Equatable, Sendable {
    public var left: CGRect?
    public var right: CGRect?

    public init(left: CGRect?, right: CGRect?) {
        self.left = left
        self.right = right
    }

    /// Places two pills in the bottom corners of `screen`, centered in the Dock strip
    /// (the band between `screen.minY` and `visible.minY`). When the Dock is hidden or
    /// on a side, the pills sit `margin` above the bottom edge. A pill that would
    /// overlap a known `dockFrame` is dropped.
    public static func compute(
        screen: CGRect,
        visible: CGRect,
        leftSize: CGSize,
        rightSize: CGSize,
        margin: CGFloat = 12,
        dockFrame: CGRect? = nil
    ) -> OverlayLayout {
        let strip = max(0, visible.minY - screen.minY)

        func originY(for height: CGFloat) -> CGFloat {
            guard strip >= height else { return screen.minY + margin }
            return (screen.minY + (strip - height) / 2).rounded()
        }

        var left: CGRect? = CGRect(
            x: screen.minX + margin, y: originY(for: leftSize.height),
            width: leftSize.width, height: leftSize.height
        )
        var right: CGRect? = CGRect(
            x: screen.maxX - margin - rightSize.width, y: originY(for: rightSize.height),
            width: rightSize.width, height: rightSize.height
        )

        if let dock = dockFrame {
            if let l = left, l.maxX > dock.minX - margin { left = nil }
            if let r = right, r.minX < dock.maxX + margin { right = nil }
        }
        if let l = left, let r = right, l.maxX + margin > r.minX { right = nil }

        return OverlayLayout(left: left, right: right)
    }
}
