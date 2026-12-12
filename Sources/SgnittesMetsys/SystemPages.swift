import SwiftUI
import AppKit
import CoreAudio
import CoreWLAN
import UniformTypeIdentifiers

struct AudioState {
    var device: AudioDeviceID = 0
    var name = "Unavailable"
    var volume: Double?
    var muted: Bool?
    var canSetVolume = false
    var canSetMute = false
    var volumeElement: AudioObjectPropertyElement = kAudioObjectPropertyElementMain
}

enum SystemAudio {
    static func address(_ selector: AudioObjectPropertySelector, element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain) -> AudioObjectPropertyAddress {
        .init(mSelector: selector, mScope: kAudioDevicePropertyScopeOutput, mElement: element)
    }

    static func read() -> AudioState {
        var result = AudioState()
        var defaultAddress = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &defaultAddress, 0, nil, &size, &device) == noErr, device != 0 else { return result }
        result.device = device
        var nameAddress = AudioObjectPropertyAddress(mSelector: kAudioObjectPropertyName, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var name: CFString = "" as CFString
        size = UInt32(MemoryLayout<CFString>.size)
        if AudioObjectGetPropertyData(device, &nameAddress, 0, nil, &size, &name) == noErr {
            result.name = name as String
        }
        var volumeAddress = address(kAudioDevicePropertyVolumeScalar)
        var volume: Float32 = 0
        size = UInt32(MemoryLayout<Float32>.size)
        if AudioObjectHasProperty(device, &volumeAddress),
           AudioObjectGetPropertyData(device, &volumeAddress, 0, nil, &size, &volume) == noErr {
            result.volume = Double(volume)
            var writable = DarwinBoolean(false)
            result.canSetVolume = AudioObjectIsPropertySettable(device, &volumeAddress, &writable) == noErr && writable.boolValue
        }
        var muteAddress = address(kAudioDevicePropertyMute)
        var mute: UInt32 = 0
        size = UInt32(MemoryLayout<UInt32>.size)
        if AudioObjectHasProperty(device, &muteAddress),
           AudioObjectGetPropertyData(device, &muteAddress, 0, nil, &size, &mute) == noErr {
            result.muted = mute != 0
            var writable = DarwinBoolean(false)
            result.canSetMute = AudioObjectIsPropertySettable(device, &muteAddress, &writable) == noErr && writable.boolValue
        }
        return result
    }

    static func setVolume(_ value: Double, device: AudioDeviceID) -> OSStatus {
        var property = address(kAudioDevicePropertyVolumeScalar)
        var scalar = Float32(max(0, min(1, value)))
        return AudioObjectSetPropertyData(device, &property, 0, nil, UInt32(MemoryLayout<Float32>.size), &scalar)
    }

    static func setMute(_ value: Bool, device: AudioDeviceID) -> OSStatus {
        var property = address(kAudioDevicePropertyMute)
        var scalar: UInt32 = value ? 1 : 0
        return AudioObjectSetPropertyData(device, &property, 0, nil, UInt32(MemoryLayout<UInt32>.size), &scalar)
    }
}

struct SoundPage: View {
    @State private var audio = AudioState()
    @State private var error = ""
    @State private var dragging = false
    @State private var volumeDraft = 0.0
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var body: some View {
        PaneIntro(pane: panes.first { $0.title == "Sound" }!, description: "View and adjust the current audio output device.")
        Text("Output").font(.headline)
        SettingsCard {
            InfoRow(label: "Output device", value: audio.name)
            Divider()
            if audio.volume != nil {
                HStack {
                    Text("Output volume")
                    Spacer()
                    Image(systemName: "speaker.fill")
                    Slider(value: Binding(get: { dragging ? volumeDraft : audio.volume ?? 0 }, set: { volumeDraft = $0; if !dragging { applyVolume($0) } }), in: 0...1, onEditingChanged: { active in
                        if active { volumeDraft = audio.volume ?? 0; dragging = true }
                        else { dragging = false; applyVolume(volumeDraft) }
                    })
                    .frame(maxWidth: 200)
                    .disabled(!audio.canSetVolume)
                    Image(systemName: "speaker.wave.3.fill")
                }
            } else {
                Text("This device does not expose a master volume control.").foregroundStyle(.secondary)
            }
            if audio.muted != nil {
                Divider()
                Toggle("Mute", isOn: Binding(get: { audio.muted ?? false }, set: {
                    let status = SystemAudio.setMute($0, device: audio.device)
                    error = status == noErr ? "" : "Mute could not be changed (\(status))."
                    refresh()
                })).toggleStyle(.switch).disabled(!audio.canSetMute)
            }
        }
        if !error.isEmpty { Text(error).foregroundStyle(.red) }
        NativeFallback(title: "additional sound settings")
        Color.clear.frame(height: 0)
            .onAppear { refresh() }
            .onReceive(timer) { _ in if !dragging { refresh() } }
    }

    private func refresh() { audio = SystemAudio.read() }
    private func applyVolume(_ value: Double) {
        let status = SystemAudio.setVolume(value, device: audio.device)
        error = status == noErr ? "" : "Volume could not be changed (\(status))."
        refresh()
    }
}

struct WallpaperPage: View {
    @State private var current: URL?
    @State private var error = ""
    @State private var selectedURL: URL?
    @State private var confirm = false
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()
    var body: some View {
        PaneIntro(pane: panes.first { $0.title == "Wallpaper" }!, description: "Choose an image for the main display.")
        SettingsCard {
            if let current, let image = NSImage(contentsOf: current) {
                Image(nsImage: image).resizable().scaledToFill()
                    .frame(height: 200).frame(maxWidth: .infinity)
                    .clipped().clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8).fill(.quaternary).frame(height: 150)
                    .overlay(Image(systemName: "photo").font(.largeTitle).foregroundStyle(.secondary))
            }
            InfoRow(label: "Current wallpaper", value: current?.lastPathComponent ?? "Unavailable")
            Button("Choose Photo…") {
                let panel = NSOpenPanel()
                panel.allowedContentTypes = [.image]
                panel.allowsMultipleSelection = false
                panel.canChooseDirectories = false
                if panel.runModal() == .OK, let url = panel.url {
                    selectedURL = url
                    confirm = true
                }
            }
        }
        if !error.isEmpty { Text(error).foregroundStyle(.red) }
        NativeFallback(title: "other wallpaper options")
        Color.clear.frame(height: 0)
            .onAppear { refresh() }
            .onReceive(timer) { _ in refresh() }
            .confirmationDialog("Change the main display wallpaper?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Change Wallpaper") { apply() }
                Button("Cancel", role: .cancel) {}
            }
    }

    private func refresh() {
        if let screen = NSScreen.main { current = NSWorkspace.shared.desktopImageURL(for: screen) }
    }

    private func apply() {
        guard let url = selectedURL, let screen = NSScreen.main else { return }
        do {
            try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [:])
            error = ""
            refresh()
        } catch let problem { error = problem.localizedDescription }
    }
}

struct AboutMacPage: View {
    private let info = ProcessInfo.processInfo
    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: "desktopcomputer").font(.system(size: 56)).foregroundStyle(.secondary)
            Text("Mac").font(.largeTitle.bold())
            Text(info.operatingSystemVersionString).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding(.vertical, 16)
        SettingsCard {
            InfoRow(label: "Name", value: Host.current().localizedName ?? "Mac")
            Divider()
            InfoRow(label: "Memory", value: ByteCountFormatter.string(fromByteCount: Int64(info.physicalMemory), countStyle: .memory))
            Divider()
            InfoRow(label: "CPU cores", value: String(info.processorCount))
            Divider()
            InfoRow(label: "macOS", value: info.operatingSystemVersionString)
        }
        NativeFallback(title: "more information about this Mac")
    }
}

struct StoragePage: View {
    private var volume: URLResourceValues? {
        try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey])
    }
    var body: some View {
        Text("Storage").font(.title2.bold())
        SettingsCard {
            if let total = volume?.volumeTotalCapacity, let free = volume?.volumeAvailableCapacity, total > 0 {
                let used = max(0, total - free)
                InfoRow(label: "Used", value: ByteCountFormatter.string(fromByteCount: Int64(used), countStyle: .file))
                ProgressView(value: Double(used), total: Double(total))
                InfoRow(label: "Capacity", value: ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file))
                InfoRow(label: "Available", value: ByteCountFormatter.string(fromByteCount: Int64(free), countStyle: .file))
            } else {
                Text("Storage information is unavailable.").foregroundStyle(.secondary)
            }
        }
        NativeFallback(title: "storage management")
    }
}

struct DisplayPage: View {
    var body: some View {
        PaneIntro(pane: panes.first { $0.title == "Displays" }!, description: "Information about connected displays.")
        ForEach(Array(NSScreen.screens.enumerated()), id: \.offset) { _, screen in
            SettingsCard {
                Label(screen.localizedName, systemImage: "display").font(.headline)
                InfoRow(label: "Logical resolution", value: "\(Int(screen.frame.width)) × \(Int(screen.frame.height))")
                InfoRow(label: "Scale", value: String(format: "%.1f×", screen.backingScaleFactor))
            }
        }
        NativeFallback(title: "display configuration")
    }
}

struct AccessibilityPage: View {
    var body: some View {
        PaneIntro(pane: panes.first { $0.title == "Accessibility" }!, description: "Current accessibility display preferences.")
        TimelineView(.periodic(from: .now, by: 2)) { _ in
            SettingsCard {
                InfoRow(label: "Reduce motion", value: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? "On" : "Off")
                Divider()
                InfoRow(label: "Reduce transparency", value: NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? "On" : "Off")
                Divider()
                InfoRow(label: "Increase contrast", value: NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? "On" : "Off")
            }
        }
        NativeFallback(title: "accessibility settings")
    }
}

struct AppearancePage: View {
    @Environment(\.colorScheme) private var scheme
    @State private var error = ""
    var body: some View {
        PaneIntro(pane: panes.first { $0.title == "Appearance" }!, description: "See the current appearance used by your Mac.")
        SettingsCard {
            HStack {
                ForEach(["Light", "Dark"], id: \.self) { style in
                    VStack(spacing: 7) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(style == "Light" ? Color.white : Color.black.opacity(0.86))
                            .frame(height: 80)
                            .overlay(alignment: .topLeading) {
                                HStack(spacing: 4) {
                                    ForEach([Color.red, .yellow, .green], id: \.self) { color in
                                        Circle().fill(color).frame(width: 6, height: 6)
                                    }
                                }.padding(9)
                            }
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder((scheme == .dark ? "Dark" : "Light") == style ? Color.accentColor : Color.secondary.opacity(0.25), lineWidth: 2))
                        Text(style)
                    }.frame(maxWidth: .infinity)
                }
            }
            InfoRow(label: "Effective appearance", value: scheme == .dark ? "Dark" : "Light")
            HStack {
                Text("Set system appearance")
                Spacer()
                Button("Light") { changeAppearance(dark: false) }
                Button("Dark") { changeAppearance(dark: true) }
            }
            Text("Changes the Mac’s appearance through System Events, subject to macOS authorization. Automatic appearance is not implemented.").font(.caption).foregroundStyle(.secondary)
            if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.red) }
        }
        NativeFallback(title: "appearance settings")
    }

    private func changeAppearance(dark: Bool) {
        do {
            _ = try PersonalizationScript.run("tell application id \"com.apple.systemevents\" to tell appearance preferences to set dark mode to \(dark ? "true" : "false")")
            error = ""
        } catch let problem { error = problem.localizedDescription }
    }
}

struct WiFiPage: View {
    var body: some View {
        PaneIntro(pane: panes.first { $0.title == "Wi-Fi" }!, description: "Read the current Wi-Fi interface state.")
        TimelineView(.periodic(from: .now, by: 2)) { _ in
            SettingsCard {
                if let interface = CWWiFiClient.shared().interface() {
                    InfoRow(label: "Wi-Fi", value: interface.powerOn() ? "On" : "Off")
                    InfoRow(label: "Interface", value: interface.interfaceName ?? "Unknown")
                } else {
                    Text("No Wi-Fi interface is available.").foregroundStyle(.secondary)
                }
            }
        }
        NativeFallback(title: "network connections")
    }
}
