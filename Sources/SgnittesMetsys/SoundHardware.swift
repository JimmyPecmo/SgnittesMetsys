import SwiftUI
import CoreAudio

struct SoundDevice: Identifiable {
    let id: AudioDeviceID
    let name: String
}

enum SoundHardware {
    private static let system = AudioObjectID(kAudioObjectSystemObject)
    private static func global(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        .init(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }

    static func defaultDevice(_ selector: AudioObjectPropertySelector) -> AudioDeviceID {
        var address = global(selector)
        var device: AudioDeviceID = 0
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &device) == noErr else { return 0 }
        return device
    }

    static func devices(input: Bool) -> [SoundDevice] {
        var address = global(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        let status = ids.withUnsafeMutableBytes { buffer in
            AudioObjectGetPropertyData(system, &address, 0, nil, &size, buffer.baseAddress!)
        }
        guard status == noErr else { return [] }
        return ids.compactMap { id in
            var streams = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams, mScope: input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
            var streamSize: UInt32 = 0
            guard AudioObjectGetPropertyDataSize(id, &streams, 0, nil, &streamSize) == noErr, streamSize > 0 else { return nil }
            var nameAddress = global(kAudioObjectPropertyName)
            var name: CFString = "" as CFString
            var nameSize = UInt32(MemoryLayout<CFString>.size)
            guard AudioObjectGetPropertyData(id, &nameAddress, 0, nil, &nameSize, &name) == noErr else { return nil }
            return SoundDevice(id: id, name: name as String)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func setDefault(_ device: AudioDeviceID, selector: AudioObjectPropertySelector) -> OSStatus {
        guard [kAudioHardwarePropertyDefaultInputDevice, kAudioHardwarePropertyDefaultOutputDevice, kAudioHardwarePropertyDefaultSystemOutputDevice].contains(selector),
              devices(input: selector == kAudioHardwarePropertyDefaultInputDevice).contains(where: { $0.id == device }) else { return -50 }
        var address = global(selector)
        var writable = DarwinBoolean(false)
        guard AudioObjectIsPropertySettable(system, &address, &writable) == noErr, writable.boolValue else { return -50 }
        var value = device
        return AudioObjectSetPropertyData(system, &address, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &value)
    }

    private static func gainAddress() -> AudioObjectPropertyAddress {
        .init(mSelector: kAudioDevicePropertyVolumeScalar, mScope: kAudioDevicePropertyScopeInput, mElement: kAudioObjectPropertyElementMain)
    }

    static func inputGain(device: AudioDeviceID) -> (value: Double?, writable: Bool) {
        var address = gainAddress()
        var value: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        guard device != 0, AudioObjectHasProperty(device, &address),
              AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr else { return (nil, false) }
        var writable = DarwinBoolean(false)
        let allowed = AudioObjectIsPropertySettable(device, &address, &writable) == noErr && writable.boolValue
        return (Double(value), allowed)
    }

    static func setInputGain(_ value: Double, device: AudioDeviceID) -> OSStatus {
        guard device == defaultDevice(kAudioHardwarePropertyDefaultInputDevice), inputGain(device: device).writable else { return -50 }
        var address = gainAddress()
        var scalar = Float32(max(0, min(1, value)))
        return AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &scalar)
    }
}

struct DevicePicker: View {
    let label: String
    let devices: [SoundDevice]
    let selected: AudioDeviceID
    let change: (AudioDeviceID) -> Void
    var body: some View {
        if devices.isEmpty {
            InfoRow(label: label, value: "Unavailable")
        } else {
            Picker(label, selection: Binding(get: { selected }, set: change)) {
                if !devices.contains(where: { $0.id == selected }) {
                    Text("Unavailable").tag(selected)
                }
                ForEach(devices) { device in
                    Text(device.name).tag(device.id)
                }
            }
        }
    }
}
