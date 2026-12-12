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
    @State private var inputDevice: AudioDeviceID = 0
    @State private var outputDevices: [SoundDevice] = []
    @State private var inputDevices: [SoundDevice] = []
    @State private var inputGain: Double?
    @State private var inputWritable = false
    @State private var inputDraft = 0.0
    @State private var inputDragging = false
    @State private var tab = "Output"
    @State private var error = ""
    @State private var dragging = false
    @State private var volumeDraft = 0.0
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var body: some View {
        Text("Sound Effects").font(.headline).padding(.leading, 4)
        SettingsCard {
            UnimplementedRow(label: "Alert sound")
            Divider()
            DevicePicker(label: "Play sound effects through", devices: outputDevices, selected: SoundHardware.defaultDevice(kAudioHardwarePropertyDefaultSystemOutputDevice), change: { select($0, kAudioHardwarePropertyDefaultSystemOutputDevice) })
        }
        Text("Output & Input").font(.headline).padding(.leading, 4)
        Picker("", selection: $tab) {
            Text("Output").tag("Output")
            Text("Input").tag("Input")
        }.pickerStyle(.segmented).labelsHidden()
        if tab == "Output" {
        SettingsCard {
            DevicePicker(label: "Output device", devices: outputDevices, selected: audio.device, change: { select($0, kAudioHardwarePropertyDefaultOutputDevice) })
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
        } else {
            SettingsCard {
                DevicePicker(label: "Input device", devices: inputDevices, selected: inputDevice, change: { select($0, kAudioHardwarePropertyDefaultInputDevice) })
                Divider()
                if inputGain != nil {
                    HStack {
                        Text("Input volume")
                        Spacer()
                        Slider(value: Binding(get: { inputDragging ? inputDraft : inputGain ?? 0 }, set: {
                            inputDraft = $0
                            if !inputDragging { setInputGain($0) }
                        }), in: 0...1, onEditingChanged: { active in
                            if active { inputDraft = inputGain ?? 0; inputDragging = true }
                            else { inputDragging = false; setInputGain(inputDraft) }
                        }).frame(maxWidth: 200).disabled(!inputWritable)
                    }
                } else {
                    Text("This device does not expose a master input gain control.").foregroundStyle(.secondary)
                }
                UnimplementedRow(label: "Input level")
            }
        }
        if !error.isEmpty { Text(error).foregroundStyle(.red) }
        NativeFallback(title: "additional sound settings")
        Color.clear.frame(height: 0)
            .onAppear { refresh() }
            .onReceive(timer) { _ in if !dragging && !inputDragging { refresh() } }
    }

    private func refresh() {
        audio = SystemAudio.read()
        outputDevices = SoundHardware.devices(input: false)
        inputDevices = SoundHardware.devices(input: true)
        inputDevice = SoundHardware.defaultDevice(kAudioHardwarePropertyDefaultInputDevice)
        let gain = SoundHardware.inputGain(device: inputDevice)
        inputGain = gain.value
        inputWritable = gain.writable
    }

    private func select(_ device: AudioDeviceID, _ selector: AudioObjectPropertySelector) {
        let status = SoundHardware.setDefault(device, selector: selector)
        error = status == noErr ? "" : "Device selection failed (\(status))."
        refresh()
    }

    private func setInputGain(_ value: Double) {
        let status = SoundHardware.setInputGain(value, device: inputDevice)
        error = status == noErr ? "" : "Input volume could not be changed (\(status))."
        refresh()
    }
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
    private let themes: [Color] = [.blue, .purple, .pink, .red, .orange, .yellow, .green, .gray]

    var body: some View {
        SettingsCard {
            HStack(alignment: .top, spacing: 10) {
                Text("Appearance")
                Spacer()
                ForEach(["Light", "Dark", "Auto"], id: \.self) { style in
                    let chosen = (scheme == .dark ? "Dark" : "Light") == style
                    Button {
                        if style != "Auto" { changeAppearance(dark: style == "Dark") }
                    } label: {
                        VStack(spacing: 4) {
                            AppearanceThumbnail(style: style)
                                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(chosen ? Color.accentColor : Color.clear, lineWidth: 2))
                                .frame(width: 76, height: 48)
                            Text(style).font(.caption)
                        }
                    }.buttonStyle(.plain)
                    .disabled(style == "Auto")
                    .help(style == "Auto" ? "Automatic appearance is not implemented" : "Set system appearance")
                }
            }
            Divider()
            HStack(alignment: .top) {
                Text("Liquid Glass")
                Spacer()
                VStack(spacing: 8) {
                    ZStack(alignment: .top) {
                        LinearGradient(colors: [.blue.opacity(0.6), .teal.opacity(0.7), .green.opacity(0.45)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up").padding(8).background(.regularMaterial, in: Capsule())
                            Image(systemName: "square.on.square").padding(8).background(.regularMaterial, in: Capsule())
                            HStack { Image(systemName: "magnifyingglass"); Text("Search"); Spacer() }
                                .font(.caption).padding(8).background(.regularMaterial, in: Capsule())
                        }.padding(8)
                    }.frame(height: 122).clipShape(RoundedRectangle(cornerRadius: 11))
                    HStack {
                        Image(systemName: "rectangle.on.rectangle")
                        Slider(value: .constant(0.5)).disabled(true)
                        Image(systemName: "rectangle.on.rectangle.fill")
                    }.foregroundStyle(.secondary)
                    Text("Preview only · Control not implemented").font(.caption2).foregroundStyle(.secondary)
                }.frame(maxWidth: 280)
            }
        }
        if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.red) }
        Text("Theme").font(.headline).padding(.leading, 4)
        SettingsCard {
            HStack {
                Text("Color")
                Spacer()
                HStack(spacing: 5) {
                    Circle().fill(AngularGradient(colors: [.red, .yellow, .green, .blue, .purple, .red], center: .center)).frame(width: 17, height: 17)
                    ForEach(themes.indices, id: \.self) { index in
                        Circle().fill(themes[index]).frame(width: 17, height: 17)
                    }
                }.accessibilityLabel("Color choices not implemented")
            }
            Divider()
            UnimplementedRow(label: "Text highlight color")
            Divider()
            UnimplementedRow(label: "Icon & widget style")
            Divider()
            UnimplementedRow(label: "Folder color")
        }
        SettingsCard {
            UnimplementedRow(label: "Sidebar icon size")
            Divider()
            UnimplementedRow(label: "Tint window background with wallpaper color")
        }
        SettingsCard {
            InfoRow(label: "Show scroll bars", value: NSScroller.preferredScrollerStyle == .overlay ? "Overlay" : "Always visible")
            Divider()
            UnimplementedRow(label: "Click in the scroll bar to")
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

struct UnimplementedRow: View {
    let label: String
    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text("Not implemented").font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct AppearanceThumbnail: View {
    let style: String
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                LinearGradient(colors: [.cyan, .blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
                miniature(dark: style == "Dark", w: w * 0.68, h: h * 0.70)
                    .position(x: w * 0.41, y: h * 0.43)
                miniature(dark: style != "Light", w: w * 0.64, h: h * 0.63)
                    .position(x: w * 0.63, y: h * 0.67)
            }.clipShape(RoundedRectangle(cornerRadius: 7))
        }.accessibilityHidden(true)
    }
    private func miniature(dark: Bool, w: CGFloat, h: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 2) {
                ForEach([Color.red, .yellow, .green], id: \.self) { c in
                    Circle().fill(c).frame(width: 3, height: 3)
                }
                Spacer()
            }
            RoundedRectangle(cornerRadius: 2).fill(.blue.opacity(0.65)).frame(height: 5)
            HStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 1).fill(.gray.opacity(0.4)).frame(width: w * 0.20)
                RoundedRectangle(cornerRadius: 1).fill(.gray.opacity(0.15))
            }
        }.padding(4).frame(width: w, height: h)
            .background(dark ? Color(white: 0.14) : .white, in: RoundedRectangle(cornerRadius: 3))
            .shadow(radius: 2)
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
