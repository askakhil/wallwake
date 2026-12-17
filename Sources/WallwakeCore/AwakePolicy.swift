public struct AwakeDecision: Equatable, Sendable {
    public var holdSystemAwake: Bool
    public var holdDisplayAwake: Bool

    public init(holdSystemAwake: Bool, holdDisplayAwake: Bool) {
        self.holdSystemAwake = holdSystemAwake
        self.holdDisplayAwake = holdDisplayAwake
    }

    public static let release = AwakeDecision(holdSystemAwake: false, holdDisplayAwake: false)
}

public struct AwakePolicy: Equatable, Sendable {
    public var enabled: Bool
    public var keepDisplayAwake: Bool

    public init(enabled: Bool = true, keepDisplayAwake: Bool = true) {
        self.enabled = enabled
        self.keepDisplayAwake = keepDisplayAwake
    }

    /// `lidModeActive`: the lid-closed override is on. On battery it also holds the display
    /// (unless `lidAllowsLock`), otherwise the battery display-sleep timer turns the screen
    /// off and macOS locks it.
    public func decision(onACPower: Bool, lidModeActive: Bool = false, lidAllowsLock: Bool = false) -> AwakeDecision {
        if lidModeActive, !onACPower {
            return AwakeDecision(holdSystemAwake: true, holdDisplayAwake: !lidAllowsLock)
        }
        guard enabled, onACPower else { return .release }
        return AwakeDecision(holdSystemAwake: true, holdDisplayAwake: keepDisplayAwake)
    }
}
