import SwiftUI
import AppKit

@main
struct SgnittesMetsysApp: App {
    var body: some Scene {
        WindowGroup("SgnittesMetsys") {
            SettingsWindow()
                .frame(minWidth: 670, minHeight: 480)
        }
        .defaultSize(width: 760, height: 690)
        .windowResizability(.contentMinSize)
    }
}

struct Pane: Identifiable, Hashable {
    let title: String
    let symbol: String
    let tint: String
    let group: Int
    let children: [String]
    var id: String { title }

    init(_ title: String, _ symbol: String, _ tint: String, _ group: Int, _ children: [String] = []) {
        self.title = title
        self.symbol = symbol
        self.tint = tint
        self.group = group
        self.children = children
    }

    var color: Color {
        switch tint {
        case "blue": return .blue
        case "green": return .green
        case "red": return .red
        case "purple": return .purple
        case "orange": return .orange
        case "pink": return .pink
        case "teal": return .teal
        default: return .gray
        }
    }
}

let panes: [Pane] = [
    .init("Apple Account", "person.crop.circle", "gray", 0),
    .init("Wi-Fi", "wifi", "blue", 1, ["Known Networks", "Advanced"]),
    .init("Bluetooth", "antenna.radiowaves.left.and.right", "blue", 1, ["Devices","Nearby Devices"]),
    .init("Network", "network", "blue", 1, ["Ethernet","Other Services"]),
    .init("VPN", "lock.shield", "blue", 1),
    .init("Battery", "battery.100", "green", 1, ["Battery Health", "Options"]),
    .init("General", "gearshape", "gray", 2, ["About", "Software Update", "Storage", "AppleCare & Warranty", "AirDrop & Continuity", "AutoFill & Passwords", "Date & Time", "Language & Region", "Login Items & Extensions", "Sharing", "Startup Disk", "Time Machine", "Transfer or Reset", "Device Management"]),
    .init("Accessibility", "accessibility", "blue", 2, ["VoiceOver","Zoom","Hover Text","Display","Motion","Read & Speak","Audio Descriptions","Hearing Devices","Audio","RTT","Captions","Live Captions","Name Recognition","Voice Control","Keyboard","Pointer Control","Switch Control","Touch","Live Speech","Personal Voice","Vocal Shortcuts","Siri","Shortcut"]),
    .init("Appearance", "circle.lefthalf.filled", "gray", 2, ["Appearance", "Color", "Icon & Widget Style", "Liquid Glass"]),
    .init("Desktop & Dock", "dock.rectangle", "gray", 2, ["Dock", "Desktop & Stage Manager", "Windows", "Mission Control"]),
    .init("Displays", "display", "blue", 2, ["Resolution", "Refresh Rate", "Night Shift"]),
    .init("Menu Bar", "menubar.rectangle", "gray", 2, ["Menu Bar Controls","Clock","Control Center"]),
    .init("Siri", "sparkles", "purple", 2, ["Apple Intelligence","Siri"]),
    .init("Spotlight", "magnifyingglass", "blue", 2, ["Search Results","Search Privacy"]),
    .init("Wallpaper", "photo", "teal", 2, ["Desktop Pictures", "Choose Photo", "Colors", "Screen Saver", "Clock Appearance"]),
    .init("Notifications", "bell.badge.fill", "red", 3, ["Notification Center","Application Notifications"]),
    .init("Sound", "speaker.wave.2.fill", "red", 3, ["Sound Effects", "Output", "Input", "Output Volume", "Mute"]),
    .init("Focus", "moon.fill", "purple", 3, ["Do Not Disturb","Focus Filters"]),
    .init("Screen Time", "hourglass", "purple", 3),
    .init("Lock Screen", "lock.rectangle", "gray", 4),
    .init("Privacy & Security", "hand.raised.fill", "blue", 4),
    .init("Touch ID & Password", "touchid", "red", 4),
    .init("Users & Groups", "person.2.fill", "gray", 4),
    .init("Game Center", "gamecontroller.fill", "purple", 4),
    .init("iCloud", "icloud.fill", "blue", 4),
    .init("Internet Accounts", "at", "blue", 4),
    .init("Wallet & Apple Pay", "wallet.bifold", "gray", 4),
    .init("Keyboard", "keyboard", "gray", 5, ["Key Repeat","Keyboard Shortcuts","Text Input","Dictation"]),
    .init("Mouse", "computermouse", "gray", 5, ["Tracking Speed","Scrolling","Secondary Click"]),
    .init("Trackpad", "trackpad", "gray", 5, ["Point & Click","Scroll & Zoom","More Gestures"]),
    .init("Printers & Scanners", "printer.fill", "gray", 5, ["Printers","Add Printer"]),
]

struct Route: Equatable {
    var pane: String
    var child: String? = nil
}

struct SettingsWindow: View {
    @State private var query = ""
    @State private var selection: String? = "General"
    @State private var route = Route(pane: "General")
    @State private var back: [Route] = []
    @State private var forward: [Route] = []
    @State private var syncing = false
    @State private var showAbout = false

    var selectedPane: Pane { panes.first { $0.title == route.pane } ?? panes.first { $0.title == "General" } ?? panes[0] }
    var filtered: [Pane] {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return panes }
        return panes.filter { pane in
            ([pane.title] + pane.children).contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search", text: $query).textFieldStyle(.plain)
                    if !query.isEmpty {
                        Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.plain).foregroundStyle(.secondary)
                            .accessibilityLabel("Clear search")
                    }
                }
                .padding(7)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal, 12)
                .padding(.top, 6)

                if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                List(selection: $selection) {
                    ForEach(0..<6, id: \.self) { group in
                        let items = filtered.filter { $0.group == group }
                        if !items.isEmpty {
                            Section {
                                ForEach(items) { pane in
                                    HStack(spacing: 8) {
                                        SettingIcon(symbol: pane.symbol, color: pane.color, size: pane.group == 0 ? 34 : 21)
                                        if pane.group == 0 {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(pane.title).fontWeight(.medium)
                                                Text("Account settings").font(.caption).foregroundStyle(.secondary)
                                            }
                                        } else {
                                            Text(pane.title).lineLimit(1)
                                        }
                                    }
                                    .padding(.vertical, 0)
                                    .tag(pane.id)
                                }
                            }
                        }
                    }
                }
                .listStyle(.sidebar)
                } else {
                    List {
                        ForEach(filtered) { pane in
                            Section(pane.title) {
                                if pane.title.localizedCaseInsensitiveContains(query) {
                                    searchResult(pane, child: nil)
                                }
                                ForEach(pane.children.filter { $0.localizedCaseInsensitiveContains(query) }, id: \.self) { child in
                                    searchResult(pane, child: child)
                                }
                            }
                        }
                    }.listStyle(.sidebar)
                }
                if filtered.isEmpty {
                    Text("No matching settings").font(.caption).foregroundStyle(.secondary).padding()
                }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 218, max: 270)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let child = route.child {
                        childPage(child).id(route.pane + "/" + child)
                    } else {
                        page(selectedPane).id(route.pane)
                    }
                    Spacer(minLength: 24)
                }
                .padding(16)
                .frame(maxWidth: 690)
                .frame(maxWidth: .infinity)
            }
            .background(Color(nsColor: .textBackgroundColor))
            .navigationTitle(route.child ?? route.pane)
            .toolbar {
                ToolbarItemGroup(placement: .navigation) {
                    Button { goBack() } label: { Image(systemName: "chevron.left") }
                        .disabled(back.isEmpty).help("Back")
                    Button { goForward() } label: { Image(systemName: "chevron.right") }
                        .disabled(forward.isEmpty).help("Forward")
                }
                ToolbarItem(placement: .automatic) {
                    Button { showAbout = true } label: { Image(systemName: "info.circle") }
                        .help("About SgnittesMetsys")
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
        .onChange(of: selection) { _, value in
            guard let value, value != route.pane else { return }
            navigate(Route(pane: value))
        }
        .sheet(isPresented: $showAbout) {
            VStack(spacing: 16) {
                SettingIcon(symbol: "gearshape.2.fill", color: .indigo, size: 64)
                Text("SgnittesMetsys").font(.title.bold())
                Text("0.9 • Independent settings experiment").foregroundStyle(.secondary)
                Text("Not Apple System Settings. No account credentials are collected. Unimplemented controls are explicitly labeled.")
                    .multilineTextAlignment(.center)
                Button("Done") { showAbout = false }.keyboardShortcut(.defaultAction)
            }.padding(30).frame(width: 370)
        }
    }

    private func searchResult(_ pane: Pane, child: String?) -> some View {
        Button {
            navigate(Route(pane: pane.title, child: child))
            query = ""
        } label: {
            HStack {
                SettingIcon(symbol: pane.symbol, color: pane.color, size: 21)
                Text(child ?? pane.title)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func navigate(_ next: Route) {
        guard route != next else { return }
        back.append(route)
        forward.removeAll()
        route = next
        selection = next.pane
    }

    private func goBack() {
        guard let previous = back.popLast() else { return }
        forward.append(route)
        route = previous
        selection = previous.pane
    }

    private func goForward() {
        guard let next = forward.popLast() else { return }
        back.append(route)
        route = next
        selection = next.pane
    }

    @ViewBuilder private func page(_ pane: Pane) -> some View {
        switch pane.title {
        case "General":
            SettingsCard {
                VStack(spacing: 6) {
                    SettingIcon(symbol: pane.symbol, color: .gray, size: 48)
                    Text("General").font(.title2.bold())
                    Text("Manage your Mac’s general preferences, updates, storage, and other system features.")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }.frame(maxWidth: .infinity).padding(.vertical, 10)
            }
            let groups = [
                ["About", "Software Update", "Storage"],
                ["AppleCare & Warranty"],
                ["AirDrop & Continuity", "AutoFill & Passwords", "Date & Time", "Language & Region", "Login Items & Extensions", "Sharing"],
                ["Startup Disk", "Time Machine", "Transfer or Reset", "Device Management"]
            ]
            ForEach(Array(groups.enumerated()), id: \.offset) { _, group in
                SettingsCard {
                    ForEach(group, id: \.self) { child in
                        Button {
                            navigate(Route(pane: pane.title, child: child))
                        } label: {
                            HStack(spacing: 9) {
                                SettingIcon(symbol: childSymbol(child), color: child == "AirDrop & Continuity" ? .blue : .gray, size: 22)
                                Text(child)
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                            }.contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        if child != group.last { Divider() }
                    }
                }
            }
        case "Sound": SoundPage()
        case "Wallpaper": WallpaperPage()
        case "Displays": DisplayPage()
        case "Accessibility":
            DetailedAccessibilityIndex(open: { navigate(Route(pane: "Accessibility", child: $0)) })
        case "Appearance": AppearancePage()
        case "Apple Account": AccountOverviewPage()
        case "Wi-Fi": WiFiPage()
        case "Bluetooth": BluetoothOverviewPage()
        case "VPN": VPNOverviewPage()
        case "Desktop & Dock": DockPage()
        case "Battery": BatteryPage()
        case "Printers & Scanners": PrintersPage()
        case "Network": NetworkPage()
        case "Keyboard": KeyboardPage()
        case "Mouse": PointerPage(trackpad: false)
        case "Trackpad": PointerPage(trackpad: true)
        default:
            PaneIntro(pane: pane, description: "This settings page is part of the initial navigation inventory.")
            if !pane.children.isEmpty {
                SettingsCard {
                    ForEach(pane.children, id: \.self) { child in
                        Button {
                            navigate(Route(pane: pane.title, child: child))
                        } label: {
                            HStack { Text(child); Spacer(); Image(systemName: "chevron.right").foregroundStyle(.secondary) }
                        }.buttonStyle(.plain)
                        if child != pane.children.last { Divider() }
                    }
                }
            }
            NativeFallback(title: pane.title)
        }
    }

    @ViewBuilder private func childPage(_ child: String) -> some View {
        switch (route.pane, child) {
        case ("Sound", "Output"), ("Sound", "Output Volume"), ("Sound", "Mute"): SoundPage()
        case ("Sound", "Input"): SoundPage(initialTab: "Input")
        case ("Wi-Fi", "Known Networks"), ("Wi-Fi", "Advanced"): WiFiPage()
        case ("Bluetooth", "Devices"), ("Bluetooth", "Nearby Devices"): BluetoothOverviewPage()
        case ("Network", "Ethernet"), ("Network", "Other Services"): NetworkPage()
        case ("Battery", "Battery Health"), ("Battery", "Options"): BatteryPage()
        case ("Wallpaper", "Choose Photo"), ("Wallpaper", "Desktop Pictures"), ("Wallpaper", "Colors"): WallpaperPage()
        case ("Appearance", "Appearance"), ("Appearance", "Color"), ("Appearance", "Liquid Glass"), ("Appearance", "Icon & Widget Style"): AppearancePage()
        case ("Desktop & Dock", "Dock"), ("Desktop & Dock", "Desktop & Stage Manager"), ("Desktop & Dock", "Windows"), ("Desktop & Dock", "Mission Control"): DockPage()
        case ("Displays", "Resolution"), ("Displays", "Refresh Rate"), ("Displays", "Night Shift"): DisplayPage()
        case ("Keyboard", "Key Repeat"), ("Keyboard", "Text Input"), ("Keyboard", "Dictation"): KeyboardPage()
        case ("Mouse", _): PointerPage(trackpad: false)
        case ("Trackpad", _): PointerPage(trackpad: true)
        case ("Accessibility", _): DetailedAccessibilityPage(name: child)
        case ("Printers & Scanners", "Printers"): PrintersPage()
        case ("General", "About"): GeneralAboutPage()
        case ("General", "Storage"): GeneralStoragePage()
        case ("General", "Date & Time"): GeneralDatePage()
        case ("General", "Language & Region"): GeneralLocalePage()
        case ("General", "Software Update"): GeneralUpdatePage()
        case ("General", "AppleCare & Warranty"): GeneralWarrantyPage()
        case ("General", "AirDrop & Continuity"): GeneralContinuityPage()
        case ("General", "AutoFill & Passwords"): GeneralAutofillPage()
        case ("General", "Login Items & Extensions"): GeneralLoginPage()
        case ("General", "Sharing"): GeneralSharingPage()
        case ("General", "Startup Disk"): GeneralStartupPage()
        case ("General", "Time Machine"): GeneralBackupPage()
        case ("General", "Transfer or Reset"): GeneralTransferPage()
        case ("General", "Device Management"): GeneralManagementPage()
        default:
            NativeFallback(title: child)
        }
    }

    private func childSymbol(_ title: String) -> String {
        switch title {
        case "About": return "info.circle"
        case "Software Update": return "arrow.triangle.2.circlepath"
        case "Storage": return "internaldrive"
        case "AppleCare & Warranty": return "checkmark.shield"
        case "Date & Time": return "clock"
        case "Language & Region": return "globe"
        case "Time Machine": return "clock.arrow.circlepath"
        case "Sharing": return "square.and.arrow.up"
        case "AirDrop & Continuity": return "antenna.radiowaves.left.and.right"
        case "AutoFill & Passwords": return "key.horizontal"
        case "Login Items & Extensions": return "puzzlepiece.extension"
        case "Transfer or Reset": return "arrow.left.arrow.right"
        case "Device Management": return "gearshape.2"
        case "Startup Disk": return "internaldrive.fill"
        default: return "gearshape"
        }
    }
}

struct SettingIcon: View {
    let symbol: String
    let color: Color
    let size: CGFloat
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.23)
                .fill(LinearGradient(colors: [color.opacity(0.72), color], startPoint: .top, endPoint: .bottom))
            Image(systemName: symbol)
                .font(.system(size: size * 0.61, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct PaneIntro: View {
    let pane: Pane
    let description: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SettingIcon(symbol: pane.symbol, color: pane.color, size: 46)
            Text(pane.title).font(.title2.bold())
            Text(description).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
            Spacer(minLength: 12)
            Text(value).foregroundStyle(.secondary).textSelection(.enabled)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct NativeFallback: View {
    let title: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Image(systemName: "info.circle")
            Text("Some settings aren’t implemented.")
            Spacer()
            Button("Open Apple System Settings") {
                NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
            }.buttonStyle(.link)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
        .accessibilityLabel("Additional \(title) settings are not implemented in SgnittesMetsys.")
    }
}
