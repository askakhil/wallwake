public enum StatusReport {
    public static func text(onACPower: Bool, adapterWatts: Int?, snapshot: AssertionSnapshot) -> String {
        let power = onACPower
            ? "AC" + (adapterWatts.map { " (\($0) W adapter)" } ?? "")
            : "Battery"
        let status: String
        switch snapshot.status() {
        case .displayAwake: status = "● display awake: screen will not sleep or lock"
        case .systemAwakeOnly: status = "◐ system awake only: display can still sleep and lock"
        case .sleepAllowed: status = "○ nothing holding: Mac can sleep"
        }

        var lines = ["Power:   \(power)", "Status:  \(status)"]
        guard !snapshot.holders.isEmpty else { return lines.joined(separator: "\n") }

        lines.append("Holders:")
        let nameWidth = snapshot.holders.map { "\($0.processName) (\($0.pid))".count }.max() ?? 0
        for holder in snapshot.holders {
            let label = "\(holder.processName) (\(holder.pid))"
            let padded = label + String(repeating: " ", count: nameWidth - label.count)
            let kinds = holder.kinds.sorted().map(\.rawValue).joined(separator: "+")
            let kindsPadded = kinds + String(repeating: " ", count: max(0, 14 - kinds.count))
            lines.append("  \(padded)  \(kindsPadded)  \(holder.reasons.joined(separator: "; "))")
        }
        return lines.joined(separator: "\n")
    }
}
