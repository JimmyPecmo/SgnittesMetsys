import SwiftUI
import AppKit
import CoreAudio
import CoreWLAN
import CoreGraphics
import ImageIO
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
    @State private var tab: String
    init(initialTab: String = "Output") { _tab = State(initialValue: initialTab) }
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
    @State private var displayID: UInt32 = 0
    @State private var scaling = "System default"
    @State private var photos: [URL] = []
    @State private var color = Color.blue
    private let timer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()
    private let choices = ["Fill Screen", "Fit to Screen", "Stretch to Fill Screen", "Center"]
    private let swatches: [Color] = [.blue, .teal, .green, .orange, .pink, .purple, .gray, .black]
    private var screen: NSScreen? {
        NSScreen.screens.first { id($0) == displayID } ?? NSScreen.main
    }
    private func id(_ screen: NSScreen) -> UInt32 {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
    var body: some View {
        SettingsCard {
            HStack(alignment: .top, spacing: 14) {
                Group {
                    if let current, let image = NSImage(contentsOf: current) {
                        Image(nsImage: image).resizable().scaledToFill()
                    } else {
                        Rectangle().fill(.quaternary)
                            .overlay(Image(systemName: "photo").font(.largeTitle).foregroundStyle(.secondary))
                    }
                }.frame(width: 190, height: 120)
                    .clipped().clipShape(RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 8) {
                    Text(current?.deletingPathExtension().lastPathComponent ?? "Current wallpaper").font(.headline).lineLimit(2)
                    if NSScreen.screens.count > 1 {
                        Picker("Display", selection: $displayID) {
                            ForEach(NSScreen.screens, id: \.self) { screen in
                                Text(screen.localizedName).tag(id(screen))
                            }
                        }.onChange(of: displayID) { _, _ in refresh() }
                    }
                    Picker("Image position", selection: Binding(get: { scaling }, set: { changeScaling($0) })) {
                        if scaling == "System default" { Text("System default").tag("System default") }
                        ForEach(choices, id: \.self) { Text($0) }
                    }.disabled(current == nil)
                    Button("Choose Photo…") { choosePhotos() }
                }
                Spacer(minLength: 0)
            }
            Divider()
            UnimplementedRow(label: "Show on all Spaces")
        }
        SettingsCard {
            UnimplementedRow(label: "Screen Saver")
            Divider()
            UnimplementedRow(label: "Clock Appearance")
        }
        if !error.isEmpty { Text(error).foregroundStyle(.red).font(.caption) }
        Text("Dynamic Wallpapers").font(.headline)
        Text("Dynamic and downloadable Apple wallpapers are not implemented.").font(.caption).foregroundStyle(.secondary)
        HStack {
            Text("Your Photos").font(.headline)
            Spacer()
            Button("Add Photos…") { choosePhotos() }
        }
        if photos.isEmpty {
            SettingsCard {
                Text("Choose your own pictures to add them to this list.").foregroundStyle(.secondary)
            }
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 116), spacing: 8)], spacing: 10) {
                ForEach(photos, id: \.self) { url in
                    Button { selectedURL = url; confirm = true } label: {
                        VStack {
                            if let image = NSImage(contentsOf: url) {
                                Image(nsImage: image).resizable().scaledToFill()
                                    .frame(height: 68).frame(maxWidth: .infinity).clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            } else {
                                Image(systemName: "photo").frame(height: 68)
                            }
                            Text(url.deletingPathExtension().lastPathComponent).font(.caption).lineLimit(1)
                        }
                    }.buttonStyle(.plain)
                }
            }
        }
        Text("Colors").font(.headline)
        SettingsCard {
            HStack(spacing: 10) {
                ForEach(swatches.indices, id: \.self) { i in
                    Button { prepareColor(swatches[i]) } label: {
                        RoundedRectangle(cornerRadius: 6).fill(swatches[i]).frame(width: 30, height: 30)
                    }.buttonStyle(.plain).accessibilityLabel(["Blue","Teal","Green","Orange","Pink","Purple","Gray","Black"][i] + " wallpaper")
                }
                Spacer()
                ColorPicker("Custom color", selection: $color, supportsOpacity: false).labelsHidden()
                Button("Apply") { prepareColor(color) }
            }
        }
        NativeFallback(title: "other wallpaper options")
        Color.clear.frame(height: 0)
            .onAppear {
                if let main = NSScreen.main { displayID = id(main) }
                refresh()
            }
            .onReceive(timer) { _ in refresh() }
            .confirmationDialog("Change wallpaper on this display?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Change Wallpaper") { apply() }
                Button("Cancel", role: .cancel) { selectedURL = nil }
            }
    }

    private func choosePhotos() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        if panel.runModal() == .OK {
            for url in panel.urls where !photos.contains(url) { photos.append(url) }
            if panel.urls.count == 1 { selectedURL = panel.urls.first; confirm = true }
        }
    }

    private func refresh() {
        if let screen {
            if id(screen) != displayID { displayID = id(screen) }
            current = NSWorkspace.shared.desktopImageURL(for: screen)
            let options = NSWorkspace.shared.desktopImageOptions(for: screen) ?? [:]
            let raw = (options[.imageScaling] as? NSNumber)?.uintValue
            let clipping = (options[.allowClipping] as? NSNumber)?.boolValue ?? false
            switch raw {
            case NSImageScaling.scaleAxesIndependently.rawValue: scaling = "Stretch to Fill Screen"
            case NSImageScaling.scaleNone.rawValue: scaling = "Center"
            case NSImageScaling.scaleProportionallyUpOrDown.rawValue: scaling = clipping ? "Fill Screen" : "Fit to Screen"
            default: scaling = "System default"
            }
        }
    }

    private func options(for value: String, screen: NSScreen) -> [NSWorkspace.DesktopImageOptionKey: Any] {
        var options = NSWorkspace.shared.desktopImageOptions(for: screen) ?? [:]
        switch value {
        case "Fill Screen":
            options[.imageScaling] = NSImageScaling.scaleProportionallyUpOrDown.rawValue
            options[.allowClipping] = true
        case "Fit to Screen":
            options[.imageScaling] = NSImageScaling.scaleProportionallyUpOrDown.rawValue
            options[.allowClipping] = false
        case "Stretch to Fill Screen":
            options[.imageScaling] = NSImageScaling.scaleAxesIndependently.rawValue
            options[.allowClipping] = false
        case "Center":
            options[.imageScaling] = NSImageScaling.scaleNone.rawValue
            options[.allowClipping] = false
        default: break
        }
        return options
    }

    private func changeScaling(_ value: String) {
        guard let current, let screen, choices.contains(value) else { return }
        do {
            try NSWorkspace.shared.setDesktopImageURL(current, for: screen, options: options(for: value, screen: screen))
            error = ""
        } catch let problem { error = problem.localizedDescription }
        refresh()
    }

    private func prepareColor(_ value: Color) {
        do {
            let folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
                .appendingPathComponent("SgnittesMetsys/Wallpapers", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent("Color-\(UUID().uuidString).png")
            guard let context = CGContext(data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw CocoaError(.fileWriteUnknown) }
            context.setFillColor(NSColor(value).cgColor)
            context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
            guard let image = context.makeImage(),
                  let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { throw CocoaError(.fileWriteUnknown) }
            CGImageDestinationAddImage(destination, image, nil)
            guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
            selectedURL = url
            confirm = true
            error = ""
        } catch let problem { error = problem.localizedDescription }
    }

    private func apply() {
        guard let url = selectedURL, let screen else { return }
        do {
            let desired = url.deletingLastPathComponent().lastPathComponent == "Wallpapers" && url.lastPathComponent.hasPrefix("Color-") ? "Stretch to Fill Screen" : scaling
            try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: options(for: desired, screen: screen))
            error = ""
            refresh()
        } catch let problem { error = problem.localizedDescription }
        selectedURL = nil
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
    @State private var chosenID: UInt32 = 0
    private func id(_ screen: NSScreen) -> UInt32 {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
    private var chosen: NSScreen? {
        NSScreen.screens.first { id($0) == chosenID } ?? NSScreen.main
    }
    var body: some View {
        TimelineView(.periodic(from: .now, by: 3)) { _ in
            SettingsCard {
                HStack(spacing: 14) {
                    ForEach(NSScreen.screens, id: \.self) { screen in
                        Button { chosenID = id(screen) } label: {
                            VStack(spacing: 5) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 5).fill(Color.black).frame(width: 100, height: 66)
                                    RoundedRectangle(cornerRadius: 3).fill(LinearGradient(colors: [.cyan, .blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 91, height: 57)
                                }.overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(chosen.map { id($0) } == id(screen) ? Color.accentColor : .clear, lineWidth: 2))
                                Text(screen.localizedName).font(.caption)
                            }
                        }.buttonStyle(.plain)
                    }
                    Spacer(minLength: 0)
                }.frame(maxWidth: .infinity)
                if let screen = chosen {
                    Divider()
                    InfoRow(label: "Use as", value: CGDisplayIsMain(id(screen)) != 0 ? "Main display" : "Additional display")
                    Divider()
                    InfoRow(label: "Resolution", value: "\(Int(screen.frame.width)) × \(Int(screen.frame.height))")
                    Divider()
                    InfoRow(label: "Scale", value: String(format: "%.1f×", screen.backingScaleFactor))
                    if let mode = CGDisplayCopyDisplayMode(id(screen)) {
                        Divider()
                        InfoRow(label: "Pixel resolution", value: "\(mode.pixelWidth) × \(mode.pixelHeight)")
                        Divider()
                        InfoRow(label: "Refresh rate", value: mode.refreshRate > 0 ? String(format: "%.0f Hz", mode.refreshRate) : "Variable or unavailable")
                    }
                    Divider()
                    InfoRow(label: "Color profile", value: screen.colorSpace?.localizedName ?? "Unavailable")
                }
            }
            SettingsCard {
                UnimplementedRow(label: "Brightness")
                Divider()
                UnimplementedRow(label: "Automatically adjust brightness")
                Divider()
                UnimplementedRow(label: "True Tone")
                Divider()
                UnimplementedRow(label: "Night Shift")
            }
        }
        NativeFallback(title: "display configuration")
    }
}

struct AccessibilityPage: View {
    var body: some View {
        Text("Display").font(.headline)
        TimelineView(.periodic(from: .now, by: 2)) { _ in
            SettingsCard {
                InfoRow(label: "Invert colors", value: NSWorkspace.shared.accessibilityDisplayShouldInvertColors ? "On" : "Off")
                Divider()
                InfoRow(label: "Reduce motion", value: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? "On" : "Off")
                Divider()
                InfoRow(label: "Reduce transparency", value: NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? "On" : "Off")
                Divider()
                InfoRow(label: "Increase contrast", value: NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? "On" : "Off")
                Divider()
                InfoRow(label: "Differentiate without color", value: NSWorkspace.shared.accessibilityDisplayShouldDifferentiateWithoutColor ? "On" : "Off")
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
            HighlightColorRow()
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
            ScrollActionRow()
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
        TimelineView(.periodic(from: .now, by: 3)) { _ in
            let interface = CWWiFiClient.shared().interface()
            SettingsCard {
                HStack(alignment: .center, spacing: 10) {
                    SettingIcon(symbol: "wifi", color: .blue, size: 34)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Wi-Fi").font(.headline)
                        Text("Connect to wireless networks.").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(interface.map { $0.powerOn() ? "On" : "Off" } ?? "Unavailable").foregroundStyle(.secondary)
                }
            }
            if let interface, interface.powerOn() {
                SettingsCard {
                    HStack(spacing: 10) {
                        Image(systemName: "wifi").foregroundStyle(.blue).font(.title2)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Current Network").font(.headline)
                            HStack(spacing: 5) {
                                let active = interface.rssiValue() < 0
                                Circle().fill(active ? Color.green : Color.secondary).frame(width: 7, height: 7)
                                Text(active ? "Signal available" : "Connection details unavailable").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        NativeSettingsButton(label: "Details…")
                    }
                    Divider()
                    InfoRow(label: "Interface", value: interface.interfaceName ?? "Unavailable")
                    if interface.rssiValue() < 0 {
                        Divider()
                        InfoRow(label: "Signal strength", value: "\(interface.rssiValue()) dBm")
                    }
                    if interface.transmitRate() > 0 {
                        Divider()
                        InfoRow(label: "Transmit rate", value: String(format: "%.0f Mbps", interface.transmitRate()))
                    }
                    if let channel = interface.wlanChannel() {
                        Divider()
                        InfoRow(label: "Channel", value: String(channel.channelNumber))
                    }
                }
            }
            Text("Known Networks").font(.headline).padding(.leading, 4)
            SettingsCard {
                Text("Saved networks are managed in Apple System Settings.").font(.caption).foregroundStyle(.secondary)
                HStack { Spacer(); NativeSettingsButton(label: "Manage Networks…") }
            }
            Text("Other Networks").font(.headline).padding(.leading, 4)
            SettingsCard {
                Text("Joining networks is handled by macOS.").foregroundStyle(.secondary)
                HStack { Spacer(); NativeSettingsButton(label: "Other…") }
            }
            SettingsCard {
                UnimplementedRow(label: "Ask to join networks")
                Divider()
                UnimplementedRow(label: "Ask to join hotspots")
            }
            HStack { Spacer(); NativeSettingsButton(label: "Advanced…") }
        }
        NativeFallback(title: "Wi-Fi configuration")
    }
}
