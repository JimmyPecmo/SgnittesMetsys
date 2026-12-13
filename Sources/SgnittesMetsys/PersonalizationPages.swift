import SwiftUI
import AppKit
import IOKit.ps
import SystemConfiguration

enum PersonalizationScript {
    // Fixed commands for ordinary personalization only; no user-provided scripts.
    static func run(_ source: String) throws -> NSAppleEventDescriptor {
        guard let script = NSAppleScript(source: source) else {
            throw NSError(domain: "SgnittesMetsys", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create settings request."])
        }
        var error: NSDictionary?
        let result = script.executeAndReturnError(&error)
        if let error {
            throw NSError(domain: "SgnittesMetsys", code: 2, userInfo: [NSLocalizedDescriptionKey: error["NSAppleScriptErrorMessage"] as? String ?? "macOS did not allow this request."])
        }
        return result
    }
}

struct DockPage: View {
    @State private var loaded = false
    @State private var error = ""
    @State private var size = 0.5
    @State private var magnification = false
    @State private var magnificationSize = 0.5
    @State private var autohide = false
    @State private var animate = false
    @State private var position: String? = nil
    @State private var minimizeEffect: String? = nil
    @State private var didLoad = false
    @State private var dragging = false

    var body: some View {
        Text("Dock").font(.headline).padding(.leading, 4)
        SettingsCard {
            HStack {
                Text("Size")
                Spacer()
                Text("Small").font(.caption).foregroundStyle(.secondary)
                Slider(value: $size, in: 0...1, onEditingChanged: { active in
                    dragging = active
                    if !active { write("dock size", String(format: "%.4f", locale: Locale(identifier: "en_US_POSIX"), size)) }
                }).frame(maxWidth: 175).disabled(!loaded || DockReadOnly.managed("dock size"))
                Text("Large").font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                Text("Magnification")
                Spacer()
                Text("Off").font(.caption).foregroundStyle(.secondary)
                Slider(value: Binding(get: { dragging ? magnificationSize : (magnification ? max(0.01, magnificationSize) : 0) }, set: {
                    magnificationSize = $0
                    if !dragging { changeMagnification() }
                }), in: 0...1, onEditingChanged: { active in
                    dragging = active
                    if !active { changeMagnification() }
                }).frame(maxWidth: 175).disabled(!loaded || DockReadOnly.managed("magnification") || DockReadOnly.managed("magnification size"))
                Text("Max").font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            Picker("Dock position on screen", selection: Binding(get: { position ?? "bottom" }, set: { write("screen edge", $0) })) {
                Text("Left").tag("left")
                Text("Bottom").tag("bottom")
                Text("Right").tag("right")
            }.disabled(!loaded || position == nil || DockReadOnly.managed("screen edge"))
            Divider()
            Picker("Minimized window animation", selection: Binding(get: { minimizeEffect ?? "genie" }, set: { write("minimize effect", $0) })) {
                Text("Genie Effect").tag("genie")
                Text("Scale Effect").tag("scale")
            }.disabled(!loaded || minimizeEffect == nil || DockReadOnly.managed("minimize effect"))
            Divider()
            OrdinaryPreferenceRow(label: "Window title bar double-click action", preference: .titlebar)
            Divider()
            DockStoredSwitch(label: "Minimize windows into application icon", key: "minimize-to-application")
            Divider()
            Toggle("Automatically hide and show the Dock", isOn: Binding(get: { autohide }, set: { write("autohide", $0 ? "true" : "false") }))
                .toggleStyle(.switch).disabled(!loaded || DockReadOnly.managed("autohide"))
            Divider()
            Toggle("Animate opening applications", isOn: Binding(get: { animate }, set: { write("animate", $0 ? "true" : "false") }))
                .toggleStyle(.switch).disabled(!loaded || DockReadOnly.managed("animate"))
            Divider()
            DockStoredSwitch(label: "Show indicators for open applications", key: "show-process-indicators")
            Divider()
            DockStoredSwitch(label: "Show suggested and recent apps in Dock", key: "show-recents")
        }
        if !error.isEmpty { Text(error).foregroundStyle(.secondary).font(.caption) }
        Text("Desktop & Stage Manager").font(.headline).padding(.leading, 4)
        SettingsCard {
            DisabledSwitch(label: "Show items on Desktop")
            Divider()
            DisabledSwitch(label: "Show items in Stage Manager")
            Divider()
            DisabledChoice(label: "Click wallpaper to show desktop", options: ["Always", "Only in Stage Manager"])
            Divider()
            DisabledSwitch(label: "Stage Manager")
        }
        Text("Widgets").font(.headline).padding(.leading, 4)
        SettingsCard {
            DisabledSwitch(label: "Show Widgets on Desktop")
            Divider()
            DisabledSwitch(label: "Show Widgets in Stage Manager")
            Divider()
            DisabledChoice(label: "Widget style", options: ["Automatic", "Monochrome", "Full-color"])
            Divider()
            DisabledSwitch(label: "Use iPhone widgets")
            Divider()
            DisabledChoice(label: "Default web browser", options: ["Unavailable"])
        }
        Text("Windows").font(.headline).padding(.leading, 4)
        SettingsCard {
            DisabledChoice(label: "Prefer tabs when opening documents", options: ["Never", "In Full Screen", "Always"])
            Divider()
            DisabledSwitch(label: "Ask to keep changes when closing documents")
            Divider()
            DisabledSwitch(label: "Close windows when quitting an application")
            Divider()
            DisabledSwitch(label: "Drag windows to screen edges to tile")
            Divider()
            DisabledSwitch(label: "Drag windows to menu bar to fill screen")
            Divider()
            DisabledSwitch(label: "Hold Option key while dragging windows to tile")
            Divider()
            DisabledSwitch(label: "Tiled windows have margins")
        }
        Text("Mission Control").font(.headline).padding(.leading, 4)
        SettingsCard {
            DockStoredSwitch(label: "Automatically rearrange Spaces based on most recent use", key: "mru-spaces")
            Divider()
            DisabledSwitch(label: "When switching to an application, switch to a Space with open windows for the application")
            Divider()
            DockStoredSwitch(label: "Group windows by application", key: "expose-group-by-app")
            Divider()
            DisabledSwitch(label: "Displays have separate Spaces")
            Divider()
            DisabledSwitch(label: "Drag windows to top of screen to enter Mission Control")
        }
        HStack { Spacer(); Button("Shortcuts…") {}.disabled(true); Button("Hot Corners…") {}.disabled(true) }
        NativeFallback(title: "Desktop & Dock")
        Color.clear.frame(height: 0)
            .onAppear {
                if !didLoad {
                    didLoad = true
                    refresh()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                if loaded && !dragging { refresh() }
            }
    }

    private func changeMagnification() {
        let requested = magnificationSize
        if requested <= 0.005 {
            write("magnification", "false")
        } else {
            if !magnification { write("magnification", "true") }
            if magnification { write("magnification size", String(format: "%.4f", locale: Locale(identifier: "en_US_POSIX"), requested)) }
        }
    }

    private func refresh() {
        do {
            let result = try PersonalizationScript.run("""
            tell application id "com.apple.systemevents"
                tell dock preferences
                    return {dock size, magnification, magnification size, autohide, animate}
                end tell
            end tell
            """)
            guard result.numberOfItems == 5,
                  let rawSize = result.atIndex(1)?.stringValue.flatMap(Double.init),
                  let rawMagnificationSize = result.atIndex(3)?.stringValue.flatMap(Double.init) else {
                loaded = false
                error = "Dock preferences were returned in an unsupported format."
                return
            }
            size = max(0, min(1, rawSize))
            magnification = result.atIndex(2)?.booleanValue ?? false
            magnificationSize = max(0, min(1, rawMagnificationSize))
            autohide = result.atIndex(4)?.booleanValue ?? false
            animate = result.atIndex(5)?.booleanValue ?? false
            loaded = true
            let rawPosition = try? PersonalizationScript.run("tell application id \"com.apple.systemevents\" to get screen edge of dock preferences as text").stringValue
            position = ["left", "bottom", "right"].contains(rawPosition ?? "") ? rawPosition : nil
            let rawEffect = try? PersonalizationScript.run("tell application id \"com.apple.systemevents\" to get minimize effect of dock preferences as text").stringValue
            minimizeEffect = ["genie", "scale"].contains(rawEffect ?? "") ? rawEffect : nil
            error = ""
        } catch let problem {
            loaded = false
            position = nil
            minimizeEffect = nil
            error = problem.localizedDescription
        }
    }

    private func write(_ property: String, _ value: String) {
        let valid: Bool
        switch property {
        case "dock size", "magnification size":
            valid = Double(value).map { (0...1).contains($0) } ?? false
        case "autohide", "animate", "magnification":
            valid = ["true", "false"].contains(value)
        case "screen edge":
            valid = ["left", "bottom", "right"].contains(value)
        case "minimize effect":
            valid = ["genie", "scale"].contains(value)
        default:
            valid = false
        }
        guard loaded && valid else { return }
        guard !DockReadOnly.managed(property) else { error = "This setting is managed by macOS."; return }
        do {
            _ = try PersonalizationScript.run("tell application id \"com.apple.systemevents\" to tell dock preferences to set \(property) to \(value)")
            refresh()
            if loaded {
                let actual: String?
                switch property {
                case "screen edge": actual = position
                case "minimize effect": actual = minimizeEffect
                case "autohide": actual = autohide ? "true" : "false"
                case "animate": actual = animate ? "true" : "false"
                case "magnification": actual = magnification ? "true" : "false"
                default: actual = nil
                }
                if let actual, actual != value { error = "macOS did not report the requested value." }
                if property == "dock size", let requested = Double(value), abs(requested - size) > 0.06 { error = "The Dock reported a different size." }
                if property == "magnification size", let requested = Double(value), abs(requested - magnificationSize) > 0.06 { error = "The Dock reported a different magnification size." }
            }
        } catch let problem {
            let message = problem.localizedDescription
            refresh()
            error = message
        }
    }
}

struct BatteryPage: View {
    @State private var period = "Last 24 Hours"
    private func sources() -> [[String: Any]] {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [AnyObject] else { return [] }
        return list.compactMap { source in
            IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any]
        }
    }
    var body: some View {
        TimelineView(.periodic(from: .now, by: 10)) { _ in
            let batteries = sources()
            if batteries.isEmpty {
                SettingsCard {
                    HStack(spacing: 12) {
                        SettingIcon(symbol: "bolt.fill", color: .green, size: 42)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Energy").font(.headline)
                            Text("No battery detected on this Mac.").foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
            }
            ForEach(Array(batteries.enumerated()), id: \.offset) { _, battery in
                SettingsCard {
                    HStack(spacing: 14) {
                        Image(systemName: "battery.100").font(.system(size: 42)).foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 5) {
                            if let current = battery["Current Capacity"] as? Int,
                               let maximum = battery["Max Capacity"] as? Int, maximum > 0 {
                                let percent = max(0, min(100, Int((Double(current) / Double(maximum) * 100).rounded())))
                                Text("\(percent)%").font(.title2.weight(.semibold)).monospacedDigit()
                                ProgressView(value: Double(percent), total: 100).tint(.green)
                            } else {
                                Text("Battery level unavailable").font(.headline)
                            }
                            Text((battery["Is Charging"] as? Bool) == true ? "Charging" : (battery["Power Source State"] as? String ?? "Power status unavailable"))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    if let minutes = battery["Time to Empty"] as? Int, minutes > 0, (battery["Power Source State"] as? String) == "Battery Power" {
                        Divider()
                        InfoRow(label: "Time remaining", value: "\(minutes / 60) hr \(minutes % 60) min")
                    }
                    if let minutes = battery["Time to Full Charge"] as? Int, minutes > 0, (battery["Is Charging"] as? Bool) == true {
                        Divider()
                        InfoRow(label: "Time until full", value: "\(minutes / 60) hr \(minutes % 60) min")
                    }
                }
            }
            SettingsCard {
                InfoRow(label: "Low Power Mode", value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "Active" : "Not active")
                Text("Current system state; power-mode preferences are managed by macOS.").font(.caption).foregroundStyle(.secondary)
                Divider()
                HStack {
                    Text("Battery Health")
                    Spacer()
                    NativeSettingsButton(label: "Details…")
                }
            }
            Picker("", selection: $period) {
                Text("Last 24 Hours").tag("Last 24 Hours")
                Text("Last 10 Days").tag("Last 10 Days")
            }.labelsHidden().pickerStyle(.segmented)
            SettingsCard {
                Text(period == "Last 24 Hours" ? "Battery Level" : "Energy Usage").font(.headline)
                HistoryUnavailable()
                Divider()
                Text("Screen On Usage").font(.headline)
                HistoryUnavailable()
                Text("Historical data is not implemented. View the actual graphs in Apple System Settings.").font(.caption).foregroundStyle(.secondary)
            }
            HStack { Spacer(); NativeSettingsButton(label: "Options…") }
        }
        NativeFallback(title: "battery settings")
    }
}

struct HistoryUnavailable: View {
    var body: some View {
        ZStack {
            VStack(spacing: 20) {
                ForEach(0..<4, id: \.self) { _ in Rectangle().fill(Color.secondary.opacity(0.12)).frame(height: 1) }
            }
            Text("History unavailable").font(.caption).padding(8).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 5))
        }.frame(height: 95)
    }
}

struct PrintersPage: View {
    var body: some View {
        SettingsCard {
            InfoRow(label: "Default printer", value: NSPrintInfo.defaultPrinter?.name ?? "Unavailable")
            Divider()
            InfoRow(label: "Default paper size (app default)", value: NSPrintInfo.shared.paperName.map { String(describing: $0) } ?? "Unavailable")
        }
        Text("Printers").font(.headline)
        TimelineView(.periodic(from: .now, by: 5)) { _ in
            let names = NSPrinter.printerNames.sorted()
            SettingsCard {
                if names.isEmpty {
                    Text("No printers are currently configured.").foregroundStyle(.secondary)
                }
                ForEach(names, id: \.self) { name in
                    Label(name, systemImage: "printer")
                    if name != names.last { Divider() }
                }
            }
        }
        HStack { Spacer(); Button("Add Printer, Scanner, or Fax…") { NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app")) } }
        NativeFallback(title: "printer configuration")
    }
}

struct NetworkPage: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { _ in
            let services = NetworkSnapshot.services()
            SettingsCard {
                HStack(spacing: 10) {
                    SettingIcon(symbol: "network", color: .blue, size: 38)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Network").font(.headline)
                        Text("Network services configured on this Mac.").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
            }
            SettingsCard {
                if services.isEmpty {
                    Text("No network services available.").foregroundStyle(.secondary)
                }
                ForEach(services) { service in
                    HStack(spacing: 10) {
                        SettingIcon(symbol: service.symbol, color: .blue, size: 34)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(service.name).font(.headline)
                            HStack(spacing: 5) {
                                Circle().fill(service.enabled ? Color.green : Color.secondary).frame(width: 7, height: 7)
                                Text(service.enabled ? "Enabled" : "Inactive").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        NativeSettingsButton(label: "Details…")
                    }
                    if service.id != services.last?.id { Divider() }
                }
            }
            SettingsCard {
                HStack { SettingIcon(symbol: "lock.shield", color: .blue, size: 26); Text("Firewall"); Spacer(); NativeSettingsButton(label: "Open…") }
            }
            HStack { Spacer(); NativeSettingsButton(label: "Manage Services…") }
            if services.isEmpty {
                let interfaces = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface] ?? []
                if !interfaces.isEmpty {
                    Text("Detected Interfaces").font(.headline)
                    SettingsCard {
                        ForEach(Array(interfaces.enumerated()), id: \.offset) { _, interface in
                            InfoRow(label: SCNetworkInterfaceGetLocalizedDisplayName(interface) as String? ?? "Network interface", value: SCNetworkInterfaceGetBSDName(interface) as String? ?? "Unavailable")
                        }
                    }
                }
            }
        }
        NativeFallback(title: "network configuration")
    }
}

struct KeyboardPage: View {
    var body: some View {
        Text("Keyboard").font(.headline)
        TimelineView(.periodic(from: .now, by: 3)) { _ in
            SettingsCard {
                InfoRow(label: "Key repeat rate (interval)", value: String(format: "%.0f ms", NSEvent.keyRepeatInterval * 1000))
                Divider()
                InfoRow(label: "Delay until repeat", value: String(format: "%.0f ms", NSEvent.keyRepeatDelay * 1000))
            }
        }
        SettingsCard {
            DisabledSwitch(label: "Adjust keyboard brightness in low light")
            Divider()
            DisabledSlider(label: "Keyboard brightness")
            Divider()
            DisabledChoice(label: "Turn keyboard backlight off after inactivity", options: ["Never","5 seconds","10 seconds","30 seconds","1 minute","5 minutes"])
            Divider()
            DisabledChoice(label: "Press 🌐 key to", options: ["Change Input Source","Show Emoji & Symbols","Start Dictation","Do Nothing"])
            Divider()
            DisabledAction(label: "Keyboard Shortcuts…")
        }
        Text("Text Input").font(.headline)
        SettingsCard {
            InfoRow(label: "Input sources (preferred languages)", value: Locale.preferredLanguages.joined(separator: ", "))
            Divider()
            DisabledAction(label: "Text Replacements…")
        }
        Text("Dictation").font(.headline)
        SettingsCard { DisabledSwitch(label: "Dictation") }
        NativeFallback(title: "keyboard settings")
    }
}
