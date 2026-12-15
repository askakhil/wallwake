public enum AwakeMode: String, CaseIterable, Sendable {
    case macAndScreen
    case macOnly
    case off

    public init(policy: AwakePolicy) {
        if !policy.enabled { self = .off }
        else { self = policy.keepDisplayAwake ? .macAndScreen : .macOnly }
    }

    public var policy: AwakePolicy {
        switch self {
        case .macAndScreen: AwakePolicy(enabled: true, keepDisplayAwake: true)
        case .macOnly: AwakePolicy(enabled: true, keepDisplayAwake: false)
        case .off: AwakePolicy(enabled: false, keepDisplayAwake: true)
        }
    }

    public var menuTitle: String {
        switch self {
        case .macAndScreen: "Keep Mac and screen on (no auto-lock)"
        case .macOnly: "Keep Mac on, let screen sleep & lock"
        case .off: "Off: normal sleep"
        }
    }
}

extension AwakeStatus {
    public func headline(onACPower: Bool, mode: AwakeMode) -> String {
        if !onACPower, self == .sleepAllowed { return "○ On battery: normal sleep" }
        switch self {
        case .displayAwake: return "● Awake: screen won't sleep or lock"
        case .systemAwakeOnly: return "◐ Mac awake: screen can sleep and lock"
        case .sleepAllowed: return mode == .off ? "○ Wallwake off: normal sleep" : "○ Can sleep"
        }
    }
}
