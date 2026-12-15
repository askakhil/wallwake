public enum MetricKind: String, CaseIterable, Codable, Sendable {
    case power, battery, download, upload, cpu, gpu, ram, temp

    public var title: String {
        switch self {
        case .power: "Power draw"
        case .battery: "Battery"
        case .download: "Download speed"
        case .upload: "Upload speed"
        case .cpu: "CPU"
        case .gpu: "GPU"
        case .ram: "Memory"
        case .temp: "Temperature"
        }
    }
}

public enum MetricRow: String, Codable, Sendable, CaseIterable {
    case top, bottom
}

public struct ModuleSetting: Codable, Equatable, Sendable {
    public var kind: MetricKind
    public var enabled: Bool
    public var row: MetricRow

    public init(kind: MetricKind, enabled: Bool, row: MetricRow) {
        self.kind = kind
        self.enabled = enabled
        self.row = row
    }
}

public struct StatsRows: Equatable, Sendable {
    public var top: [MetricKind]
    public var bottom: [MetricKind]

    public init(top: [MetricKind], bottom: [MetricKind]) {
        self.top = top
        self.bottom = bottom
    }

    public var count: Int { top.count + bottom.count }
    public var isEmpty: Bool { count == 0 }

    /// Drops the last module of the longer row (bottom wins ties) to make room.
    public func droppingOne() -> StatsRows {
        var copy = self
        if copy.bottom.count >= copy.top.count, !copy.bottom.isEmpty { copy.bottom.removeLast() }
        else if !copy.top.isEmpty { copy.top.removeLast() }
        return copy
    }
}

/// Which stats show in the power pill, in which row, and in what order (array order).
public struct ModuleConfig: Codable, Equatable, Sendable {
    public var modules: [ModuleSetting]

    public init(modules: [ModuleSetting]) {
        self.modules = modules
    }

    public static let `default` = ModuleConfig(modules: [
        .init(kind: .power, enabled: true, row: .top),
        .init(kind: .battery, enabled: true, row: .top),
        .init(kind: .download, enabled: true, row: .top),
        .init(kind: .upload, enabled: true, row: .top),
        .init(kind: .cpu, enabled: true, row: .bottom),
        .init(kind: .gpu, enabled: true, row: .bottom),
        .init(kind: .ram, enabled: true, row: .bottom),
        .init(kind: .temp, enabled: true, row: .bottom),
    ])

    public var rows: StatsRows {
        let shown = modules.filter(\.enabled)
        return StatsRows(
            top: shown.filter { $0.row == .top }.map(\.kind),
            bottom: shown.filter { $0.row == .bottom }.map(\.kind)
        )
    }

    public var enabledKinds: Set<MetricKind> { Set(modules.filter(\.enabled).map(\.kind)) }

    public func setting(for kind: MetricKind) -> ModuleSetting? {
        modules.first { $0.kind == kind }
    }

    public mutating func setEnabled(_ kind: MetricKind, _ enabled: Bool) {
        guard let index = modules.firstIndex(where: { $0.kind == kind }) else { return }
        modules[index].enabled = enabled
    }

    /// Moves a module to the end of another row.
    public mutating func setRow(_ kind: MetricKind, _ row: MetricRow) {
        guard let index = modules.firstIndex(where: { $0.kind == kind }), modules[index].row != row else { return }
        var setting = modules.remove(at: index)
        setting.row = row
        modules.append(setting)
    }

    /// Swaps a module with its visible neighbour in the same row (`offset` -1 = left, +1 = right).
    public mutating func move(_ kind: MetricKind, by offset: Int) {
        guard let current = modules.firstIndex(where: { $0.kind == kind }) else { return }
        let row = modules[current].row
        let peers = modules.indices.filter { modules[$0].row == row && modules[$0].enabled }
        guard let position = peers.firstIndex(of: current) else { return }
        let target = position + offset
        guard peers.indices.contains(target) else { return }
        modules.swapAt(current, peers[target])
    }

    /// Adds any module missing from a saved config (new versions), and drops duplicates.
    public func normalized() -> ModuleConfig {
        var seen = Set<MetricKind>()
        var result = modules.filter { seen.insert($0.kind).inserted }
        for setting in ModuleConfig.default.modules where !seen.contains(setting.kind) {
            result.append(ModuleSetting(kind: setting.kind, enabled: false, row: setting.row))
        }
        return ModuleConfig(modules: result)
    }
}
