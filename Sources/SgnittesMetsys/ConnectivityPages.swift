import SwiftUI
import AppKit
import SystemConfiguration
import CoreBluetooth

struct NativeSettingsButton: View {
    let label: String
    var body: some View {
        Button(label) {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
        }.help("Opens the genuine Apple System Settings application.")
    }
}

// No account credentials, identifiers, payment fields or authentication UI are collected.
struct AccountOverviewPage: View {
    var body: some View {
        SettingsCard {
            VStack(spacing: 9) {
                Image(systemName: "person.crop.circle.fill").font(.system(size: 62)).foregroundStyle(.secondary)
                Text("Apple Account").font(.title2.bold())
                Text("Manage your Apple Account in Apple System Settings.").multilineTextAlignment(.center).foregroundStyle(.secondary)
                NativeSettingsButton(label: "Open Apple System Settings")
            }.frame(maxWidth: .infinity).padding(.vertical, 18)
        }
        SettingsCard {
            accountRow("Personal Information", "person.crop.circle")
            Divider()
            accountRow("Sign-In & Security", "lock.shield")
            Divider()
            accountRow("Payment & Shipping", "creditcard")
        }
        SettingsCard {
            accountRow("iCloud", "icloud")
            Divider()
            accountRow("Media & Purchases", "bag")
            Divider()
            accountRow("Family", "person.2")
        }
        Text("Account data, authentication and account changes are available only in the genuine Apple app.").font(.caption).foregroundStyle(.secondary)
    }
    private func accountRow(_ label: String, _ symbol: String) -> some View {
        HStack {
            SettingIcon(symbol: symbol, color: .gray, size: 25)
            Text(label)
            Spacer()
            Text("Apple Settings").font(.caption).foregroundStyle(.secondary)
        }
    }
}

final class BluetoothStateReader: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published var status = "Checking…"
    private var manager: CBCentralManager?
    func read() {
        if manager == nil {
            manager = CBCentralManager(delegate: self, queue: nil, options: [CBCentralManagerOptionShowPowerAlertKey: false])
        } else if let manager {
            centralManagerDidUpdateState(manager)
        }
    }
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: status = "On"
        case .poweredOff: status = "Off"
        case .unauthorized: status = "Not authorized"
        case .unsupported: status = "Unsupported"
        case .resetting: status = "Resetting"
        case .unknown: status = "Unavailable"
        @unknown default: status = "Unavailable"
        }
    }
}

struct BluetoothOverviewPage: View {
    @StateObject private var reader = BluetoothStateReader()
    var body: some View {
        SettingsCard {
            HStack(spacing: 10) {
                SettingIcon(symbol: "antenna.radiowaves.left.and.right", color: .blue, size: 36)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Bluetooth").font(.headline)
                    Text("Connect wireless accessories to your Mac.").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: .constant(reader.status == "On")).labelsHidden().toggleStyle(.switch).disabled(true)
                    .accessibilityLabel("Bluetooth: " + reader.status)
            }
        }
        Text("My Devices").font(.headline).padding(.leading, 4)
        SettingsCard {
            Text("Paired device management is available in Apple System Settings.").foregroundStyle(.secondary)
            HStack { Spacer(); NativeSettingsButton(label: "Open…") }
        }
        Text("Nearby Devices").font(.headline).padding(.leading, 4)
        SettingsCard {
            Text("Device discovery and pairing are handled by macOS.").foregroundStyle(.secondary)
        }
        HStack { Spacer(); NativeSettingsButton(label: "Advanced…") }
        if reader.status != "On" && reader.status != "Off" {
            Text(reader.status).font(.caption).foregroundStyle(.secondary)
        }
        NativeFallback(title: "Bluetooth")
        Color.clear.frame(height: 0).onAppear { reader.read() }
    }
}

struct NetworkServiceSummary: Identifiable {
    let id: String
    let name: String
    let kind: String
    let enabled: Bool
    var symbol: String {
        switch kind {
        case "IEEE80211": return "wifi"
        case "Ethernet": return "network"
        case "Bluetooth": return "antenna.radiowaves.left.and.right"
        case "VPN", "IPSec", "PPP": return "lock.shield"
        default: return "network"
        }
    }
}

enum NetworkSnapshot {
    static func services() -> [NetworkServiceSummary] {
        guard let preferences = SCPreferencesCreate(nil, "SgnittesMetsys" as CFString, nil) else { return [] }
        let entries = SCNetworkServiceCopyAll(preferences) as? [SCNetworkService] ?? []
        return entries.compactMap { service in
            guard let id = SCNetworkServiceGetServiceID(service),
                  let name = SCNetworkServiceGetName(service) else { return nil }
            let kind: String
            if let interface = SCNetworkServiceGetInterface(service),
               let type = SCNetworkInterfaceGetInterfaceType(interface) {
                kind = type as String
            } else {
                kind = ""
            }
            return NetworkServiceSummary(id: id as String, name: name as String, kind: kind, enabled: SCNetworkServiceGetEnabled(service))
        }
    }
}

struct VPNOverviewPage: View {
    var body: some View {
        SettingsCard {
            HStack(spacing: 10) {
                SettingIcon(symbol: "lock.shield", color: .blue, size: 36)
                VStack(alignment: .leading, spacing: 4) {
                    Text("VPN").font(.headline)
                    Text("VPN connections and managed network settings.").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                NativeSettingsButton(label: "Open…")
            }
        }
        SettingsCard {
            Text("VPN configurations and connection changes are managed by the genuine Apple System Settings.").foregroundStyle(.secondary)
        }
        HStack { Spacer(); NativeSettingsButton(label: "Manage VPN…") }
        NativeFallback(title: "VPN")
    }
}
