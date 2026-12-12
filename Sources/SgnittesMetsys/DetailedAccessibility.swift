import SwiftUI
import AppKit
import MediaAccessibility

// The control type is preserved even where a system-wide setter is unavailable.
// Disabled unknown controls show an illustrative state, never a claim about the Mac.
enum AccessControl {
    case toggle(String, Bool?)
    case menu(String, [String])
    case slider(String, String, String, Double?)
    case button(String, String)
    case info(String, String)
    case text(String)
    case check(String)
}
struct AccessGroup {
    var heading: String?
    var rows: [AccessControl]
    init(_ heading: String? = nil, _ rows: [AccessControl]) { self.heading = heading; self.rows = rows }
}
struct AccessRow: View {
    let row: AccessControl
    var body: some View {
        switch row {
        case let .toggle(label, value):
            Toggle(label, isOn: .constant(value ?? false))
                .toggleStyle(.switch).disabled(true)
                .help(value == nil ? "System state unavailable; control not implemented" : "Current system state; editing unavailable")
        case let .check(label):
            Toggle(label, isOn: .constant(false)).toggleStyle(.checkbox).disabled(true)
                .help("System state unavailable; control not implemented")
        case let .menu(label, options):
            Picker(label, selection: .constant(options.first ?? "")) {
                ForEach(options, id: \.self) { Text($0).tag($0) }
            }.disabled(true).help("Illustrative options; system selection unavailable")
        case let .slider(label, low, high, value):
            HStack {
                Text(label)
                Spacer()
                Text(low).font(.caption).foregroundStyle(.secondary)
                Slider(value: .constant(value ?? 0.5), in: 0...1)
                    .frame(maxWidth: 155).disabled(true).accessibilityLabel(label)
                Text(high).font(.caption).foregroundStyle(.secondary)
            }.help(value == nil ? "System value unavailable; control not implemented" : "Current system value; editing unavailable")
        case let .button(label, action):
            HStack {
                Text(label)
                Spacer()
                Button(action) {}.disabled(true)
            }.help("Not implemented")
        case let .info(label, value):
            InfoRow(label: label, value: value)
        case let .text(value):
            Text(value).font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct DetailedAccessibilityIndex: View {
    let open: (String) -> Void
    static let groups: [(String, [String])] = [
        ("Vision", ["VoiceOver", "Zoom", "Hover Text", "Display", "Motion", "Read & Speak", "Audio Descriptions"]),
        ("Hearing", ["Hearing Devices", "Audio", "RTT", "Captions", "Live Captions", "Name Recognition"]),
        ("Motor", ["Voice Control", "Keyboard", "Pointer Control", "Switch Control", "Touch"]),
        ("Speech", ["Live Speech", "Personal Voice", "Vocal Shortcuts", "Siri"]),
        ("General", ["Shortcut"])
    ]
    private func symbol(_ name: String) -> String {
        switch name {
        case "VoiceOver": return "waveform"
        case "Zoom": return "magnifyingglass"
        case "Hover Text": return "textformat.size"
        case "Display": return "display"
        case "Motion": return "circle.dotted"
        case "Read & Speak": return "speaker.wave.2"
        case "Audio Descriptions": return "speaker.badge.exclamationmark"
        case "Hearing Devices", "Audio": return "ear"
        case "RTT": return "phone"
        case "Captions", "Live Captions": return "captions.bubble"
        case "Name Recognition", "Voice Control", "Vocal Shortcuts": return "mic"
        case "Keyboard": return "keyboard"
        case "Pointer Control": return "cursorarrow"
        case "Switch Control": return "switch.2"
        case "Touch": return "hand.tap"
        case "Live Speech", "Personal Voice": return "quote.bubble"
        case "Siri": return "sparkles"
        default: return "accessibility"
        }
    }
    var body: some View {
        ForEach(Self.groups.indices, id: \.self) { i in
            Text(Self.groups[i].0).font(.headline).padding(.leading, 4)
            SettingsCard {
                ForEach(Self.groups[i].1, id: \.self) { name in
                    Button { open(name) } label: {
                        HStack(spacing: 10) {
                            SettingIcon(symbol: symbol(name), color: .blue, size: 24)
                            Text(name)
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain)
                    if name != Self.groups[i].1.last { Divider() }
                }
            }
        }
        Text("Some entries are hardware, language, or region dependent; this inventory includes them for comparison.").font(.caption).foregroundStyle(.secondary)
    }
}

struct DetailedAccessibilityPage: View {
    let name: String
    @State private var tab = "General"
    @State private var captionPreference = false
    @State private var captionError = ""
    @State private var utilityError = false
    private var tabs: [String] {
        name == "Switch Control" ? ["General", "Switches", "Navigation"] : []
    }
    var body: some View {
        if !tabs.isEmpty {
            Picker("", selection: $tab) {
                ForEach(tabs, id: \.self) { Text($0).tag($0) }
            }.pickerStyle(.segmented).labelsHidden()
        }
        TimelineView(.periodic(from: .now, by: 2)) { _ in
            let groups = inventory()
            ForEach(groups.indices, id: \.self) { index in
                if let heading = groups[index].heading { Text(heading).font(.headline).padding(.leading, 4) }
                SettingsCard {
                    ForEach(groups[index].rows.indices, id: \.self) { row in
                        AccessRow(row: groups[index].rows[row])
                        if row != groups[index].rows.indices.last { Divider() }
                    }
                }
            }
        }
        if name == "VoiceOver" {
            HStack {
                Spacer()
                Button("Open VoiceOver Utility…") {
                    if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.VoiceOverUtility") {
                        utilityError = !NSWorkspace.shared.open(url)
                    } else { utilityError = true }
                }
            }
            if utilityError { Text("VoiceOver Utility could not be located.").foregroundStyle(.red).font(.caption) }
        }
        if name == "Captions" {
            SettingsCard {
                Toggle("Prefer closed captions and SDH", isOn: Binding(get: { captionPreference }, set: { requested in
                    MACaptionAppearanceSetDisplayType(.user, requested ? .alwaysOn : .automatic)
                    refreshCaptions()
                    captionError = captionPreference == requested ? "" : "macOS did not apply the requested preference."
                })).toggleStyle(.checkbox)
                Text("Use captions for deaf and hard-of-hearing audiences when available.").font(.caption).foregroundStyle(.secondary)
                if !captionError.isEmpty { Text(captionError).font(.caption).foregroundStyle(.red) }
            }
            .onAppear { refreshCaptions() }
            .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in refreshCaptions() }
        }
        Text("Dimmed controls cannot be changed here. Some display a live value; unknown values are illustrative.").font(.caption2).foregroundStyle(.secondary)
        HStack { Spacer(); NativeSettingsButton(label: "Open Apple System Settings"); Spacer() }
    }

    private func refreshCaptions() {
        captionPreference = MACaptionAppearanceGetDisplayType(.user) == .alwaysOn
    }

    private func inventory() -> [AccessGroup] {
        let w = NSWorkspace.shared
        switch name {
        case "VoiceOver":
            return [.init(nil, [.toggle("VoiceOver", nil), .text("Use the built-in screen reader to interact with your Mac."), .button("Learn VoiceOver", "Open VoiceOver Training…")])]
        case "Zoom":
            return [
                .init(nil, [.toggle("Use keyboard shortcuts to zoom", nil), .toggle("Use trackpad gesture to zoom", nil), .toggle("Use scroll gesture with modifier keys to zoom", nil), .menu("Modifier key for scroll gesture", ["Control", "Option", "Command"]), .menu("Zoom style", ["Full Screen", "Split Screen", "Picture-in-Picture"]), .button("Zoom style", "Advanced…")]),
                .init(nil, [.button("Zoom on multiple displays", "Choose Display…")])]
        case "Hover Text":
            return [.init(nil, [.toggle("Hover Text", nil), .button("Hover Text", "Options…"), .toggle("Hover Typing", nil), .button("Hover Typing", "Options…")])]
        case "Display":
            return [
                .init("Display", [.toggle("Invert colors", w.accessibilityDisplayShouldInvertColors), .menu("Invert colors mode", ["Classic", "Smart"]), .toggle("Increase contrast", w.accessibilityDisplayShouldIncreaseContrast), .toggle("Reduce transparency", w.accessibilityDisplayShouldReduceTransparency), .toggle("Differentiate without color", w.accessibilityDisplayShouldDifferentiateWithoutColor), .toggle("Show borders", nil), .slider("Display contrast", "Normal", "Maximum", nil)]),
                .init("Text", [.button("Text size", "Text Size…"), .menu("Menu bar size", ["Default", "Large"])]),
                .init("Pointer", [.toggle("Shake mouse pointer to locate", nil), .slider("Pointer size", "Normal", "Large", nil), .button("Pointer outline color", "Choose…"), .button("Pointer fill color", "Choose…"), .button("", "Reset Colors")]),
                .init("Color Filters", [.toggle("Color filters", nil), .menu("Filter type", ["Grayscale", "Red/Green Filter", "Green/Red Filter", "Blue/Yellow Filter", "Color Tint"]), .slider("Intensity", "Low", "High", nil)])]
        case "Motion":
            return [.init(nil, [.toggle("Reduce motion", w.accessibilityDisplayShouldReduceMotion), .toggle("Dim flashing lights", nil), .toggle("Auto-play animated images", nil), .toggle("Prefer non-blinking cursor", nil)]), .init(nil, [.menu("Vehicle Motion Cues", ["Off", "On", "Automatic"])])]
        case "Read & Speak":
            return [.init(nil, [.menu("System speech language", ["System Language"]), .menu("System voice", ["System Voice"]), .slider("Speaking rate", "Slow", "Fast", nil), .slider("Volume", "Quiet", "Loud", nil)]), .init(nil, [.toggle("Accessibility Reader", nil), .button("Accessibility Reader", "Options…"), .toggle("Speak announcements", nil), .toggle("Speak selection", nil), .toggle("Speak item under the pointer", nil), .toggle("Speak typing feedback", nil)])]
        case "Audio Descriptions":
            return [.init(nil, [.toggle("Play audio descriptions when available", nil)])]
        case "Hearing Devices":
            return [.init("MFi Hearing Devices", [.text("Pair compatible hearing devices."), .button("", "Pair…")])]
        case "Audio":
            return [.init(nil, [.toggle("Flash the screen when an alert sound occurs", nil), .button("", "Test Screen Flash"), .toggle("Play stereo audio as mono", nil), .toggle("Headphone Accommodations", nil)]), .init("Background Sounds", [.toggle("Background sounds", nil), .button("Background sound", "Choose…"), .slider("Background sounds volume", "Quiet", "Loud", nil), .toggle("Turn off background sounds when your Mac is not in use", nil)])]
        case "RTT":
            return [.init(nil, [.toggle("Software RTT", nil), .info("Relay number", "Unavailable"), .toggle("Send immediately", nil)])]
        case "Captions":
            return [.init(nil, [.text("Style for subtitles and captions"), .menu("Style", ["Default", "Classic", "Large Text"]), .button("", "Edit…"), .button("", "+"), .button("", "−")])]
        case "Live Captions":
            return [.init(nil, [.toggle("Live Captions", nil)]), .init("Appearance", [.menu("Font family", ["Default"]), .slider("Font size", "Small", "Large", nil), .button("Font color", "Choose…"), .button("Background color", "Choose…")])]
        case "Name Recognition":
            return [.init(nil, [.toggle("Name Recognition", nil), .button("", "Set Up…")])]
        case "Voice Control":
            return [.init(nil, [.toggle("Voice Control", nil), .menu("Language", ["System Language"]), .menu("Microphone", ["Automatic"]), .toggle("Show hints", nil), .toggle("Play sound when command is recognized", nil), .menu("Overlay", ["None", "Item Names", "Item Numbers", "Numbered Grid"])]), .init(nil, [.button("", "Commands…"), .button("", "Vocabulary…")])]
        case "Keyboard":
            return [.init("Full Keyboard Access", [.toggle("Full Keyboard Access", nil), .button("", "Options…")]), .init("Hardware", [.toggle("Sticky Keys", nil), .toggle("Slow Keys", nil)]), .init("Accessibility Keyboard", [.toggle("Accessibility Keyboard", nil), .button("", "Options…")])]
        case "Pointer Control":
            return [.init("Mouse & Trackpad", [.slider("Double-click speed", "Slow", "Fast", nil), .toggle("Spring-loading", nil), .slider("Spring-loading speed", "Slow", "Fast", nil), .toggle("Ignore built-in trackpad when mouse or wireless trackpad is present", nil), .button("", "Mouse Options…"), .button("", "Trackpad Options…")]), .init("Alternative Control Methods", [.toggle("Mouse Keys", nil), .toggle("Alternate pointer actions", nil), .toggle("Head pointer", nil)])]
        case "Switch Control":
            if tab == "Switches" { return [.init(nil, [.button("Switches", "+"), .button("", "−"), .toggle("Auto scanning", nil), .button("Switch Timing", "Options…")])] }
            if tab == "Navigation" { return [.init(nil, [.menu("While navigating", ["Do Nothing", "Speak", "Play Sounds"]), .menu("Restart position", ["First Item", "Current Item"]), .slider("Scanning speed", "Slow", "Fast", nil)])] }
            return [.init(nil, [.toggle("Switch Control", nil), .menu("Appearance", ["Light", "Dark"]), .button("", "Panel Editor…")])]
        case "Touch":
            return [.init(nil, [.toggle("AssistiveTouch", nil), .toggle("Touch Accommodations", nil), .button("", "Options…")])]
        case "Live Speech":
            return [.init(nil, [.toggle("Live Speech", nil), .menu("Language", ["System Language"]), .menu("Voice", ["System Voice"]), .slider("Font size", "Small", "Large", nil), .button("Phrases", "Edit…")])]
        case "Personal Voice":
            return [.init(nil, [.button("", "Create a Personal Voice…"), .toggle("Share across devices", nil), .toggle("Allow apps to use your Personal Voice", nil)])]
        case "Vocal Shortcuts":
            return [.init(nil, [.toggle("Vocal Shortcuts", nil), .button("", "Set Up…")])]
        case "Siri":
            return [.init(nil, [.toggle("Listen for atypical speech", nil)])]
        case "Shortcut":
            return [.init(nil, [.text("Select the features to include in Accessibility Shortcuts.")] + ["VoiceOver", "Zoom", "Hover Text", "Invert Colors", "Color Filters", "Reduce Motion", "Increase Contrast", "Reduce Transparency", "Live Captions", "Voice Control", "Full Keyboard Access", "Sticky Keys", "Slow Keys", "Mouse Keys", "Accessibility Keyboard", "Switch Control", "Live Speech"].map { .check($0) })]
        default:
            return []
        }
    }
}
