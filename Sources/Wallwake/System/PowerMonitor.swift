import Foundation
import IOKit.ps

@MainActor
final class PowerMonitor {
    struct Reading: Equatable {
        var onACPower: Bool
        var adapterWatts: Int?
        var batteryPercent: Int?
    }

    private(set) var reading: Reading
    var onChange: ((Reading) -> Void)?
    private var source: CFRunLoopSource?

    init() {
        reading = Self.read()
    }

    func start() {
        guard source == nil else { return }
        let context = Unmanaged.passUnretained(self).toOpaque()
        let callback: IOPowerSourceCallbackType = { context in
            guard let context else { return }
            let address = UInt(bitPattern: context)
            MainActor.assumeIsolated {
                let pointer = UnsafeMutableRawPointer(bitPattern: address)!
                Unmanaged<PowerMonitor>.fromOpaque(pointer).takeUnretainedValue().refresh()
            }
        }
        guard let created = IOPSNotificationCreateRunLoopSource(callback, context)?.takeRetainedValue() else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), created, .commonModes)
        source = created
    }

    func stop() {
        guard let source else { return }
        CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        self.source = nil
    }

    private func refresh() {
        let latest = Self.read()
        guard latest != reading else { return }
        reading = latest
        onChange?(latest)
    }

    nonisolated static func read() -> Reading {
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let providing = IOPSGetProvidingPowerSourceType(info).takeUnretainedValue() as String
        let details = IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() as? [String: Any]
        let watts = details?[kIOPSPowerAdapterWattsKey] as? Int
        let sources = IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef]
        let percent = sources.lazy.compactMap { source -> Int? in
            guard let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let max = description[kIOPSMaxCapacityKey] as? Int, max > 0 else { return nil }
            return current * 100 / max
        }.first
        return Reading(onACPower: providing == kIOPMACPowerKey, adapterWatts: watts, batteryPercent: percent)
    }
}
