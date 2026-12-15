import Foundation
import WallwakeCore

enum PolicyStore {
    private static let enabledKey = "enabled"
    private static let displayKey = "keepDisplayAwake"
    static let showMenuBarIconKey = "showMenuBarIcon"

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [enabledKey: true, displayKey: true, showMenuBarIconKey: true])
    }

    static func load() -> AwakePolicy {
        let defaults = UserDefaults.standard
        return AwakePolicy(enabled: defaults.bool(forKey: enabledKey), keepDisplayAwake: defaults.bool(forKey: displayKey))
    }

    static func save(_ policy: AwakePolicy) {
        let defaults = UserDefaults.standard
        defaults.set(policy.enabled, forKey: enabledKey)
        defaults.set(policy.keepDisplayAwake, forKey: displayKey)
    }

    static var showMenuBarIcon: Bool {
        UserDefaults.standard.bool(forKey: showMenuBarIconKey)
    }
}
