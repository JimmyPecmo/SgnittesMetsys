import SwiftUI
import AppKit
import Darwin
import SystemConfiguration

// Dedicated General pages. Native handoffs never imitate authorization or collect secrets.
struct GeneralNativeRow: View {
    let title: String
    var detail: String = "Manage in Apple System Settings"
    var body: some View {
        switch title {
        case "Allow Handoff between this Mac and your iCloud devices", "AirPlay Receiver", "AutoFill Passwords and Passkeys", "Set time and date automatically", "Set time zone automatically using your current location", "Screen Sharing", "File Sharing", "Media Sharing", "Content Caching", "Printer Sharing", "Remote Login", "Remote Management", "Remote Apple Events", "Internet Sharing", "Bluetooth Sharing":
            DisabledSwitch(label: title)
        case "AirDrop":
            DisabledChoice(label: title, options: ["No One", "Contacts Only", "Everyone"])
        case "Allow AirPlay for":
            DisabledChoice(label: title, options: ["Current User", "Anyone on the Same Network", "Everyone"])
        case "Source":
            HStack { Text(title); Spacer(); TextField("", text: .constant("")).frame(width: 165).disabled(true) }
        case "Automatic Updates", "Beta Updates", "AutoFill From", "Verification Codes", "App-specific languages", "Login Items", "Background Items", "Backup Disks", "Profiles":
            HStack {
                Text(title)
                Spacer()
                Button("…") {}.disabled(true)
            }.help(detail)
        case "Migration Assistant", "Erase All Content and Settings", "Optimize Storage", "Empty Trash Automatically":
            HStack {
                Text(title)
                Spacer()
                Button(title == "Optimize Storage" ? "Optimize…" : title == "Empty Trash Automatically" ? "Turn On…" : "Open…") {}.disabled(true)
            }.help(detail)
        default:
            HStack {
                Text(title)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }.foregroundStyle(.secondary).help(detail)
        }
    }
}

struct GeneralHeader: View {
    let title: String
    let symbol: String
    let description: String
    var body: some View {
        SettingsCard {
            VStack(spacing: 7) {
                SettingIcon(symbol: symbol, color: .gray, size: 48)
                Text(title).font(.title2.bold())
                Text(description).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity).padding(.vertical, 9)
        }
    }
}

enum GeneralInfo {
    static func hardwareString(_ key: String) -> String? {
        var length = 0
        guard sysctlbyname(key, nil, &length, nil, 0) == 0, length > 1, length < 4096 else { return nil }
        var bytes = [CChar](repeating: 0, count: length)
        let status = bytes.withUnsafeMutableBytes { buffer in
            sysctlbyname(key, buffer.baseAddress, &length, nil, 0)
        }
        guard status == 0 else { return nil }
        bytes[bytes.count - 1] = 0
        let result = String(cString: bytes)
        return result.isEmpty ? nil : result
    }
    static func bytes(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: value, countStyle: .file)
    }
    static func osVersion() -> String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return v.patchVersion == 0 ? "\(v.majorVersion).\(v.minorVersion)" : "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
    }
    static func osName() -> String {
        switch ProcessInfo.processInfo.operatingSystemVersion.majorVersion {
        case 27: return "macOS Golden Gate"
        case 26: return "macOS Tahoe"
        case 15: return "macOS Sequoia"
        default: return "macOS"
        }
    }
    static func openSystemInformation() {
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/System Information.app"))
    }
}

struct GeneralAboutPage: View {
    private let process = ProcessInfo.processInfo
    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: "desktopcomputer").font(.system(size: 68, weight: .light)).foregroundStyle(.secondary)
            Text("Mac").font(.largeTitle.bold())
            Text(GeneralInfo.hardwareString("hw.model") ?? "Model unavailable").font(.subheadline).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding(.vertical, 12)
        SettingsCard {
            InfoRow(label: "Name", value: Host.current().localizedName ?? "Mac")
            Divider()
            InfoRow(label: "Chip", value: GeneralInfo.hardwareString("machdep.cpu.brand_string") ?? "Unavailable")
            Divider()
            InfoRow(label: "Memory", value: GeneralInfo.bytes(Int64(process.physicalMemory)))
            Divider()
            InfoRow(label: "Model Identifier", value: GeneralInfo.hardwareString("hw.model") ?? "Unavailable")
        }
        Text("macOS").font(.headline).padding(.leading, 4)
        SettingsCard {
            HStack(spacing: 12) {
                Image(systemName: "mountain.2.fill").font(.largeTitle).foregroundStyle(.blue)
                VStack(alignment: .leading, spacing: 4) {
                    Text(GeneralInfo.osName()).font(.headline)
                    Text("Version \(GeneralInfo.osVersion())").foregroundStyle(.secondary)
                }
                Spacer()
            }
            if let build = GeneralInfo.hardwareString("kern.osversion") {
                Divider()
                InfoRow(label: "Build", value: build)
            }
        }
        Text("Displays").font(.headline).padding(.leading, 4)
        SettingsCard {
            ForEach(NSScreen.screens, id: \.self) { screen in
                HStack(spacing: 10) {
                    Image(systemName: "display").font(.title2)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(screen.localizedName)
                        Text("\(Int(screen.frame.width * screen.backingScaleFactor)) × \(Int(screen.frame.height * screen.backingScaleFactor)) (scaled backing size)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
            }
        }
        Text("Storage").font(.headline).padding(.leading, 4)
        SettingsCard {
            if let volume = GeneralVolume.read(URL(fileURLWithPath: NSHomeDirectory())) {
                VolumeSummary(volume: volume)
            } else {
                Text("Storage information unavailable").foregroundStyle(.secondary)
            }
        }
        HStack {
            Spacer()
            Button("System Report…") { GeneralInfo.openSystemInformation() }
        }
        NativeFallback(title: "About")
    }
}

struct GeneralVolume: Identifiable {
    let url: URL
    let name: String
    let total: Int64
    let free: Int64
    var id: URL { url }
    var used: Int64 { max(0, total - free) }
    static func read(_ url: URL) -> GeneralVolume? {
        guard let values = try? url.resourceValues(forKeys: [.volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey]),
              let total = values.volumeTotalCapacity, total > 0,
              let free = values.volumeAvailableCapacity else { return nil }
        return GeneralVolume(url: url, name: values.volumeName ?? "Volume", total: Int64(total), free: max(0, min(Int64(total), Int64(free))))
    }
}

struct VolumeSummary: View {
    let volume: GeneralVolume
    var body: some View {
        HStack {
            Image(systemName: "internaldrive").font(.title2).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(volume.name).font(.headline)
                Text("\(GeneralInfo.bytes(volume.used)) of \(GeneralInfo.bytes(volume.total)) used").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 5).fill(Color.secondary.opacity(0.15))
                RoundedRectangle(cornerRadius: 5).fill(Color.gray)
                    .frame(width: geo.size.width * CGFloat(Double(volume.used) / Double(volume.total)))
            }
        }.frame(height: 13)
        HStack {
            Text("Used").foregroundStyle(.secondary)
            Spacer()
            Text("\(GeneralInfo.bytes(volume.free)) available").foregroundStyle(.secondary)
        }.font(.caption)
    }
}

struct GeneralStoragePage: View {
    @State private var volume: GeneralVolume?
    @State private var mounted: [GeneralVolume] = []
    @State private var showVolumes = false
    private let categories = ["Applications", "Documents", "iCloud Drive", "Mail", "Messages", "Music", "Photos", "Trash", "Other Users & Shared", "macOS", "System Data"]
    var body: some View {
        SettingsCard {
            if let volume { VolumeSummary(volume: volume) }
            else { Text("Storage information unavailable").foregroundStyle(.secondary) }
            HStack {
                Spacer()
                Button("Refresh") { refresh() }
                Button("All Volumes…") { showVolumes = true }
            }
        }
        Text("Recommendations").font(.headline).padding(.leading, 4)
        SettingsCard {
            GeneralNativeRow(title: "Optimize Storage", detail: "Available through Apple's storage management.")
            Divider()
            GeneralNativeRow(title: "Empty Trash Automatically", detail: "Not implemented in this app.")
        }
        SettingsCard {
            ForEach(categories, id: \.self) { category in
                HStack {
                    Image(systemName: category == "Applications" ? "app" : category == "Photos" ? "photo" : category == "Trash" ? "trash" : "folder")
                        .foregroundStyle(.secondary).frame(width: 20)
                    Text(category)
                    Spacer()
                    Text("Not calculated").font(.caption).foregroundStyle(.secondary)
                }
                if category != categories.last { Divider() }
            }
        }
        Text("Only total and available volume capacity are measured. Apple's category totals are not reproduced or estimated.").font(.caption).foregroundStyle(.secondary)
        NativeFallback(title: "storage management")
        Color.clear.frame(height: 0).onAppear { refresh() }
            .sheet(isPresented: $showVolumes) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("All Volumes").font(.title2.bold())
                    ScrollView {
                        VStack(spacing: 12) {
                            if mounted.isEmpty { Text("No mounted volumes with readable capacity.").foregroundStyle(.secondary) }
                            ForEach(mounted) { item in
                                SettingsCard {
                                    VolumeSummary(volume: item)
                                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([item.url]) }
                                }
                            }
                        }
                    }
                    HStack { Spacer(); Button("Done") { showVolumes = false }.keyboardShortcut(.defaultAction) }
                }.padding(20).frame(width: 460, height: 420)
            }
    }
    private func refresh() {
        volume = GeneralVolume.read(URL(fileURLWithPath: NSHomeDirectory()))
        let urls = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: [.volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey], options: [.skipHiddenVolumes]) ?? []
        mounted = urls.compactMap { GeneralVolume.read($0) }
    }
}

struct GeneralUpdatePage: View {
    var body: some View {
        SettingsCard {
            VStack(spacing: 9) {
                Image(systemName: "gearshape.arrow.triangle.2.circlepath").font(.system(size: 52)).foregroundStyle(.secondary)
                Text(GeneralInfo.osName()).font(.title2.bold())
                Text("Installed version \(GeneralInfo.osVersion())").foregroundStyle(.secondary)
                Text("Update availability is checked by Apple System Settings.").font(.caption).foregroundStyle(.secondary)
                NativeSettingsButton(label: "Open Software Update")
            }.frame(maxWidth: .infinity).padding(.vertical, 20)
        }
        SettingsCard {
            GeneralNativeRow(title: "Automatic Updates")
            Divider()
            GeneralNativeRow(title: "Beta Updates")
        }
        Text("No update is installed, deferred or disabled by SgnittesMetsys.").font(.caption).foregroundStyle(.secondary)
    }
}

struct GeneralWarrantyPage: View {
    var body: some View {
        GeneralHeader(title: "AppleCare & Warranty", symbol: "checkmark.shield", description: "View coverage for your Apple devices.")
        SettingsCard {
            GeneralNativeRow(title: "This Mac", detail: "Coverage is not queried by this app.")
        }
        Text("Coverage, account information and purchases are managed by Apple.").font(.caption).foregroundStyle(.secondary)
    }
}

struct GeneralContinuityPage: View {
    var body: some View {
        SettingsCard {
            GeneralNativeRow(title: "Allow Handoff between this Mac and your iCloud devices")
            Divider()
            GeneralNativeRow(title: "AirDrop")
        }
        SettingsCard {
            GeneralNativeRow(title: "AirPlay Receiver")
            Divider()
            GeneralNativeRow(title: "Allow AirPlay for")
        }
        Text("Device discovery and receiver permissions remain in the genuine app.").font(.caption).foregroundStyle(.secondary)
        NativeFallback(title: "AirDrop & Continuity")
    }
}

struct GeneralAutofillPage: View {
    var body: some View {
        GeneralHeader(title: "AutoFill & Passwords", symbol: "key.horizontal", description: "Manage password and AutoFill preferences in the genuine Apple interface.")
        SettingsCard {
            GeneralNativeRow(title: "AutoFill Passwords and Passkeys")
            Divider()
            GeneralNativeRow(title: "AutoFill From")
            Divider()
            GeneralNativeRow(title: "Verification Codes")
        }
        Text("SgnittesMetsys never reads passwords, passkeys or verification codes.").font(.caption).foregroundStyle(.secondary)
    }
}

struct GeneralDatePage: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let zone = TimeZone.autoupdatingCurrent
            SettingsCard {
                GeneralNativeRow(title: "Set time and date automatically")
                Divider()
                GeneralNativeRow(title: "Source")
                Divider()
                InfoRow(label: "Date and time", value: now.formatted(date: .abbreviated, time: .standard))
            }
            SettingsCard {
                GeneralNativeRow(title: "Set time zone automatically using your current location")
                Divider()
                InfoRow(label: "Time zone", value: zone.localizedName(for: zone.isDaylightSavingTime(for: now) ? .daylightSaving : .standard, locale: .current) ?? zone.identifier)
                Divider()
                InfoRow(label: "Closest city", value: zone.identifier.split(separator: "/").last.map { String($0).replacingOccurrences(of: "_", with: " ") } ?? zone.identifier)
                Divider()
                InfoRow(label: "GMT offset", value: zone.identifier == "GMT" ? "GMT" : String(format: "GMT%@%02d:%02d", zone.secondsFromGMT(for: now) < 0 ? "−" : "+", abs(zone.secondsFromGMT(for: now)) / 3600, (abs(zone.secondsFromGMT(for: now)) % 3600) / 60))
            }
        }
        NativeFallback(title: "Date & Time")
    }
}

struct GeneralLocalePage: View {
    private var locale: Locale { .autoupdatingCurrent }
    var body: some View {
        Text("Preferred Languages").font(.headline).padding(.leading, 4)
        SettingsCard {
            ForEach(Array(Locale.preferredLanguages.enumerated()), id: \.offset) { index, identifier in
                HStack {
                    Text(locale.localizedString(forIdentifier: identifier) ?? identifier)
                    Spacer()
                    if index == 0 { Text("Primary").font(.caption).foregroundStyle(.secondary) }
                }
                Divider()
            }
            HStack { NativeSettingsButton(label: "Add or Remove Languages…"); Spacer() }
        }
        SettingsCard {
            InfoRow(label: "Region", value: locale.region.flatMap { locale.localizedString(forRegionCode: $0.identifier) } ?? "Unavailable")
            Divider()
            InfoRow(label: "Calendar", value: String(describing: Calendar.autoupdatingCurrent.identifier))
            Divider()
            InfoRow(label: "Measurement system", value: locale.measurementSystem == .metric ? "Metric" : (locale.measurementSystem == .us ? "US" : "UK"))
            Divider()
            InfoRow(label: "First day of week", value: firstWeekday)
            Divider()
            InfoRow(label: "Date format (example)", value: Date.now.formatted(date: .numeric, time: .omitted))
            Divider()
            InfoRow(label: "Number format (example)", value: 1234567.89.formatted(.number.locale(locale)))
        }
        Text("Applications").font(.headline).padding(.leading, 4)
        SettingsCard {
            GeneralNativeRow(title: "App-specific languages")
        }
        NativeFallback(title: "Language & Region")
    }
    private var firstWeekday: String {
        let calendar = Calendar.autoupdatingCurrent
        let index = calendar.firstWeekday - 1
        return calendar.weekdaySymbols.indices.contains(index) ? calendar.weekdaySymbols[index] : "Unavailable"
    }
}

struct GeneralLoginPage: View {
    var body: some View {
        Text("Open at Login").font(.headline).padding(.leading, 4)
        SettingsCard {
            GeneralNativeRow(title: "Login Items", detail: "The full login-item list is not exposed to this app.")
        }
        Text("Allow in the Background").font(.headline).padding(.leading, 4)
        SettingsCard {
            GeneralNativeRow(title: "Background Items")
        }
        Text("Extensions").font(.headline).padding(.leading, 4)
        SettingsCard {
            ForEach(["Added Extensions", "Actions", "Finder", "Media", "Network Extensions", "Quick Look", "Sharing", "Spotlight"], id: \.self) { title in
                GeneralNativeRow(title: title)
                if title != "Spotlight" { Divider() }
            }
        }
        NativeFallback(title: "Login Items & Extensions")
    }
}

struct GeneralSharingPage: View {
    private let services = ["Screen Sharing", "File Sharing", "Media Sharing", "Content Caching", "Printer Sharing", "Remote Login", "Remote Management", "Remote Apple Events", "Internet Sharing", "Bluetooth Sharing"]
    var body: some View {
        SettingsCard {
            InfoRow(label: "Computer name", value: SCDynamicStoreCopyComputerName(nil, nil) as String? ?? "Unavailable")
        }
        Text("Sharing").font(.headline).padding(.leading, 4)
        SettingsCard {
            ForEach(services, id: \.self) { service in
                GeneralNativeRow(title: service, detail: "Status and access permissions are managed by macOS.")
                if service != services.last { Divider() }
            }
        }
        SettingsCard {
            InfoRow(label: "Local hostname", value: SCDynamicStoreCopyLocalHostName(nil) as String? ?? "Unavailable")
        }
        NativeFallback(title: "Sharing")
    }
}

struct GeneralStartupPage: View {
    var body: some View {
        GeneralHeader(title: "Startup Disk", symbol: "internaldrive", description: "View the current startup volume. Startup selection and restarting are handled by macOS.")
        SettingsCard {
            if let volume = GeneralVolume.read(URL(fileURLWithPath: "/")) {
                HStack {
                    Image(systemName: "internaldrive.fill").font(.system(size: 42)).foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(volume.name).font(.headline)
                        Text("Current system volume").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                Divider()
                InfoRow(label: "macOS", value: GeneralInfo.osVersion())
            } else { Text("Current startup volume unavailable").foregroundStyle(.secondary) }
        }
        HStack { Spacer(); NativeSettingsButton(label: "Open Startup Disk") }
    }
}

struct GeneralBackupPage: View {
    var body: some View {
        GeneralHeader(title: "Time Machine", symbol: "clock.arrow.circlepath", description: "Manage backup disks and automatic backups.")
        SettingsCard {
            GeneralNativeRow(title: "Backup Disks", detail: "Backup destinations and history are not read by this app.")
        }
        HStack { NativeSettingsButton(label: "Add Backup Disk…"); Spacer(); NativeSettingsButton(label: "Options…") }
        Text("Backup configuration and history remain in the genuine app.").font(.caption).foregroundStyle(.secondary)
    }
}

struct GeneralTransferPage: View {
    var body: some View {
        GeneralHeader(title: "Transfer or Reset", symbol: "arrow.left.arrow.right", description: "Transfer information or manage Mac reset options through Apple's built-in tools.")
        SettingsCard {
            GeneralNativeRow(title: "Migration Assistant")
            Divider()
            GeneralNativeRow(title: "Erase All Content and Settings", detail: "Unavailable in SgnittesMetsys.")
        }
        Text("This replica does not erase data or change account or device configuration.").font(.caption).foregroundStyle(.secondary)
    }
}

struct GeneralManagementPage: View {
    var body: some View {
        GeneralHeader(title: "Device Management", symbol: "gearshape.2", description: "Configuration profiles and management are handled by macOS.")
        SettingsCard {
            GeneralNativeRow(title: "Profiles", detail: "Profile contents and management changes are not available in this app.")
        }
    }
}
