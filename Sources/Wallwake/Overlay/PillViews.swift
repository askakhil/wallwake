import AppKit
import SwiftUI
import WallwakeCore

struct StatusPill: View {
    let model: OverlayModel
    private let maxBadges = 5

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(tint)
                .frame(width: 9, height: 9)
                .shadow(color: tint.opacity(0.9), radius: 4)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            if !model.badges.isEmpty {
                Rectangle()
                    .fill(.white.opacity(0.15))
                    .frame(width: 1, height: 24)
                HStack(spacing: 4) {
                    ForEach(model.badges.prefix(maxBadges)) { badge in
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
                    if model.badges.count > maxBadges {
                        Text("+\(model.badges.count - maxBadges)")
                            .font(.system(size: 10, weight: .medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .modifier(PillChrome())
    }

    private var tint: Color {
        switch model.status {
        case .displayAwake: .green
        case .systemAwakeOnly: .orange
        case .sleepAllowed: .gray
        }
    }

    private var title: String {
        switch model.status {
        case .displayAwake: "Awake"
        case .systemAwakeOnly: "Screen can lock"
        case .sleepAllowed: "Can sleep"
        }
    }

    private var subtitle: String {
        if model.wallwakeHolding { return "Wallwake · on power" }
        return model.onACPower ? "Plugged in · Wallwake off" : "On battery · Wallwake off"
    }
}

struct PowerPill: View {
    let model: OverlayModel

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: model.onACPower ? "bolt.fill" : "battery.75percent")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(model.onACPower ? .yellow : .secondary)
            Text(label)
                .font(.system(size: 12, weight: .medium).monospacedDigit())
        }
        .modifier(PillChrome())
    }

    private var label: String {
        var parts: [String] = []
        if model.onACPower, let watts = model.adapterWatts { parts.append("\(watts) W") }
        if let percent = model.batteryPercent { parts.append("\(percent)%") }
        if parts.isEmpty { parts.append(model.onACPower ? "AC" : "Battery") }
        return parts.joined(separator: " · ")
    }
}

private struct PillChrome: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(VisualEffectBackground())
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(.white.opacity(0.12), lineWidth: 1)
            )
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
