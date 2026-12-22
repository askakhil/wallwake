import AppKit
import SwiftUI
import WallwakeCore

enum StatusVariant: CaseIterable {
    case full, iconsOnly, dotOnly
}

struct StatusPill: View {
    let state: OverlayState
    var variant: StatusVariant = .full
    var height: CGFloat? = nil
    private let maxBadges = 5

    var body: some View {
        HStack(spacing: 10) {
            if state.lidClosedActive || state.lidFailing { LidChip(color: state.lidFailing ? .red : .orange) }
            Circle()
                .fill(tint)
                .frame(width: 9, height: 9)
                .shadow(color: tint.opacity(0.9), radius: 4)

            if variant == .full {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.system(size: 12, weight: .semibold))
                    Text(subtitle).font(.system(size: 10, weight: lidAccent == nil ? .regular : .bold))
                        .foregroundStyle(lidAccent ?? Color.secondary)
                }
            }

            if variant != .dotOnly, !state.badges.isEmpty {
                if variant == .full {
                    Rectangle().fill(.white.opacity(0.15)).frame(width: 1, height: 24)
                }
                HStack(spacing: 4) {
                    ForEach(state.badges.prefix(maxBadges)) { badge in
                        Image(nsImage: badge.icon)
                            .resizable()
                            .frame(width: 20, height: 20)
                            .overlay(alignment: .bottomTrailing) {
                                if badge.holdsDisplay {
                                    Circle().fill(.green).frame(width: 6, height: 6)
                                        .overlay(Circle().stroke(.black.opacity(0.6), lineWidth: 1))
                                }
                            }
                    }
                    if state.badges.count > maxBadges {
                        Text("+\(state.badges.count - maxBadges)")
                            .font(.system(size: 10, weight: .medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .modifier(PillChrome(height: height, accent: lidAccent))
    }

    private var lidAccent: Color? {
        state.lidFailing ? .red : (state.lidClosedActive ? .orange : nil)
    }

    private var tint: Color {
        switch state.status {
        case .displayAwake: .green
        case .systemAwakeOnly: .orange
        case .sleepAllowed: .gray
        }
    }

    private var title: String {
        switch state.status {
        case .displayAwake: "Awake"
        case .systemAwakeOnly: "Screen can lock"
        case .sleepAllowed: "Can sleep"
        }
    }

    private var subtitle: String {
        if state.lidFailing { return "LID-CLOSED MODE FAILED" }
        if state.lidClosedActive { return "LID-CLOSED MODE ON" }
        if state.wallwakeHolding { return "Wallwake · on power" }
        if state.mode == .off { return "Wallwake off" }
        return state.metrics.onACPower ? "Plugged in · Wallwake idle" : "On battery · normal sleep"
    }
}

/// Bright laptop badge: amber while lid-closed mode is holding the Mac awake, red when it failed.
struct LidChip: View {
    var color: Color = .orange

    var body: some View {
        Image(systemName: "laptopcomputer")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.black)
            .frame(width: 32, height: 26)
            .background(color, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .shadow(color: color.opacity(0.9), radius: 6)
    }
}

struct StatsPill: View {
    let values: MetricValues
    let rows: StatsRows
    var compact = false
    var hidden = 0
    var height: CGFloat? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !rows.top.isEmpty { row(rows.top, showsHidden: rows.bottom.isEmpty) }
            if !rows.bottom.isEmpty { row(rows.bottom, showsHidden: true) }
        }
        .modifier(PillChrome(height: height))
    }

    private func row(_ kinds: [MetricKind], showsHidden: Bool) -> some View {
        HStack(spacing: compact ? 8 : 11) {
            ForEach(kinds, id: \.self) { kind in
                ModuleView(kind: kind, values: values, compact: compact)
            }
            if showsHidden, hidden > 0 {
                Text("+\(hidden)")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct ModuleView: View {
    let kind: MetricKind
    let values: MetricValues
    let compact: Bool

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(tint)
                .fixedSize()
                .frame(minWidth: 11)
            if !compact {
                Text(MetricFormat.label(kind))
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            Text(MetricFormat.value(kind, values))
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: minValueWidth, alignment: .leading)
        }
        .fixedSize()
        .animation(.easeInOut(duration: 0.2), value: compact)
    }

    private var symbol: String {
        switch kind {
        case .power: "bolt.fill"
        case .battery:
            switch values.batteryPercent ?? 100 {
            case ..<20: "battery.25percent"
            case ..<50: "battery.50percent"
            case ..<85: "battery.75percent"
            default: "battery.100percent"
            }
        case .download: "arrow.down"
        case .upload: "arrow.up"
        case .cpu: "cpu"
        case .gpu: "cube"
        case .ram: "memorychip"
        case .temp: "thermometer.medium"
        }
    }

    private var tint: Color {
        switch kind {
        case .power: values.onACPower ? .yellow : .secondary
        case .battery: (values.batteryPercent ?? 100) < 20 ? .red : .secondary
        case .download: .cyan
        case .upload: .pink
        case .temp: (values.temperatureCelsius ?? 0) >= 85 ? .red : .secondary
        default: .secondary
        }
    }

    /// Fixed minimum widths keep the pill from jittering as numbers change.
    private var minValueWidth: CGFloat {
        switch kind {
        case .download, .upload: 54
        case .power, .ram: 44
        case .battery, .cpu, .gpu: 30
        case .temp: 32
        }
    }
}

/// Pill background. With a known Dock height the pill takes exactly that height and a
/// Dock-like corner radius, with its content centered vertically.
struct PillChrome: ViewModifier {
    var height: CGFloat?
    var accent: Color? = nil

    private var radius: CGFloat {
        guard let height else { return 12 }
        return min(height * 0.32, 26)
    }

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let sized = content
            .padding(.horizontal, height == nil ? 12 : max(12, radius * 0.6))
            .padding(.vertical, height == nil ? 7 : 0)
            .frame(height: height)
        return sized
            .background(VisualEffectBackground())
            .clipShape(shape)
            .overlay(shape.strokeBorder(accent ?? .white.opacity(0.12), lineWidth: accent == nil ? 1 : 2))
            .shadow(color: accent?.opacity(0.7) ?? .clear, radius: accent == nil ? 0 : 8)
            .environment(\.colorScheme, .dark)
            .fixedSize()
    }
}

private struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
