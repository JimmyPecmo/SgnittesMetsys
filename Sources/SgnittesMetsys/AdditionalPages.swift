import SwiftUI
import AppKit

// System Events supports these fixed appearance dictionary properties on some macOS releases.
// Read first, report errors, and never request Accessibility access or use UI scripting.
struct ScrollActionRow: View {
    @State private var action: String?
    @State private var error = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let action {
                Picker("Click in the scroll bar to", selection: Binding(get: { action }, set: apply)) {
                    Text("Jump to the next page").tag("jump to next page")
                    Text("Jump to the spot that’s clicked").tag("jump to here")
                }
            } else {
                HStack { Text("Click in the scroll bar to"); Spacer(); Button("Read") { refresh() } }
            }
            if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.red) }
        }
    }
    private func refresh() {
        do {
            let value = try PersonalizationScript.run("tell application id \"com.apple.systemevents\" to get scroll bar action of appearance preferences as text").stringValue
            action = ["jump to next page", "jump to here"].contains(value ?? "") ? value : nil
            error = action == nil ? "Unavailable on this version of macOS." : ""
        } catch let problem { action = nil; error = problem.localizedDescription }
    }
    private func apply(_ value: String) {
        guard ["jump to next page", "jump to here"].contains(value) else { return }
        do {
            _ = try PersonalizationScript.run("tell application id \"com.apple.systemevents\" to set scroll bar action of appearance preferences to \(value)")
            refresh()
        } catch let problem { error = problem.localizedDescription }
    }
}

struct HighlightColorRow: View {
    @State private var error = ""
    private let colors = ["Blue", "Gold", "Graphite", "Green", "Orange", "Purple", "Red", "Silver"]
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Text highlight color")
                Spacer()
                Circle().fill(Color(nsColor: .selectedTextBackgroundColor)).frame(width: 16, height: 16)
                Menu("Choose") {
                    ForEach(colors, id: \.self) { name in
                        Button(name) { set(name) }
                    }
                }.fixedSize()
            }
            if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.red) }
        }
    }
    private func set(_ name: String) {
        guard colors.contains(name) else { return }
        do {
            _ = try PersonalizationScript.run("tell application id \"com.apple.systemevents\" to set highlight color of appearance preferences to \(name.lowercased())")
            error = ""
        } catch let problem { error = problem.localizedDescription }
    }
}

struct TitlebarActionRow: View {
    @State private var minimizes: Bool?
    @State private var error = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Double-click a window’s title bar to")
                Spacer()
                if minimizes == true {
                    Button("Minimize") { set(false) }.help("Turn off the legacy minimize-on-double-click preference")
                } else if minimizes == false {
                    Button("Enable minimize") { set(true) }
                } else {
                    Button("Read") { refresh() }
                }
            }
            if minimizes != nil { Text("Legacy minimize preference only; other title bar actions are not implemented.").font(.caption2).foregroundStyle(.secondary) }
            if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.red) }
        }
    }
    private func refresh() {
        do {
            minimizes = try PersonalizationScript.run("tell application id \"com.apple.systemevents\" to get double click minimizes of appearance preferences").booleanValue
            error = ""
        } catch let problem { minimizes = nil; error = problem.localizedDescription }
    }
    private func set(_ value: Bool) {
        do {
            _ = try PersonalizationScript.run("tell application id \"com.apple.systemevents\" to set double click minimizes of appearance preferences to \(value ? "true" : "false")")
            refresh()
        } catch let problem { error = problem.localizedDescription }
    }
}

struct AccessibilityIndex: View {
    let open: (String) -> Void
    let groups: [(String, [String])] = [
        ("Vision", ["VoiceOver", "Zoom", "Display", "Motion", "Read & Speak"]),
        ("Hearing", ["Audio", "Captions"]),
        ("Motor", ["Voice Control", "Keyboard", "Pointer Control", "Switch Control"]),
        ("Speech", ["Live Speech"]),
        ("General", ["Shortcut"])
    ]
    var body: some View {
        ForEach(groups.indices, id: \.self) { i in
            Text(groups[i].0).font(.headline).padding(.leading, 4)
            SettingsCard {
                ForEach(groups[i].1, id: \.self) { title in
                    Button { open(title) } label: {
                        HStack {
                            Text(title)
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain)
                    if title != groups[i].1.last { Divider() }
                }
            }
        }
        NativeFallback(title: "accessibility")
    }
}

struct PointerPage: View {
    let trackpad: Bool
    @State private var tab = "Point & Click"
    var body: some View {
        if trackpad {
            Picker("", selection: $tab) {
                Text("Point & Click").tag("Point & Click")
                Text("Scroll & Zoom").tag("Scroll & Zoom")
                Text("More Gestures").tag("More Gestures")
            }.pickerStyle(.segmented).labelsHidden()
        }
        SettingsCard {
            if !trackpad || tab == "Point & Click" {
                DisabledSlider(label: "Tracking speed")
                Divider()
                DisabledChoice(label: "Secondary click", options: ["Off","Click Right Side","Click Left Side"])
                if trackpad {
                    Divider()
                    DisabledSwitch(label: "Tap to click")
                    Divider()
                    DisabledSwitch(label: "Force Click and haptic feedback")
                }
            } else if tab == "Scroll & Zoom" {
                DisabledSwitch(label: "Natural scrolling")
                Divider()
                DisabledSwitch(label: "Zoom in or out")
                Divider()
                DisabledSwitch(label: "Smart zoom")
                Divider()
                DisabledSwitch(label: "Rotate")
            } else {
                DisabledChoice(label: "Swipe between pages", options: ["Off","Scroll Left or Right with Two Fingers","Swipe with Three Fingers"])
                Divider()
                DisabledChoice(label: "Swipe between full-screen applications", options: ["Off","Swipe Left or Right with Three Fingers","Swipe Left or Right with Four Fingers"])
                Divider()
                DisabledSwitch(label: "Mission Control")
                Divider()
                DisabledSwitch(label: "App Exposé")
            }
            if !trackpad {
                Divider()
                DisabledSwitch(label: "Natural scrolling")
                Divider()
                DisabledSwitch(label: "Smart zoom")
            }
        }
        NativeFallback(title: trackpad ? "trackpad" : "mouse")
    }
}
