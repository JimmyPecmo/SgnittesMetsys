import SwiftUI
import AppKit
import CoreFoundation

// Narrow, current-user appearance preferences only. These are established defaults
// keys, not a documented System Settings API. Never write managed preferences,
// arbitrary domains, or protected settings. Never restart another process.
enum OrdinaryPreference: String {
    case scrollBars = "AppleShowScrollBars"
    case scrollClick = "AppleScrollerPagingBehavior"
    case sidebarSize = "NSTableViewDefaultSizeMode"
    case accent = "AppleAccentColor"
    case titlebar = "AppleActionOnDoubleClick"

    var choices: [(String, NSObject?)] {
        switch self {
        case .scrollBars:
            return [("Automatically based on mouse or trackpad", "Automatic" as NSString), ("When scrolling", "WhenScrolling" as NSString), ("Always", "Always" as NSString)]
        case .scrollClick:
            return [("Jump to the next page", NSNumber(value: false)), ("Jump to the spot that’s clicked", NSNumber(value: true))]
        case .sidebarSize:
            return [("Small", NSNumber(value: 1)), ("Medium", NSNumber(value: 2)), ("Large", NSNumber(value: 3))]
        case .accent:
            return [("Multicolor", nil), ("Blue", NSNumber(value: 4)), ("Purple", NSNumber(value: 5)), ("Pink", NSNumber(value: 6)), ("Red", NSNumber(value: 0)), ("Orange", NSNumber(value: 1)), ("Yellow", NSNumber(value: 2)), ("Green", NSNumber(value: 3)), ("Graphite", NSNumber(value: -1))]
        case .titlebar:
            return [("Fill", "Fill" as NSString), ("Zoom", "Maximize" as NSString), ("Minimize", "Minimize" as NSString), ("No Action", "None" as NSString)]
        }
    }

    var managed: Bool {
        let key = rawValue as CFString
        return CFPreferencesAppValueIsForced(key, kCFPreferencesAnyApplication)
            || CFPreferencesAppValueIsForced(key, kCFPreferencesCurrentApplication)
    }

    func stored() -> NSObject? {
        _ = CFPreferencesSynchronize(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        return CFPreferencesCopyValue(rawValue as CFString, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? NSObject
    }

    func selection() -> String {
        let actual = stored()
        if actual == nil {
            switch self {
            case .accent: return "Multicolor"
            case .scrollBars: return "Automatically based on mouse or trackpad"
            default: return "System default"
            }
        }
        return choices.first { item in
            if let expected = item.1, let actual { return expected.isEqual(actual) }
            return item.1 == nil && actual == nil
        }?.0 ?? "Unrecognized value"
    }

    func set(_ label: String) -> String? {
        guard !managed else { return "This setting is managed by macOS or your organization." }
        guard let choice = choices.first(where: { $0.0 == label }) else { return "Unsupported selection." }
        CFPreferencesSetValue(rawValue as CFString, choice.1, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        guard CFPreferencesSynchronize(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else {
            return "macOS could not save the preference."
        }
        let actual = stored()
        let matches = choice.1.map { expected in actual.map { expected.isEqual($0) } ?? false } ?? (actual == nil)
        return matches ? nil : "The saved value did not match the requested setting."
    }
}

struct OrdinaryPreferenceRow: View {
    let label: String
    let preference: OrdinaryPreference
    @State private var current = "System default"
    @State private var message = ""
    @State private var locked = false
    private let timer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Picker(label, selection: Binding(get: { current }, set: apply)) {
                if !preference.choices.contains(where: { $0.0 == current }) { Text(current).tag(current) }
                ForEach(preference.choices.map { $0.0 }, id: \.self) { Text($0).tag($0) }
            }.disabled(locked)
            if locked { Text("Managed preference").font(.caption).foregroundStyle(.secondary) }
            if !message.isEmpty { Text(message).font(.caption).foregroundStyle(.secondary) }
        }.onAppear { refresh() }.onReceive(timer) { _ in refresh() }
    }
    private func refresh() {
        locked = preference.managed
        current = preference.selection()
    }
    private func apply(_ value: String) {
        message = preference.set(value) ?? "Saved. Some apps may need to be reopened."
        refresh()
    }
}

struct AccentChoiceRow: View {
    @State private var current = ""
    @State private var message = ""
    @State private var locked = false
    private let colors: [Color] = [.blue, .purple, .pink, .red, .orange, .yellow, .green, .gray]
    private let labels = ["Blue", "Purple", "Pink", "Red", "Orange", "Yellow", "Green", "Graphite"]
    private let timer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Color")
                Spacer()
                Button { choose("Multicolor") } label: {
                    Circle().fill(AngularGradient(colors: [.red, .yellow, .green, .blue, .purple, .red], center: .center))
                        .frame(width: 18, height: 18).overlay(Circle().strokeBorder(current == "Multicolor" ? Color.primary : .clear, lineWidth: 2))
                }.buttonStyle(.plain).accessibilityLabel("Multicolor").disabled(locked)
                ForEach(labels.indices, id: \.self) { i in
                    Button { choose(labels[i]) } label: {
                        Circle().fill(colors[i]).frame(width: 18, height: 18)
                            .overlay(Circle().strokeBorder(current == labels[i] ? Color.primary : .clear, lineWidth: 2))
                    }.buttonStyle(.plain).accessibilityLabel(labels[i]).disabled(locked)
                }
            }
            if locked { Text("Managed preference").font(.caption).foregroundStyle(.secondary) }
            if !message.isEmpty { Text(message).font(.caption).foregroundStyle(.secondary) }
        }.onAppear { refresh() }.onReceive(timer) { _ in refresh() }
    }
    private func refresh() {
        locked = OrdinaryPreference.accent.managed
        current = OrdinaryPreference.accent.selection()
    }
    private func choose(_ label: String) {
        message = OrdinaryPreference.accent.set(label) ?? "Saved. Some apps may need to be reopened."
        refresh()
    }
}

// Used for supported visual-only rows when no safe setter exists.
struct DisabledSwitch: View {
    let label: String
    var value: Bool = false
    var body: some View {
        Toggle(label, isOn: .constant(value)).toggleStyle(.switch).disabled(true)
            .help("Not available in SgnittesMetsys")
    }
}
struct DisabledChoice: View {
    let label: String
    let options: [String]
    var body: some View {
        Picker(label, selection: .constant(options.first ?? "")) {
            ForEach(options, id: \.self) { Text($0).tag($0) }
        }.disabled(true).help("Illustrative selection; setting unavailable")
    }
}
struct DisabledSlider: View {
    let label: String
    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Slider(value: .constant(0.5), in: 0...1).frame(maxWidth: 185).disabled(true).accessibilityLabel(label)
        }.help("Illustrative position; setting unavailable")
    }
}
struct DisabledAction: View {
    let label: String
    var body: some View {
        HStack { Spacer(); Button(label) {}.disabled(true) }
            .help("Not available in SgnittesMetsys")
    }
}
