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

    static var lidMode: LidModePolicy {
        get {
            LidModePolicy(
                enabled: UserDefaults.standard.bool(forKey: "lidClosedMode"),
                allowOnBattery: true,
                batteryLimit: Self.lidBatteryLimit,
                allowLock: UserDefaults.standard.bool(forKey: "lidAllowLock")
            )
        }
        set {
            UserDefaults.standard.set(newValue.enabled, forKey: "lidClosedMode")
            UserDefaults.standard.set(newValue.allowLock, forKey: "lidAllowLock")
        }
    }

    static var lidBatteryLimit: TimeInterval {
        get {
            guard let v = UserDefaults.standard.object(forKey: "lidBatteryLimit") as? Double else { return LidModePolicy.defaultBatteryLimit }
            return v <= 0 ? .infinity : v
        }
        set { UserDefaults.standard.set(newValue.isFinite ? newValue : 0, forKey: "lidBatteryLimit") }
    }

    private static let modulesKey = "modules"

    static func loadModules() -> ModuleConfig {
        guard let data = UserDefaults.standard.data(forKey: modulesKey),
              let config = try? JSONDecoder().decode(ModuleConfig.self, from: data) else { return .default }
        return config.normalized()
    }

    static func saveModules(_ config: ModuleConfig) {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: modulesKey)
        }
    }
}
