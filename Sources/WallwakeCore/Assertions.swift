public struct AssertionRecord: Equatable, Sendable {
    public var pid: Int32
    public var processName: String
    public var type: String
    public var name: String
    public var level: Int

    public init(pid: Int32, processName: String, type: String, name: String, level: Int = 255) {
        self.pid = pid
        self.processName = processName
        self.type = type
        self.name = name
        self.level = level
    }
}

public enum AssertionKind: String, CaseIterable, Comparable, Sendable {
    case display
    case system

    public static func classify(_ type: String) -> AssertionKind? {
        switch type {
        case "PreventUserIdleDisplaySleep", "NoDisplaySleepAssertion":
            return .display
        case "PreventUserIdleSystemSleep", "NoIdleSleepAssertion", "PreventSystemSleep", "DenySystemSleep":
            return .system
        default:
            return nil
        }
    }

    public static func < (lhs: AssertionKind, rhs: AssertionKind) -> Bool {
        lhs == .display && rhs == .system
    }
}

public struct AwakeHolder: Equatable, Sendable, Identifiable {
    public var pid: Int32
    public var processName: String
    public var kinds: Set<AssertionKind>
    public var reasons: [String]

    public var id: Int32 { pid }
    public var holdsDisplay: Bool { kinds.contains(.display) }
}

public enum AwakeStatus: Equatable, Sendable {
    case displayAwake
    case systemAwakeOnly
    case sleepAllowed
}

public struct AssertionSnapshot: Equatable, Sendable {
    public static let defaultIgnoredProcesses: Set<String> = ["powerd", "WindowServer"]

    public var holders: [AwakeHolder]

    public init(holders: [AwakeHolder]) {
        self.holders = holders
    }

    public init(
        records: [AssertionRecord],
        ignoring ignored: Set<String> = AssertionSnapshot.defaultIgnoredProcesses,
        ownPID: Int32? = nil
    ) {
        var byPID: [Int32: AwakeHolder] = [:]
        for record in records where record.level > 0 {
            guard !ignored.contains(record.processName), record.pid != ownPID,
                  let kind = AssertionKind.classify(record.type) else { continue }
            var holder = byPID[record.pid]
                ?? AwakeHolder(pid: record.pid, processName: record.processName, kinds: [], reasons: [])
            holder.kinds.insert(kind)
            if !record.name.isEmpty, !holder.reasons.contains(record.name) {
                holder.reasons.append(record.name)
            }
            byPID[record.pid] = holder
        }
        holders = byPID.values.sorted {
            if $0.holdsDisplay != $1.holdsDisplay { return $0.holdsDisplay }
            return $0.processName.lowercased() < $1.processName.lowercased()
        }
    }

    /// True while an app is recording from a microphone, e.g. during a voice call.
    /// CoreAudio holds a sleep blocker named after the input device for as long as it runs.
    public static func microphoneInUse(records: [AssertionRecord]) -> Bool {
        records.contains {
            $0.level > 0 && $0.processName == "coreaudiod"
                && ($0.name.contains(":input.") || $0.name.contains("Microphone"))
        }
    }

    public func status(wallwake: AwakeDecision = .release) -> AwakeStatus {
        if wallwake.holdDisplayAwake || holders.contains(where: \.holdsDisplay) { return .displayAwake }
        if wallwake.holdSystemAwake || !holders.isEmpty { return .systemAwakeOnly }
        return .sleepAllowed
    }
}
