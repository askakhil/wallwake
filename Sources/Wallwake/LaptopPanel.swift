import AppKit
import SwiftUI
import WallwakeCore

@MainActor
final class LaptopPanelModel: ObservableObject {
    @Published var onACPower = false
    @Published var batteryPercent: Int?
    @Published var lidModeEnabled = false
    @Published var lidActive = false
    @Published var lidFailing = false
    @Published var limit = LidModePolicy.defaultBatteryLimit
    @Published var allowLock = false
    @Published var remaining: TimeInterval?

    var toggleLid: () -> Void = {}
    var cycleLimit: () -> Void = {}
    var toggleLock: () -> Void = {}

    static let limits: [TimeInterval] = [1800, 3600, 7200, 14400, .infinity]

    static func limitName(_ value: TimeInterval) -> String {
        guard value.isFinite else { return "No limit" }
        let minutes = Int(value / 60)
        return minutes < 60 ? "\(minutes)m idle" : "\(minutes / 60)h idle"
    }
}

struct LaptopPanelView: View {
    @ObservedObject var model: LaptopPanelModel

    private var closed: Bool { model.lidModeEnabled }

    var body: some View {
        VStack(spacing: 12) {
            drawing
            HStack(spacing: 8) {
                chip(closed ? "Open lid" : "Close lid", symbol: closed ? "laptopcomputer" : "laptopcomputer.slash", tint: closed ? .orange : nil, action: model.toggleLid)
                chip(timerText, symbol: "timer", tint: nil, action: model.cycleLimit)
                    .help("On battery, lid-closed mode stops after this long with no keyboard, mouse or call. Click to change.")
                chip(model.allowLock ? "Can lock" : "No lock", symbol: model.allowLock ? "lock" : "lock.open", tint: nil, action: model.toggleLock)
                    .help("On battery with lid-closed mode on: let the screen turn off and lock, or keep it unlocked.")
            }
            Text(statusLine)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(width: 340)
    }

    private var timerText: String {
        if let left = model.remaining, model.lidActive {
            let minutes = Int(left / 60)
            return minutes >= 60 ? "\(minutes / 60)h \(minutes % 60)m left" : "\(minutes)m left"
        }
        return LaptopPanelModel.limitName(model.limit)
    }

    private var statusLine: String {
        guard closed else { return "Lid open: normal behaviour when you shut it. Click Close lid to keep the Mac awake with the lid shut." }
        let lock = model.allowLock ? "screen may lock" : "screen won't lock"
        if model.lidFailing { return "Lid-closed mode is NOT working: macOS refused the sleep override. Retrying every 30 seconds." }
        if model.onACPower { return "Lid-closed mode on. Plugged in: stays awake with no time limit." }
        if !model.lidActive {
            let low = (model.batteryPercent ?? 100) <= LidModePolicy.minimumBatteryPercent
            return "Lid-closed mode paused: \(low ? "the battery is almost empty" : "the idle limit has passed"), so the Mac can sleep."
        }
        return model.limit.isFinite
            ? "Lid-closed mode on. On battery: stays awake until \(Int(model.limit / 60)) min with no input or call, \(lock)."
            : "Lid-closed mode on. On battery: stays awake until \(LidModePolicy.minimumBatteryPercent)% battery, \(lock)."
    }

    private var batteryColor: Color {
        guard let pct = model.batteryPercent, !model.onACPower else { return .green }
        return pct <= 10 ? .red : (pct <= 20 ? .orange : .green)
    }

    private var batterySymbol: String {
        if model.onACPower { return "battery.100.bolt" }
        let pct = model.batteryPercent ?? 100
        switch pct {
        case 88...: return "battery.100"
        case 63..<88: return "battery.75"
        case 38..<63: return "battery.50"
        case 13..<38: return "battery.25"
        default: return "battery.0"
        }
    }

    private var drawing: some View {
        laptop.frame(maxWidth: .infinity).frame(height: 132)
    }

    private var cable: some View {
        HStack(spacing: 0) {
            Image(systemName: model.onACPower ? "powerplug.fill" : "powerplug")
                .font(.system(size: 17, weight: .medium))
                .overlay(alignment: .bottom) {
                    Text(model.onACPower ? "Plugged in" : "Unplugged")
                        .font(.system(size: 9, weight: .medium))
                        .fixedSize()
                        .offset(y: 16)
                }
            .foregroundStyle(model.onACPower ? Color.green : Color.secondary.opacity(0.6))
            .frame(width: 60)
            Rectangle()
                .fill(model.onACPower ? Color.green.opacity(0.8) : Color.secondary.opacity(0.25))
                .frame(width: 14, height: 3)
                .opacity(model.onACPower ? 1 : 0.5)
        }
    }

    private var laptop: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(Color(white: 0.22))
                RoundedRectangle(cornerRadius: 4)
                    .fill(closed ? Color.orange.opacity(0.25) : Color.accentColor.opacity(0.35))
                    .padding(5)
                if !closed {
                    VStack(spacing: 3) {
                        Image(systemName: "bolt.fill").font(.system(size: 14))
                        Text("Awake").font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                }
            }
            .frame(width: 150, height: 92)
            .scaleEffect(x: 1, y: closed ? 0.07 : 1, anchor: .bottom)
            .shadow(color: closed ? .orange.opacity(0.9) : .clear, radius: 6)
            HStack(spacing: 0) {
                cable.frame(width: 74)
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(white: 0.55))
                    .frame(width: 184, height: 9)
                Spacer().frame(width: 74)
            }
            HStack(spacing: 4) {
                Image(systemName: batterySymbol)
                    .font(.system(size: 14))
                    .foregroundStyle(batteryColor)
                Text(model.batteryPercent.map { "\($0)%" } ?? "—")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            .padding(.top, 6)
            if closed {
                Text(model.lidFailing ? "LID-CLOSED MODE FAILED" : (model.lidActive ? "LID-CLOSED MODE ON" : "LID-CLOSED MODE PAUSED"))
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(model.lidFailing ? Color.red : (model.lidActive ? Color.orange : Color.secondary))
                    .padding(.top, 2)
            }
        }
        .frame(height: 132, alignment: .bottom)
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: closed)
    }

    private func chip(_ title: String, symbol: String, tint: Color?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 11, weight: .semibold))
                Text(title).font(.system(size: 11, weight: .medium)).lineLimit(1)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 7).fill((tint ?? .secondary).opacity(tint == nil ? 0.15 : 0.3)))
            .foregroundStyle(tint ?? .primary)
        }
        .buttonStyle(.plain)
    }
}
